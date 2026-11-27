# Thumbnails: preview images, the images themselves, HDR/EXR tone-mapped previews, the thumbnail saved inside .max files,
# Windows shell thumbnails, 3ds Max itself (panel only), or a drawn type icon.
import os, sys, struct, hashlib
from PySide6 import QtCore, QtGui

from .core import THUMB_DIR
from . import hdrimg

COLORS = {"model": "#2563eb", "material": "#7c3aed", "map": "#0f766e", "hdri": "#ea580c", "ies": "#ca8a04", "scene": "#0e7490", "matlib": "#9333ea"}
LABELS = {"model": "3D", "material": "MAT", "map": "IMG", "hdri": "HDRI", "ies": "IES", "scene": "MAX", "matlib": ".mat"}
SIZE = 256


def type_icon(kind, ext="", size=SIZE):
    img = QtGui.QImage(size, size, QtGui.QImage.Format_ARGB32)
    img.fill(QtCore.Qt.transparent)
    p = QtGui.QPainter(img)
    p.setRenderHint(QtGui.QPainter.Antialiasing)
    c = QtGui.QColor(COLORS.get(kind, "#64748b"))
    p.setBrush(c.lighter(185))
    p.setPen(QtCore.Qt.NoPen)
    r = QtCore.QRectF(size * 0.08, size * 0.08, size * 0.84, size * 0.84)
    p.drawRoundedRect(r, size * 0.08, size * 0.08)
    p.setPen(c)
    f = QtGui.QFont("Segoe UI", int(size * 0.16))
    f.setBold(True)
    p.setFont(f)
    p.drawText(r, QtCore.Qt.AlignCenter, (ext or LABELS.get(kind, "?")).upper().lstrip("."))
    p.end()
    return img


def _cache_file(path, mtime):
    h = hashlib.sha1(("%s|%s|%d" % (path.lower(), int(mtime), SIZE)).encode("utf-8")).hexdigest()
    return os.path.join(THUMB_DIR, h[:2], h + ".jpg")


def _read_scaled(path, size=SIZE):
    r = QtGui.QImageReader(path)
    r.setAutoTransform(True)
    s = r.size()
    if s.isValid() and (s.width() > size or s.height() > size):
        s.scale(size, size, QtCore.Qt.KeepAspectRatio)
        r.setScaledSize(s)
    img = r.read()
    return img if not img.isNull() else None


def _shell_thumb(path, size=SIZE):
    """Windows Explorer thumbnail (works for .max files when Max is installed). Returns QImage or None."""
    if not sys.platform.startswith("win"):
        return None
    try:
        import ctypes
        from ctypes import wintypes, byref, POINTER, c_void_p, Structure, sizeof
        ole32, shell32, gdi32 = ctypes.windll.ole32, ctypes.windll.shell32, ctypes.windll.gdi32
        ole32.CoInitializeEx(None, 2)

        class GUID(Structure):
            _fields_ = [("Data1", wintypes.DWORD), ("Data2", wintypes.WORD), ("Data3", wintypes.WORD), ("Data4", ctypes.c_ubyte * 8)]
        iid = GUID(0xBCC18B79, 0xBA16, 0x442F, (ctypes.c_ubyte * 8)(0x80, 0xC4, 0x8A, 0x59, 0xC3, 0x0C, 0x46, 0x3B))  # IShellItemImageFactory
        factory = c_void_p()
        shell32.SHCreateItemFromParsingName.argtypes = [wintypes.LPCWSTR, c_void_p, POINTER(GUID), POINTER(c_void_p)]
        if shell32.SHCreateItemFromParsingName(os.path.abspath(path), None, byref(iid), byref(factory)) != 0 or not factory:
            return None
        vtbl = ctypes.cast(factory, POINTER(POINTER(c_void_p))).contents

        class SIZE_(Structure):
            _fields_ = [("cx", ctypes.c_long), ("cy", ctypes.c_long)]
        GetImage = ctypes.WINFUNCTYPE(ctypes.c_long, c_void_p, SIZE_, ctypes.c_int, POINTER(wintypes.HBITMAP))(vtbl[3])
        Release = ctypes.WINFUNCTYPE(ctypes.c_ulong, c_void_p)(vtbl[2])
        hbm = wintypes.HBITMAP()
        hr = GetImage(factory, SIZE_(size, size), 0x1 | 0x8, byref(hbm))  # SIIGBF_RESIZETOFIT | SIIGBF_THUMBNAILONLY
        Release(factory)
        if hr != 0 or not hbm:
            return None

        class BITMAP(Structure):
            _fields_ = [("bmType", ctypes.c_long), ("bmWidth", ctypes.c_long), ("bmHeight", ctypes.c_long), ("bmWidthBytes", ctypes.c_long),
                        ("bmPlanes", wintypes.WORD), ("bmBitsPixel", wintypes.WORD), ("bmBits", c_void_p)]

        class BITMAPINFOHEADER(Structure):
            _fields_ = [("biSize", wintypes.DWORD), ("biWidth", ctypes.c_long), ("biHeight", ctypes.c_long), ("biPlanes", wintypes.WORD), ("biBitCount", wintypes.WORD),
                        ("biCompression", wintypes.DWORD), ("biSizeImage", wintypes.DWORD), ("biXPelsPerMeter", ctypes.c_long), ("biYPelsPerMeter", ctypes.c_long),
                        ("biClrUsed", wintypes.DWORD), ("biClrImportant", wintypes.DWORD)]
        bm = BITMAP()
        gdi32.GetObjectW(hbm, sizeof(bm), byref(bm))
        w, hgt = bm.bmWidth, bm.bmHeight
        bi = BITMAPINFOHEADER(sizeof(BITMAPINFOHEADER), w, -hgt, 1, 32, 0, 0, 0, 0, 0, 0)
        buf = ctypes.create_string_buffer(w * hgt * 4)
        hdc = ctypes.windll.user32.GetDC(None)
        gdi32.GetDIBits(hdc, hbm, 0, hgt, buf, byref(bi), 0)
        ctypes.windll.user32.ReleaseDC(None, hdc)
        gdi32.DeleteObject(hbm)
        img = QtGui.QImage(buf.raw, w, hgt, w * 4, QtGui.QImage.Format_RGB32).copy()
        return img if not img.isNull() else None
    except Exception:
        return None


# ---------------------------------------------------------------- thumbnail saved inside a .max file (no 3ds Max needed)
def _dib_to_image(data):
    """A clipboard DIB (BITMAPINFOHEADER + pixels) -> QImage."""
    for off in range(0, min(len(data) - 40, 64)):
        if struct.unpack_from("<I", data, off)[0] != 40:
            continue
        w, h, planes, bpp, comp, _sz, _x, _y, used = struct.unpack_from("<iiHHIIiiI", data, off + 4)
        if not (0 < w <= 4096 and 0 < abs(h) <= 4096 and planes == 1 and bpp in (1, 4, 8, 16, 24, 32)):
            continue
        pal = (used or (1 << bpp)) * 4 if bpp <= 8 else (12 if comp == 3 else 0)
        dib = data[off:]
        bmp = b"BM" + struct.pack("<IHHI", 14 + len(dib), 0, 0, 14 + 40 + pal) + dib
        img = QtGui.QImage.fromData(bmp, "BMP")
        if not img.isNull():
            return img
    return None


def max_file_thumb(path):
    """Reads the viewport thumbnail that 3ds Max stores in the file's SummaryInformation stream."""
    try:
        from . import olefile
        if not olefile.isOleFile(path):
            return None
        ole = olefile.OleFileIO(path)
        try:
            if not ole.exists("\x05SummaryInformation"):
                return None
            props = ole.getproperties("\x05SummaryInformation", convert_time=False, no_conversion=[17])
        finally:
            ole.close()
        data = props.get(17)
        if not isinstance(data, (bytes, bytearray)) or len(data) < 48:
            return None
        for sig in (b"\x89PNG", b"\xff\xd8\xff"):
            i = data.find(sig)
            if 0 <= i < 64:
                img = QtGui.QImage.fromData(bytes(data[i:]))
                if not img.isNull():
                    return img
        return _dib_to_image(bytes(data))
    except Exception:
        return None


# ---------------------------------------------------------------- IES preview (light on a wall)
def _ies_candela(path):
    """(vertical angles, average candela per angle) from an IES (LM-63) file."""
    with open(path, "r", encoding="latin-1", errors="ignore") as f:
        text = f.read()
    i = text.upper().find("TILT=")
    if i < 0:
        return None
    rest = text[i:].split("\n", 1)[1] if "\n" in text[i:] else ""
    nums = []
    for tok in rest.replace(",", " ").split():
        try:
            nums.append(float(tok))
        except ValueError:
            pass
    if len(nums) < 13:
        return None
    nv, nh = int(nums[3]), int(nums[4])
    k = 13
    va = nums[k:k + nv]
    k += nv + nh
    cand = nums[k:k + nv * nh]
    if len(va) != nv or len(cand) != nv * nh or nv < 2:
        return None
    avg = [sum(cand[h * nv + v] for h in range(nh)) / nh for v in range(nv)]
    return va, avg


def render_ies(path, size=SIZE):
    data = _ies_candela(path)
    if not data:
        return None
    va, cd = data

    def inten(theta):
        if theta <= va[0]:
            return cd[0]
        for j in range(1, len(va)):
            if theta <= va[j]:
                t = (theta - va[j - 1]) / max(va[j] - va[j - 1], 1e-6)
                return cd[j - 1] + (cd[j] - cd[j - 1]) * t
        return 0.0
    import math
    n = 96  # computed at low resolution, then smoothly scaled
    d = 0.35  # light-to-wall distance (in image heights)
    vals = [0.0] * (n * n)
    for y in range(n):
        py = (y + 0.5) / n * 1.6 - 0.1      # below the light (top margin)
        for x in range(n):
            px = (x + 0.5) / n * 1.6 - 0.8
            r = math.sqrt(px * px + py * py + d * d)
            if py <= 0:
                continue
            theta = math.degrees(math.acos(max(-1.0, min(1.0, py / r))))
            vals[y * n + x] = inten(theta) * d / (r * r * r)
    m = sorted(vals)[int(len(vals) * 0.995)] or 1.0
    buf = bytearray(n * n * 4)
    for i, v in enumerate(vals):
        e = min(1.0, v / m) ** 0.6
        buf[i * 4 + 0] = int(40 + 175 * e)   # B
        buf[i * 4 + 1] = int(42 + 203 * e)   # G
        buf[i * 4 + 2] = int(48 + 207 * e)   # R
        buf[i * 4 + 3] = 255
    img = QtGui.QImage(bytes(buf), n, n, n * 4, QtGui.QImage.Format_RGB32).copy()
    img = img.scaled(size, size, QtCore.Qt.IgnoreAspectRatio, QtCore.Qt.SmoothTransformation)
    p = QtGui.QPainter(img)
    p.setRenderHint(QtGui.QPainter.Antialiasing)
    p.setBrush(QtGui.QColor("#fde68a"))
    p.setPen(QtCore.Qt.NoPen)
    p.drawEllipse(QtCore.QPointF(size / 2.0, size * 0.06), size * 0.03, size * 0.03)
    p.end()
    return img


# ---------------------------------------------------------------- 3ds Max reads anything (HDR, EXR, PSD, TIF…) — main thread only
def max_thumb(asset, size=SIZE):
    src = asset.preview or asset.path
    try:
        mtime = os.path.getmtime(src)
    except Exception:
        return None
    cf = _cache_file(src, mtime)
    if os.path.isfile(cf):
        img = QtGui.QImage(cf)
        if not img.isNull():
            return img
    try:
        from pymxs import runtime as rt
        b = rt.openBitMap(src)
        if b is None:
            return None
        w, h = float(b.width), float(b.height)
        sc = min(size / w, size / h, 1.0)
        sm = rt.Bitmap(max(1, int(w * sc)), max(1, int(h * sc)))
        rt.copy(b, sm)
        os.makedirs(os.path.dirname(cf), exist_ok=True)
        sm.filename = cf
        rt.save(sm)
        rt.close(sm)
        rt.close(b)
        img = QtGui.QImage(cf)
        return img if not img.isNull() else None
    except Exception:
        return None


def needs_max(asset):
    """True when only 3ds Max can make the thumbnail (HDR/EXR/PSD… that Qt and Windows cannot read)."""
    src = (asset.preview or asset.path).lower()
    return src.endswith((".hdr", ".exr", ".psd", ".tif", ".tiff", ".tga", ".dds", ".tx", ".bmp", ".webp", ".jpg", ".jpeg", ".png"))


def _image_file(path):
    """Any image file: HDR/EXR are tone-mapped here, the rest is read by Qt, then Windows is asked."""
    img = None
    if path.lower().endswith(".max"):
        img = max_file_thumb(path)
    elif path.lower().endswith((".hdr", ".exr")):
        img = hdrimg.read_any(path)
    else:
        img = _read_scaled(path)
    if img is not None and (img.width() > SIZE or img.height() > SIZE):
        img = img.scaled(SIZE, SIZE, QtCore.Qt.KeepAspectRatio, QtCore.Qt.SmoothTransformation)
    if img is None:
        img = _shell_thumb(path)
    return img


def make_thumb(asset):
    """Runs in a worker thread. Returns a QImage (cached on disk), or None when no real thumbnail could be made here."""
    if asset.kind == "ies":
        src = asset.path
    else:
        src = asset.preview or ""
    key_path = src or asset.path
    try:
        mtime = os.path.getmtime(key_path)
    except Exception:
        mtime = 0
    cf = _cache_file(key_path, mtime)
    if os.path.isfile(cf):
        img = QtGui.QImage(cf)
        if not img.isNull():
            return img
    img = None
    if asset.kind == "ies":
        try:
            img = render_ies(asset.path)
        except Exception:
            img = None
    elif src and os.path.isfile(src):
        img = _image_file(src)
    elif asset.kind in ("scene", "model", "hdri", "map", "matlib") and not asset.is_dir:
        low = asset.path.lower()
        if asset.kind in ("map", "hdri") or low.endswith(".max"):
            img = _image_file(asset.path)   # includes the Windows fallback
        else:
            img = _shell_thumb(asset.path)
    if img is None:
        return None
    try:
        os.makedirs(os.path.dirname(cf), exist_ok=True)
        img.convertToFormat(QtGui.QImage.Format_RGB32).save(cf, "JPG", 88)
    except Exception:
        pass
    return img
