# Small, dependency-free readers that turn HDR images into tone-mapped thumbnails:
#   Radiance .hdr (RGBE, flat or run-length encoded) and OpenEXR .exr (scanline: none / RLE / ZIPS / ZIP; half / float / uint).
# Only the rows and columns needed for the thumbnail are decoded, so large 8K / 16K files stay fast.
import math, struct, zlib
from PySide6 import QtGui


def _tonemap(rows, w, h):
    """rows: list of lists of (r, g, b) floats -> QImage (Reinhard on log-average luminance, sRGB gamma)."""
    acc, n = 0.0, 0
    for row in rows:
        for r, g, b in row:
            acc += math.log(1e-4 + 0.2126 * r + 0.7152 * g + 0.0722 * b)
            n += 1
    key = 0.18 / max(math.exp(acc / max(n, 1)), 1e-6)
    buf = bytearray(w * h * 4)
    i = 0
    for row in rows:
        for r, g, b in row:
            for c in (b, g, r):
                v = c * key
                v = v / (1.0 + v)
                v = 0.0 if v <= 0 else v ** (1 / 2.2)
                buf[i] = 255 if v >= 1 else int(v * 255)
                i += 1
            buf[i] = 255
            i += 1
    return QtGui.QImage(bytes(buf), w, h, w * 4, QtGui.QImage.Format_RGB32).copy()


def _steps(w, h, size):
    step = max(1, int(math.ceil(max(w, h) / float(size))))
    return step, (w + step - 1) // step, (h + step - 1) // step


# ---------------------------------------------------------------- Radiance HDR
def read_hdr(path, size=256):
    with open(path, "rb") as f:
        data = f.read()
    pos = 0
    if not (data.startswith(b"#?RADIANCE") or data.startswith(b"#?RGBE")):
        return None
    # header ends with an empty line, followed by the resolution line
    end = data.find(b"\n\n")
    if end < 0:
        return None
    pos = end + 2
    nl = data.find(b"\n", pos)
    res = data[pos:nl].split()
    pos = nl + 1
    if len(res) != 4 or res[0] not in (b"-Y", b"+Y") or res[2] not in (b"+X", b"-X"):
        return None
    h, w = int(res[1]), int(res[3])
    flip = res[0] == b"+Y"
    step, tw, th = _steps(w, h, size)
    rows = []
    for y in range(h):
        keep = y % step == 0
        rle = w >= 8 and w < 32768 and data[pos] == 2 and data[pos + 1] == 2 and ((data[pos + 2] << 8) | data[pos + 3]) == w
        if rle:
            pos += 4
            chans = []
            for c in range(4):
                parts, got = [], 0
                while got < w:
                    cnt = data[pos]
                    if cnt > 128:
                        cnt -= 128
                        if keep:
                            parts.append(bytes((data[pos + 1],)) * cnt)
                        pos += 2
                    else:
                        if cnt == 0:
                            return None
                        if keep:
                            parts.append(data[pos + 1:pos + 1 + cnt])
                        pos += 1 + cnt
                    got += cnt
                if keep:
                    chans.append(b"".join(parts))
            if keep:
                R, G, B, E = (ch[::step] for ch in chans)
        else:
            line = data[pos:pos + w * 4]
            pos += w * 4
            if len(line) < w * 4:
                return None
            if keep:
                R, G, B, E = line[0::4][::step], line[1::4][::step], line[2::4][::step], line[3::4][::step]
        if keep:
            row = []
            for r, g, b, e in zip(R, G, B, E):
                if e == 0:
                    row.append((0.0, 0.0, 0.0))
                else:
                    m = math.ldexp(1.0, e - 136)
                    row.append((r * m, g * m, b * m))
            rows.append(row)
    if flip:
        rows.reverse()
    return _tonemap(rows[:th], tw, len(rows[:th]))


# ---------------------------------------------------------------- OpenEXR (scanline)
_PT = {0: (4, "I"), 1: (2, "e"), 2: (4, "f")}  # uint, half, float


def _exr_header(data):
    if data[:4] != b"\x76\x2f\x31\x01":
        return None
    flags = struct.unpack_from("<I", data, 4)[0]
    if flags & 0x200 or flags & 0x1000 or flags & 0x800:  # tiled, multipart, deep -> not handled here
        return None
    pos, attrs = 8, {}
    while data[pos] != 0:
        e = data.index(b"\0", pos)
        name = data[pos:e].decode("latin-1")
        e2 = data.index(b"\0", e + 1)
        typ = data[e + 1:e2].decode("latin-1")
        sz = struct.unpack_from("<i", data, e2 + 1)[0]
        attrs[name] = (typ, data[e2 + 5:e2 + 5 + sz])
        pos = e2 + 5 + sz
    pos += 1
    return attrs, pos


def _undo_zip(raw):
    """OpenEXR ZIP: undo the delta predictor, then interleave the two halves."""
    t = bytearray(raw)
    for i in range(1, len(t)):
        t[i] = (t[i - 1] + t[i] - 128) & 0xFF
    half = (len(t) + 1) // 2
    out = bytearray(len(t))
    out[0::2] = t[:half]
    out[1::2] = t[half:]
    return bytes(out)


def _zip_range(d, a, b):
    """Bytes a..b of _undo_zip(d) without decoding the whole block (prefix sums run in C)."""
    n = len(d)
    half = (n + 1) // 2
    k0, k1 = a // 2, (b + 1) // 2

    def seg(i0, i1):
        i1 = min(i1, n)
        if i0 >= i1:
            return []
        s = sum(d[0:i0 + 1])
        res = [(s - 128 * i0) & 0xFF]
        for i in range(i0 + 1, i1):
            s += d[i]
            res.append((s - 128 * i) & 0xFF)
        return res
    A = seg(k0, k1 + 1)
    B = seg(half + k0, half + k1 + 1)
    out = bytearray(b - a)
    for j in range(a, b):
        q = j // 2 - k0
        out[j - a] = A[q] if j % 2 == 0 else B[q]
    return bytes(out)


def _undo_rle(raw, size):
    out = bytearray()
    i = 0
    while i < len(raw) and len(out) < size:
        c = struct.unpack_from("b", raw, i)[0]
        i += 1
        if c < 0:
            out += raw[i:i - c]
            i -= c
        else:
            out += bytes((raw[i],)) * (c + 1)
            i += 1
    return bytes(out)


def read_exr(path, size=256):
    with open(path, "rb") as f:
        data = f.read()
    hd = _exr_header(data)
    if not hd:
        return None
    attrs, pos = hd
    comp = attrs.get("compression", ("", b"\0"))[1][0]
    lines_per = {0: 1, 1: 1, 2: 1, 3: 16}.get(comp)
    if lines_per is None:
        return None  # PIZ / PXR24 / B44 / DWA: left to Windows or 3ds Max
    x0, y0, x1, y1 = struct.unpack_from("<iiii", attrs["dataWindow"][1])
    w, h = x1 - x0 + 1, y1 - y0 + 1
    # channels (stored alphabetically)
    ch, cl = [], attrs["channels"][1]
    p = 0
    while cl[p] != 0:
        e = cl.index(b"\0", p)
        nm = cl[p:e].decode("latin-1")
        pt, _pl, xs, ys = struct.unpack_from("<iIii", cl, e + 1)
        ch.append((nm, pt, xs, ys))
        p = e + 17
    if any(c[2] != 1 or c[3] != 1 for c in ch):
        return None  # sub-sampled (luminance/chroma) files
    names = [c[0] for c in ch]

    def pick(*cands):
        for c in cands:
            for i, n in enumerate(names):
                if n == c or n.endswith("." + c):
                    return i
        return None
    iR, iG, iB = pick("R", "r"), pick("G", "g"), pick("B", "b")
    if iR is None:
        iR = pick("Y", "y")
        if iR is None:
            return None
        iG = iB = iR
    if iG is None or iB is None:
        iG = iB = iR
    nchunks = (h + lines_per - 1) // lines_per
    offsets = struct.unpack_from("<%dQ" % nchunks, data, pos)
    step, tw, th = _steps(w, h, size)
    line_bytes = [w * _PT[c[1]][0] for c in ch]
    per_line = sum(line_bytes)
    rows = {}
    for off in offsets:
        yy, sz = struct.unpack_from("<ii", data, off)
        first = yy - y0
        nl = min(lines_per, h - first)
        wanted = [first + k for k in range(nl) if (first + k) % step == 0]
        if not wanted:
            continue
        raw = data[off + 8:off + 8 + sz]
        full = per_line * nl
        lazy = None
        if comp == 0 or len(raw) == full:
            blk = raw
        elif comp == 1:
            blk = _undo_zip(_undo_rle(raw, full))
        else:
            lazy = zlib.decompress(raw)
        for ly in wanted:
            base = (ly - first) * per_line
            if lazy is not None:
                blk = _zip_range(lazy, base, base + per_line)
                base = 0
            vals = []
            o = base
            for ci, c in enumerate(ch):
                bs, fmt = _PT[c[1]]
                if ci in (iR, iG, iB):
                    arr = struct.unpack_from("<%d%s" % (w, fmt), blk, o)[::step]
                    vals.append((ci, arr))
                o += line_bytes[ci]
            d = dict(vals)
            R, G, B = d[iR], d[iG], d[iB]
            rows[ly] = [(max(0.0, float(r)) if r == r else 0.0, max(0.0, float(g)) if g == g else 0.0, max(0.0, float(b)) if b == b else 0.0)
                        for r, g, b in zip(R, G, B)]
    ordered = [rows[k] for k in sorted(rows)]
    if not ordered:
        return None
    return _tonemap(ordered, tw, len(ordered))


def read_any(path, size=256):
    low = path.lower()
    try:
        if low.endswith(".hdr"):
            return read_hdr(path, size)
        if low.endswith(".exr"):
            return read_exr(path, size)
    except Exception:
        return None
    return None
