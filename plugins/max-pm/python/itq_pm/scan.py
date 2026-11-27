# Asset detection: what each file or folder is, and how to list / search a library.
import os, re

IMG = {".jpg", ".jpeg", ".png", ".tif", ".tiff", ".tga", ".bmp", ".webp"}
MODEL = {".fbx", ".obj", ".3ds", ".dae", ".abc", ".usd", ".usda", ".usdc", ".usdz", ".stl", ".skp", ".dwg", ".dxf"}
HDR = {".hdr", ".exr"}
PREVIEW_NAMES = ("preview.jpg", "preview.png", "preview.jpeg", "thumb.jpg", "thumb.png", "thumbnail.jpg", "thumbnail.png")
TYPES = ("model", "material", "map", "hdri", "ies", "scene", "matlib")
MAX_WALK = 20000


class Asset:
    __slots__ = ("path", "name", "kind", "is_dir", "preview", "ext", "mtime", "size")

    def __init__(self, path, kind, is_dir=False, preview=""):
        self.path = path
        self.is_dir = is_dir
        self.kind = kind
        self.preview = preview
        base = os.path.basename(path.rstrip("\\/"))
        self.ext = "" if is_dir else os.path.splitext(base)[1].lower()
        self.name = base if is_dir else os.path.splitext(base)[0]
        try:
            st = os.stat(path)
            self.mtime, self.size = st.st_mtime, (0 if is_dir else st.st_size)
        except Exception:
            self.mtime, self.size = 0, 0


def _find_preview(folder, names=PREVIEW_NAMES):
    try:
        lower = {n.lower(): n for n in os.listdir(folder)}
    except Exception:
        return ""
    for n in names:
        if n in lower:
            return os.path.join(folder, lower[n])
    return ""


RENDER_HINTS = ("preview", "render", "thumb", "cover", "main", "beauty")
TEX_HINTS = ("basecolor", "diffuse", "albedo", "normal", "rough", "gloss", "spec", "metal", "bump", "disp", "height", "ao", "opacity", "refl", "_col", "_nrm", "_ior")


def model_preview(folder):
    """Best picture for a model folder: preview.jpg, a render named like the model, any non-texture image, else the .max file (its saved thumbnail)."""
    pv = _find_preview(folder)
    if pv:
        return pv
    try:
        names = sorted(os.listdir(folder))
    except Exception:
        return ""
    base = os.path.basename(folder).lower()
    imgs = [n for n in names if os.path.splitext(n.lower())[1] in IMG]
    for test in (lambda n: os.path.splitext(n.lower())[0] == base,
                 lambda n: any(h in n.lower() for h in RENDER_HINTS),
                 lambda n: not any(h in n.lower() for h in TEX_HINTS)):
        for n in imgs:
            if test(n):
                return os.path.join(folder, n)
    for n in names:
        if n.lower().endswith(".max"):
            return os.path.join(folder, n)
    return ""


MAP_HINTS = ("_basecolor.", "_diffuse.", "_albedo.", "_color.", "_col.", "_diff.")


def material_preview(folder):
    """Best image to show for a material folder: preview.jpg, else its base colour / diffuse map."""
    pv = _find_preview(folder)
    if pv:
        return pv
    best = ""
    try:
        for root, dirs, files in os.walk(folder):
            dirs[:] = [d for d in dirs if d.lower() != "imperfections"]
            for f in files:
                low = f.lower()
                if any(h in low for h in MAP_HINTS) and os.path.splitext(low)[1] in IMG:
                    return os.path.join(root, f)
                if not best and os.path.splitext(low)[1] in IMG:
                    best = os.path.join(root, f)
            if root.count(os.sep) - folder.count(os.sep) > 2:
                break
    except Exception:
        pass
    return best


def package_kind(folder):
    """A folder can be one asset: an ITQAN material (material_info.txt, or <key>_Corona / <key>_VRay subfolders)
    or a model package (model_info.txt / Import_*.ms)."""
    try:
        names = [n.lower() for n in os.listdir(folder)]
    except Exception:
        return ""
    if "material_info.txt" in names or "material.ini" in names:
        return "material"
    key = os.path.basename(folder.rstrip("\\/")).lower()
    if key + "_corona" in names or key + "_vray" in names:
        return "material"
    if "model_info.txt" in names or any(n.startswith("import_") and n.endswith(".ms") for n in names):
        return "model"
    return ""


def sidecar(path):
    """Same-name image next to a file (chair.max + chair.jpg)."""
    stem = os.path.splitext(path)[0]
    for e in (".jpg", ".png", ".jpeg"):
        for cand in (stem + e, stem + e.upper()):
            if os.path.isfile(cand):
                return cand
    return ""


def file_kind(path):
    ext = os.path.splitext(path)[1].lower()
    if ext == ".max":
        return "scene"
    if ext in MODEL:
        return "model"
    if ext == ".mat":
        return "matlib"
    if ext == ".ies":
        return "ies"
    if ext == ".hdr":
        return "hdri"
    if ext == ".exr":
        low = path.lower()
        return "hdri" if ("hdr" in low or "sky" in low or "environment" in low) else "map"
    if ext in IMG:
        return "map"
    return ""


def asset_for(path):
    if os.path.isdir(path):
        k = package_kind(path)
        if not k:
            return None
        return Asset(path, k, True, material_preview(path) if k == "material" else model_preview(path) if k == "model" else _find_preview(path))
    k = file_kind(path)
    if not k:
        return None
    # files inside a package folder are not separate assets
    pv = path if k == "map" else sidecar(path)
    return Asset(path, k, False, pv)


def list_folder(folder, recursive=False, kinds=None, limit=MAX_WALK):
    """Assets in a folder. Package folders count as one asset; their contents are skipped."""
    out = []
    if not os.path.isdir(folder):
        return out
    if package_kind(folder):
        a = asset_for(folder)
        return [a] if a and (not kinds or a.kind in kinds) else []
    stack = [folder]
    while stack and len(out) < limit:
        d = stack.pop(0)
        try:
            entries = sorted(os.scandir(d), key=lambda e: (not e.is_dir(), e.name.lower()))
        except Exception:
            continue
        sidecar_used = set()
        files = [e for e in entries if e.is_file()]
        stems = {}
        for e in files:
            stems.setdefault(os.path.splitext(e.name)[0].lower(), []).append(e.name.lower())
        for e in entries:
            if e.is_dir():
                if e.name.startswith(".") or e.name.lower() in ("thumbs", "__pycache__"):
                    continue
                if package_kind(e.path):
                    a = asset_for(e.path)
                    if a and (not kinds or a.kind in kinds):
                        out.append(a)
                elif recursive:
                    stack.append(e.path)
                continue
            k = file_kind(e.path)
            if not k:
                continue
            # an image that is only the preview of a model/scene beside it is not listed on its own
            if k == "map":
                st = os.path.splitext(e.name)[0].lower()
                if any(os.path.splitext(n)[1] in (".max", ".fbx", ".obj", ".3ds", ".mat") for n in stems.get(st, [])):
                    continue
            if kinds and k not in kinds:
                continue
            out.append(asset_for(e.path))
            if len(out) >= limit:
                break
    return [a for a in out if a]


def subfolders(folder):
    """Navigation children (not package folders)."""
    try:
        return [e.path for e in sorted(os.scandir(folder), key=lambda e: e.name.lower())
                if e.is_dir() and not e.name.startswith(".") and not package_kind(e.path)]
    except Exception:
        return []


# Arabic → English search words (file names are usually English)
AR = {
    "كنبة": "sofa", "كنب": "sofa", "أريكة": "sofa", "كرسي": "chair", "طاولة": "table", "ترابيزة": "table", "سرير": "bed", "دولاب": "wardrobe", "خزانة": "cabinet", "مكتب": "desk",
    "نجفة": "chandelier", "نجف": "chandelier", "أباجورة": "lamp", "اباجورة": "lamp", "إضاءة": "light", "سبوت": "spot", "مزهرية": "vase", "لوحة": "painting", "مرآة": "mirror",
    "سجادة": "rug", "ستارة": "curtain", "نبات": "plant", "شجرة": "tree", "نخلة": "palm", "زهور": "flower", "مطبخ": "kitchen", "حمام": "bath", "حوض": "sink", "باب": "door", "شباك": "window",
    "سيارة": "car", "شخص": "people", "رخام": "marble", "خشب": "wood", "باركيه": "parquet", "حجر": "stone", "طوب": "brick", "خرسانة": "concrete", "معدن": "metal", "قماش": "fabric", "جلد": "leather",
    "بلاط": "tile", "سيراميك": "ceramic", "سماء": "sky", "ليل": "night", "غروب": "sunset", "داخلي": "interior", "خارجي": "exterior",
}


def query_words(text):
    words = []
    for w in re.split(r"[\s,،]+", (text or "").strip().lower()):
        if not w:
            continue
        w2 = w[2:] if w.startswith("ال") and len(w) > 3 else w
        words.append(AR.get(w) or AR.get(w2) or w)
    return words


def matches(asset, words):
    if not words:
        return True
    hay = (asset.name + " " + os.path.basename(os.path.dirname(asset.path))).lower().replace("_", " ").replace("-", " ")
    return all(w in hay for w in words)


def search(roots, text, kinds=None, limit=600, cancel=lambda: False):
    words = query_words(text)
    out = []
    for r in roots:
        for a in list_folder(r, recursive=True, kinds=kinds, limit=MAX_WALK):
            if cancel():
                return out
            if matches(a, words):
                out.append(a)
                if len(out) >= limit:
                    return out
    return out
