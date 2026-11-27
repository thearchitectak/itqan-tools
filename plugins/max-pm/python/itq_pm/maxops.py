# Everything that touches the 3ds Max scene (main thread only).
import os, shutil, configparser

try:
    from pymxs import runtime as rt
except Exception:  # outside 3ds Max (tests)
    rt = None


def _name(n):
    return rt.Name(n)


def selection():
    return list(rt.selection) if rt else []


def renderer_kind():
    try:
        c = str(rt.classOf(rt.renderers.current)).lower()
    except Exception:
        return ""
    if "corona" in c:
        return "corona"
    if "v_ray" in c or "vray" in c:
        return "vray"
    return c


def insert(asset):
    """Default action by type. Returns a short message."""
    p, k = asset.path, asset.kind
    if k == "scene":
        rt.mergeMaxFile(p, _name("select"), _name("autoRenameDups"), _name("useSceneMtlDups"), quiet=True)
        return os.path.basename(p)
    if k == "model":
        if asset.is_dir:
            scripts = [f for f in os.listdir(p) if f.lower().startswith("import_") and f.lower().endswith(".ms")]
            if scripts:
                rt.fileIn(os.path.join(p, scripts[0]))
                return asset.name
            files = [f for f in os.listdir(p) if os.path.splitext(f)[1].lower() in (".max", ".fbx", ".obj", ".3ds")]
            if not files:
                raise RuntimeError("No model file in this folder.")
            p = os.path.join(p, sorted(files, key=lambda f: [".max", ".fbx", ".obj", ".3ds"].index(os.path.splitext(f)[1].lower()))[0])
            if p.lower().endswith(".max"):
                rt.mergeMaxFile(p, _name("select"), _name("autoRenameDups"), _name("useSceneMtlDups"), quiet=True)
                return asset.name
        rt.importFile(p, _name("noPrompt"))
        return os.path.basename(p)
    if k == "material":
        return apply_material(asset)
    if k == "map":
        return apply_map(p)
    if k == "hdri":
        return set_environment(p)
    if k == "ies":
        return apply_ies(p)
    if k == "matlib":
        rt.loadMaterialLibrary(p)
        try:
            rt.MatEditor.mode = _name("advanced")
            rt.MatEditor.Open()
        except Exception:
            pass
        return os.path.basename(p)
    raise RuntimeError("Unsupported file.")


def open_scene(path):
    if rt.checkForSave():
        rt.loadMaxFile(path, useFileUnits=True, quiet=True)


def _assign(mat):
    objs = [o for o in selection() if rt.superClassOf(o) == rt.GeometryClass or rt.isProperty(o, "material")]
    if not objs:
        try:
            rt.meditMaterials[rt.activeMeditSlot - 1] = mat
        except Exception:
            pass
        return 0
    for o in objs:
        try:
            o.material = mat
        except Exception:
            pass
    return len(objs)


def apply_map(path):
    tex = rt.Bitmaptexture(filename=path)
    name = os.path.splitext(os.path.basename(path))[0]
    if renderer_kind() == "corona" and hasattr(rt, "CoronaPhysicalMtl"):
        m = rt.CoronaPhysicalMtl(name=name)
        try:
            m.baseTexmap = tex
        except Exception:
            m = None
    else:
        m = None
    if m is None:
        m = rt.PhysicalMaterial(name=name)
        m.base_color_map = tex
    n = _assign(m)
    try:
        rt.showTextureMap(m, True)
    except Exception:
        pass
    return n


def _ensure_itq_material_functions(mat_dir):
    """Loads ITQAN_Materials_Setup.ms (from the library root) so itq_corona / itq_vray are available."""
    if rt.execute("itq_corona != undefined and itq_vray != undefined"):
        return True
    root = os.path.dirname(os.path.dirname(mat_dir.rstrip("\\/")))  # <root>/Materials/<key>
    setup = os.path.join(root, "ITQAN_Materials_Setup.ms")
    if not os.path.isfile(setup):
        return False
    rt.execute("global ITQ_SYNC_ONLY = true")
    rt.fileIn(setup)
    return bool(rt.execute("itq_corona != undefined"))


def apply_material(asset):
    d = asset.path.rstrip("\\/")
    ini = os.path.join(d, "material_info.txt")
    if not os.path.isfile(ini):
        ini = os.path.join(d, "material.ini")
    cp = configparser.ConfigParser(interpolation=None)
    try:
        cp.read(ini, encoding="utf-8-sig")
    except Exception:
        pass
    sec = cp["material"] if cp.has_section("material") else {}
    key = sec.get("key", os.path.basename(d))
    ext = sec.get("ext", "jpg")
    metal = sec.get("metal", "0") == "1"
    try:
        disp = float(sec.get("displace_cm", "0") or 0)
    except Exception:
        disp = 0.0
    m = None
    if _ensure_itq_material_functions(d):
        kind = renderer_kind()
        order = ["vray", "corona"] if kind == "vray" else ["corona", "vray"]
        for r in order:
            sub = os.path.join(d, key + ("_Corona" if r == "corona" else "_VRay")) + "\\"
            if not os.path.isdir(sub):
                continue
            try:
                fn = rt.itq_corona if r == "corona" else rt.itq_vray
                m = fn(sub, key, ext, metal, disp)
                if m is not None:
                    break
            except Exception:
                m = None
    if m is None:  # no Corona / V-Ray: a Physical Material with the base colour map
        for sub in (key + "_Corona", key + "_VRay"):
            for sfx in ("BaseColor", "Diffuse"):
                f = os.path.join(d, sub, "%s_%s.%s" % (key, sfx, ext))
                if os.path.isfile(f):
                    return apply_map(f)
        raise RuntimeError("Material maps not found.")
    return _assign(m)


def set_environment(path):
    tex = rt.Bitmaptexture(filename=path)
    try:
        tex.coords.mappingType = 1  # environment
        tex.coords.mapping = 0      # spherical
    except Exception:
        pass
    rt.environmentMap = tex
    rt.useEnvironmentMap = True
    return os.path.basename(path)


def apply_ies(path):
    done = 0
    for o in selection():
        for prop, extra in (("iesFile", ("iesOn", True)), ("ies_file", None), ("webFile", ("distribution", 3))):
            if rt.isProperty(o, prop):
                try:
                    if extra:
                        setattr(o, extra[0], extra[1])
                    setattr(o, prop, path)
                    done += 1
                    break
                except Exception:
                    pass
    if done:
        return done
    try:
        l = rt.Free_Light(name=rt.uniqueName("ITQ_IES_"))
        l.distribution = 3
        l.webFile = path
        l.pos = rt.Point3(0, 0, rt.units.decodeValue("250cm"))
        rt.select(l)
    except Exception:
        raise RuntimeError("Could not create a photometric light.")
    return 1


# ---------------------------------------------------------------- scene files
_COLLECT_MS = r"""
(
	local out = #()
	for b in getClassInstances BitmapTexture where b.filename != undefined and b.filename != "" do append out #(b, "filename", b.filename)
	try (for b in getClassInstances CoronaBitmap where b.filename != undefined and b.filename != "" do append out #(b, "filename", b.filename)) catch ()
	try (for b in getClassInstances VRayBitmap where b.HDRIMapName != undefined and b.HDRIMapName != "" do append out #(b, "HDRIMapName", b.HDRIMapName)) catch ()
	for l in lights do
	(
		if (isProperty l #iesFile) and l.iesFile != undefined and l.iesFile != "" do append out #(l, "iesFile", l.iesFile)
		if (isProperty l #webFile) and l.webFile != undefined and l.webFile != "" do append out #(l, "webFile", l.webFile)
		if (isProperty l #ies_file) and l.ies_file != undefined and l.ies_file != "" do append out #(l, "ies_file", l.ies_file)
	)
	out
)
"""


def _resolve(p):
    if os.path.isfile(p):
        return p
    try:
        r = rt.mapPaths.getFullFilePath(p)
        if r and os.path.isfile(r):
            return r
    except Exception:
        pass
    return ""


def scene_files():
    """List of dicts: owner (MAXScript value), prop, path, found (resolved path or '')."""
    refs = rt.execute(_COLLECT_MS)
    out = []
    for r in refs:
        owner, prop, path = r[0], str(r[1]), str(r[2])
        try:
            label = str(owner.name)
        except Exception:
            label = str(rt.classOf(owner))
        out.append({"owner": owner, "prop": prop, "path": path, "found": _resolve(path), "label": label})
    return out


def relink(refs, folder):
    index = {}
    for root, _, files in os.walk(folder):
        for f in files:
            index.setdefault(f.lower(), os.path.join(root, f))
    n = 0
    for r in refs:
        if r["found"]:
            continue
        hit = index.get(os.path.basename(r["path"].replace("/", "\\").split("\\")[-1]).lower())
        if hit:
            try:
                setattr(r["owner"], r["prop"], hit)
                r["found"] = hit
                n += 1
            except Exception:
                pass
    return n


def collect(refs, folder):
    """Copies every found file into <folder>/maps (and IES into <folder>/ies), repaths, and saves the scene there."""
    if not rt.maxFileName:
        raise RuntimeError("unsaved")
    maps_dir = os.path.join(folder, "maps")
    os.makedirs(maps_dir, exist_ok=True)
    used, n = {}, 0
    for r in refs:
        src = r["found"]
        if not src:
            continue
        name = os.path.basename(src)
        sub = "ies" if name.lower().endswith(".ies") else "maps"
        dst_dir = os.path.join(folder, sub)
        os.makedirs(dst_dir, exist_ok=True)
        key = src.lower()
        if key not in used:
            dst = os.path.join(dst_dir, name)
            stem, ext = os.path.splitext(name)
            i = 1
            while os.path.exists(dst) and os.path.abspath(dst).lower() != os.path.abspath(src).lower() and os.path.getsize(dst) != os.path.getsize(src):
                dst = os.path.join(dst_dir, "%s_%d%s" % (stem, i, ext))
                i += 1
            if os.path.abspath(dst).lower() != os.path.abspath(src).lower():
                shutil.copy2(src, dst)
            used[key] = dst
            n += 1
        try:
            setattr(r["owner"], r["prop"], used[key])
            r["found"] = used[key]
        except Exception:
            pass
    scene = os.path.join(folder, rt.maxFileName)
    rt.saveMaxFile(scene, quiet=True)
    return n, scene


def set_project(folder, create=False):
    if create:
        try:
            rt.pathConfig.doProjectSetupStepsUsingDirectory(folder)
        except Exception:
            for d in ("scenes", "maps", "renderoutput", "ies", "proxies", "import", "export"):
                os.makedirs(os.path.join(folder, d), exist_ok=True)
    try:
        rt.pathConfig.setCurrentProjectFolder(folder)
    except Exception:
        pass
