# Everything that touches the 3ds Max scene (main thread only).
import os, re, shutil, zipfile, tempfile, configparser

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


# ---------------------------------------------------------------- XRef
def xref_scene(path):
    rt.xrefs.addNewXRefFile(path)
    return os.path.basename(path)


def xref_objects(path):
    try:
        rt.objXRefMgr.AddXRefItemsFromFile(path)
    except Exception:
        rt.execute('objXRefMgr.AddXRefItemsFromFile @"%s"' % path.replace('"', ''))
    return os.path.basename(path)


# ---------------------------------------------------------------- scene statistics
_STATS_MS = r"""
(
	local f = 0, v = 0
	for o in geometry do (try (local pc = getPolygonCount o; f += pc[1]; v += pc[2]) catch ())
	local nh = 0
	for o in objects where o.isHidden do nh += 1
	#(objects.count, geometry.count, shapes.count, lights.count, cameras.count, helpers.count, f, v, sceneMaterials.count, nh, (units.SystemType as string), ((classOf renderers.current) as string), xrefs.getXRefFileCount())
)
"""


def scene_stats():
    r = list(rt.execute(_STATS_MS))
    keys = ("objects", "geometry", "shapes", "lights", "cameras", "helpers", "faces", "verts", "materials", "hidden", "units", "renderer", "xrefs")
    d = {k: (str(v) if k in ("units", "renderer") else int(v)) for k, v in zip(keys, r)}
    path = os.path.join(str(rt.maxFilePath or ""), str(rt.maxFileName or ""))
    d["file"] = path if rt.maxFileName else ""
    try:
        d["size"] = os.path.getsize(path) if rt.maxFileName else 0
    except Exception:
        d["size"] = 0
    return d


# ---------------------------------------------------------------- file references: selection and paths
def select_users(refs):
    """Selects the scene objects that use the given files (lights themselves, or objects whose material uses the map)."""
    nodes = []
    for r in refs:
        o = r["owner"]
        try:
            if rt.isValidNode(o):
                nodes.append(o)
                continue
        except Exception:
            pass
        try:
            for n in rt.refs.dependentNodes(o):
                nodes.append(n)
        except Exception:
            pass
    uniq = []
    for n in nodes:
        if n not in uniq:
            uniq.append(n)
    rt.clearSelection()
    if uniq:
        rt.select(uniq)
    return len(uniq)


def _set_ref(r, value, known=""):
    """Sets a file reference; known = the real file, kept when Max resolves relative or bare names through the project / map paths."""
    try:
        setattr(r["owner"], r["prop"], value)
        r["path"] = value
        r["found"] = _resolve(value) or (known if known and os.path.isfile(known) else "")
        return True
    except Exception:
        return False


def repath(refs, folder):
    """Points the given references at the file with the same name in folder."""
    n = 0
    for r in refs:
        name = os.path.basename(r["path"].replace("/", "\\").split("\\")[-1])
        cand = os.path.join(folder, name)
        if os.path.isfile(cand) and _set_ref(r, cand):
            n += 1
    return n


def make_relative(refs, base):
    n = 0
    for r in refs:
        src = r["found"]
        if not src:
            continue
        try:
            rel = os.path.relpath(src, base)
        except ValueError:  # another drive
            continue
        if _set_ref(r, rel, src):
            n += 1
    return n


def make_absolute(refs):
    n = 0
    for r in refs:
        if r["found"] and os.path.abspath(r["found"]) != r["path"] and _set_ref(r, os.path.abspath(r["found"])):
            n += 1
    return n


def strip_paths(refs):
    n = 0
    for r in refs:
        name = os.path.basename(r["path"].replace("/", "\\").split("\\")[-1])
        if name and name != r["path"] and _set_ref(r, name, r["found"]):
            n += 1
    return n


# ---------------------------------------------------------------- saving with versions
_VER = re.compile(r"^(.*?)([_ .-]?v)(\d+)$", re.I)


def next_version(path):
    """scene.max -> scene_v001.max, scene_v007.max -> scene_v008.max (first free number)."""
    d, base = os.path.split(path)
    stem, ext = os.path.splitext(base)
    m = _VER.match(stem)
    if m:
        head, sep, num = m.group(1), m.group(2), m.group(3)
        n, width = int(num) + 1, len(num)
    else:
        head, sep, n, width = stem, "_v", 1, 3
    while True:
        cand = os.path.join(d, "%s%s%0*d%s" % (head, sep, width, n, ext or ".max"))
        if not os.path.exists(cand):
            return cand
        n += 1


def incremental_save():
    if not rt.maxFileName:
        raise RuntimeError("unsaved")
    new = next_version(os.path.join(str(rt.maxFilePath), str(rt.maxFileName)))
    rt.saveMaxFile(new, quiet=True)
    return new


def save_to_project(project, name=""):
    """Saves the scene as <project>/scenes/<name>_v###.max (next free version)."""
    scenes = os.path.join(project, "scenes")
    os.makedirs(scenes, exist_ok=True)
    stem = name or (os.path.splitext(str(rt.maxFileName))[0] if rt.maxFileName else "scene")
    m = _VER.match(stem)
    if m:
        stem = m.group(1)
    new = next_version(os.path.join(scenes, stem + "_v000.max"))
    rt.saveMaxFile(new, quiet=True)
    return new


def set_render_output(project, ext=".png"):
    """Render output -> <project>/renderoutput/<scene>/<scene>.<ext>, saving switched on."""
    stem = os.path.splitext(str(rt.maxFileName))[0] if rt.maxFileName else "render"
    m = _VER.match(stem)
    if m:
        stem = m.group(1)
    cur = str(rt.rendOutputFilename or "")
    if cur and os.path.splitext(cur)[1]:
        ext = os.path.splitext(cur)[1]
    d = os.path.join(project, "renderoutput", stem)
    os.makedirs(d, exist_ok=True)
    try:
        rt.renderSceneDialog.close()
    except Exception:
        pass
    rt.rendOutputFilename = os.path.join(d, stem + ext)
    rt.rendSaveFile = True
    return rt.rendOutputFilename


# ---------------------------------------------------------------- archive (scene + all its files in one ZIP)
def archive(refs, zip_path):
    """Writes a ZIP with a copy of the scene whose files point at the maps and ies folders inside the archive.
    The open scene keeps its name and its original paths."""
    if not rt.maxFileName:
        raise RuntimeError("unsaved")
    stem = os.path.splitext(str(rt.maxFileName))[0]
    tmp = tempfile.mkdtemp(prefix="itq_arc_")
    names, plan, originals = {}, [], []
    for r in refs:
        src = r["found"]
        if not src:
            continue
        key = src.lower()
        if key not in names:
            base = os.path.basename(src)
            sub = "ies" if base.lower().endswith(".ies") else "maps"
            arc = sub + "\\" + base
            i = 1
            while arc.lower() in (v.lower() for v in names.values()):
                st, ex = os.path.splitext(base)
                arc = "%s\\%s_%d%s" % (sub, st, i, ex)
                i += 1
            names[key] = arc
            plan.append((src, arc))
        try:
            originals.append((r, getattr(r["owner"], r["prop"])))
            setattr(r["owner"], r["prop"], names[key])
        except Exception:
            pass
    scene_tmp = os.path.join(tmp, stem + ".max")
    try:
        rt.saveMaxFile(scene_tmp, useNewFile=False, quiet=True)
    finally:
        for r, old in originals:
            try:
                setattr(r["owner"], r["prop"], old)
            except Exception:
                pass
    missing = [r["path"] for r in refs if not r["found"]]
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED, allowZip64=True) as z:
        z.write(scene_tmp, stem + ".max")
        for src, arc in plan:
            z.write(src, arc.replace("\\", "/"))
        readme = ("ITQAN Tools - project archive\r\n\r\n"
                  "1) Extract this ZIP to a folder.\r\n"
                  "2) In 3ds Max set the project folder to that folder (File > Project > Set Active Project), then open %s.max.\r\n"
                  "   The maps are in maps\\ and the IES files in ies\\ (relative paths).\r\n"
                  "   Or open the scene and use Project Manager > Scene > Find missing files in this folder.\r\n" % stem)
        if missing:
            readme += "\r\nFiles that were already missing (%d):\r\n" % len(missing) + "\r\n".join(missing) + "\r\n"
        z.writestr("README.txt", readme)
    shutil.rmtree(tmp, ignore_errors=True)
    return len(plan), len(missing)
