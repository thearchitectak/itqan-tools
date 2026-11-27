# Thumbnails: preview images, the images themselves, Windows shell thumbnails (for .max files), or a drawn type icon.
import os, sys, hashlib
from PySide6 import QtCore, QtGui

from .core import THUMB_DIR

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


def make_thumb(asset):
    """Runs in a worker thread. Returns a QImage (cached on disk)."""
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
    if src and os.path.isfile(src):
        img = _read_scaled(src)
    if img is None and asset.kind in ("scene", "model") and not asset.is_dir:
        img = _shell_thumb(asset.path)
    if img is None:
        return type_icon(asset.kind, asset.ext)
    try:
        os.makedirs(os.path.dirname(cf), exist_ok=True)
        img.convertToFormat(QtGui.QImage.Format_RGB32).save(cf, "JPG", 88)
    except Exception:
        pass
    return img
