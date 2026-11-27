# Reads the external files a .max scene uses, without 3ds Max (from the scene's asset metadata stream).
import os, re

PATH_RX = re.compile(r"((?:[A-Za-z]:\\|\\\\|\.{1,2}\\|[A-Za-z0-9_\-. ()]+\\)[^\x00-\x1f\"<>|*?]{2,400}?\.(?:jpe?g|png|tiff?|tga|bmp|exr|hdr|hdri|psd|tx|dds|ies|vrmesh|cgeo|vrscene|abc|fbx|obj|max|gif|webp|mov|mp4|avi))", re.I)
EXTS = (".jpg", ".jpeg", ".png", ".tif", ".tiff", ".tga", ".bmp", ".exr", ".hdr", ".psd", ".ies", ".vrmesh", ".cgeo", ".abc", ".fbx", ".obj", ".max", ".tx", ".dds", ".gif", ".webp", ".mov", ".mp4", ".avi")


def _strings_utf16(data):
    try:
        text = data.decode("utf-16-le", errors="ignore")
    except Exception:
        return []
    return [m.group(1) for m in PATH_RX.finditer(text)]


def assets_of(max_path):
    """Returns a sorted list of unique asset paths referenced by a .max file."""
    found = []
    try:
        from itq_pm import olefile
        if olefile.isOleFile(max_path):
            ole = olefile.OleFileIO(max_path)
            streams = ["/".join(s) for s in ole.listdir()]
            for name in streams:
                if "FileAssetMetaData" in name:
                    found += _strings_utf16(ole.openstream(name).read())
            ole.close()
    except Exception:
        pass
    if not found:  # fallback: scan the beginning of the file
        try:
            with open(max_path, "rb") as f:
                data = f.read(64 << 20)
            found += _strings_utf16(data)
            found += _strings_utf16(data[1:])
        except Exception:
            pass
    out, seen = [], set()
    for p in found:
        p = p.strip().strip("\x00")
        if not p.lower().endswith(EXTS):
            continue
        k = p.lower()
        if k not in seen:
            seen.add(k)
            out.append(p)
    return sorted(out, key=str.lower)


def resolve(asset, scene_path, extra_dirs=(), finder=None):
    """Finds an asset on disk: absolute path, next to the scene, in the scene's maps folders, or in extra folders."""
    if os.path.isabs(asset) and os.path.isfile(asset):
        return asset
    norm = asset.replace("\\", os.sep).replace("/", os.sep)
    base = norm.split(os.sep)[-1]
    sd = os.path.dirname(scene_path)
    cands = [os.path.normpath(os.path.join(sd, norm))] if not os.path.isabs(asset) and not asset[1:2] == ":" else []
    # the scene folder and up to two parents (project/scenes/x.max → project/maps)
    levels = [sd, os.path.dirname(sd), os.path.dirname(os.path.dirname(sd))]
    for lv in levels:
        for d in ("", "maps", "textures", "tex", "sourceimages", "ies", os.path.join("sceneassets", "images")):
            cands.append(os.path.join(lv, d, base))
    for d in extra_dirs:
        cands.append(os.path.join(d, base))
    for c in cands:
        if os.path.isfile(c):
            return os.path.normpath(c)
    return finder(base) if finder else ""


def archive(max_path, zip_path, progress=None, finder=None):
    """Zips the scene with all found assets (maps/ and ies/ folders). Returns (found, missing list)."""
    import zipfile
    refs = assets_of(max_path)
    missing, found = [], 0
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED, allowZip64=True) as z:
        z.write(max_path, os.path.basename(max_path))
        names = set()
        for i, a in enumerate(refs):
            p = resolve(a, max_path, finder=finder)
            if not p:
                missing.append(a)
                continue
            sub = "ies" if p.lower().endswith(".ies") else "maps"
            n = sub + "/" + os.path.basename(p)
            if n.lower() in names:
                continue
            names.add(n.lower())
            z.write(p, n)
            found += 1
            if progress:
                progress(i + 1, len(refs))
        z.writestr("README.txt", "ITQAN Project archive\r\nOpen the .max file, then use the ITQAN Project Manager (Scene tab > Find them in a folder) and pick the 'maps' folder if any path is missing.\r\n")
    return found, missing
