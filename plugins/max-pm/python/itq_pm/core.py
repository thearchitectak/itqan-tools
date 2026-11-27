# Settings storage and subscription licence (activation code from the ITQAN Tools website).
import os, json, time, hashlib, platform, uuid, ssl, urllib.request, urllib.error

try:
    from .site_info import SITE, LIC_NAME
except Exception:  # development copy without generated info
    SITE, LIC_NAME = "https://itqan-tools.pages.dev", ""

TOOL_ID = "project-manager"
APP_DIR = os.path.join(os.environ.get("LOCALAPPDATA") or os.path.expanduser("~"), "ITQAN")
CFG_FILE = os.path.join(APP_DIR, "project_manager.json")
THUMB_DIR = os.path.join(APP_DIR, "thumbs")

DEFAULTS = {"roots": [], "favorites": [], "recent": [], "lang": "ar", "thumb": 128, "subfolders": False,
            "licence": {}, "last_root": "", "project_dir": "", "projects": [],
            "collections": {}, "sort": "name", "view": "grid", "details": True}


def _ensure_dirs():
    for d in (APP_DIR, THUMB_DIR):
        try:
            os.makedirs(d, exist_ok=True)
        except Exception:
            pass


class Settings(dict):
    def __init__(self):
        super().__init__(DEFAULTS)
        _ensure_dirs()
        try:
            with open(CFG_FILE, "r", encoding="utf-8") as f:
                data = json.load(f)
            if isinstance(data, dict):
                self.update(data)
        except Exception:
            pass
        for k, v in DEFAULTS.items():
            if k not in self or type(self[k]) is not type(v):
                self[k] = json.loads(json.dumps(v))

    def save(self):
        _ensure_dirs()
        tmp = CFG_FILE + ".tmp"
        try:
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(self, f, ensure_ascii=False, indent=1)
            os.replace(tmp, CFG_FILE)
        except Exception:
            pass

    def push_recent(self, path, limit=60):
        r = [p for p in self["recent"] if p != path]
        r.insert(0, path)
        self["recent"] = r[:limit]
        self.save()

    def rename_path(self, old, new):
        """Keeps favorites, recent items and collections pointing at a renamed file or folder."""
        for key in ("favorites", "recent"):
            self[key] = [new if p == old else p for p in self[key]]
        for name, items in self["collections"].items():
            self["collections"][name] = [new if p == old else p for p in items]
        self.save()

    def toggle_favorite(self, path):
        fav = self["favorites"]
        if path in fav:
            fav.remove(path)
        else:
            fav.insert(0, path)
        self.save()
        return path in fav


# ---------------------------------------------------------------- licence
def device_id():
    """Stable anonymous id for this computer (hash of the Windows MachineGuid)."""
    raw = ""
    try:
        import winreg
        k = winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Cryptography", 0, winreg.KEY_READ | getattr(winreg, "KEY_WOW64_64KEY", 0))
        raw = winreg.QueryValueEx(k, "MachineGuid")[0]
    except Exception:
        raw = "%s-%s" % (platform.node(), uuid.getnode())
    return "max-" + hashlib.sha256(("itqan|" + raw).encode("utf-8")).hexdigest()[:32]


def _post(path, body, timeout=15):
    data = json.dumps(body).encode("utf-8")
    req = urllib.request.Request(SITE.rstrip("/") + path, data=data, method="POST",
                                 headers={"content-type": "application/json", "user-agent": "ITQAN-Max-ProjectManager/1.0"})
    ctx = ssl.create_default_context()
    try:
        with urllib.request.urlopen(req, timeout=timeout, context=ctx) as r:
            return r.status, json.loads(r.read().decode("utf-8") or "{}")
    except urllib.error.HTTPError as e:
        try:
            return e.code, json.loads(e.read().decode("utf-8") or "{}")
        except Exception:
            return e.code, {}
    except Exception as e:
        return 0, {"error": str(e)}


def _store(settings, d):
    settings["licence"] = {"token": d.get("token", ""), "tools": d.get("tools", []), "tokenExp": d.get("tokenExp", 0),
                           "name": d.get("name", ""), "expires": d.get("expires"), "code": d.get("code", ""), "checked": time.time()}
    settings.save()


def _has_tool(lic):
    tools = lic.get("tools") or []
    return "*" in tools or TOOL_ID in tools


def activate(settings, code):
    st, d = _post("/api/license", {"action": "activate", "code": code.strip(), "device": device_id()})
    if st == 200 and d.get("token"):
        _store(settings, d)
        if not _has_tool(settings["licence"]):
            return False, "not_included"
        return True, ""
    return False, d.get("error") or ("offline" if st == 0 else "error")


def check(settings, force=False):
    """Returns (ok, reason). Refreshes the token every 12 hours; works offline until the token expires."""
    lic = settings.get("licence") or {}
    if not lic.get("token"):
        return False, "no_code"
    now_ms = time.time() * 1000
    stale = force or (time.time() - float(lic.get("checked") or 0) > 12 * 3600) or now_ms > float(lic.get("tokenExp") or 0)
    if stale:
        st, d = _post("/api/license", {"action": "refresh", "token": lic["token"], "device": device_id()})
        if st == 200 and d.get("token"):
            _store(settings, d)
            lic = settings["licence"]
        elif d.get("revoked") or st in (401, 403, 404):
            settings["licence"] = {}
            settings.save()
            return False, d.get("error") or "revoked"
        # offline: fall through and use the cached token while it is valid
    if now_ms > float(lic.get("tokenExp") or 0):
        return False, "expired_offline"
    if not _has_tool(lic):
        return False, "not_included"
    return True, ""


def logout(settings):
    settings["licence"] = {}
    settings.save()
