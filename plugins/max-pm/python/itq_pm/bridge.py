# Link between the standalone ITQAN app and a running 3ds Max (file-based queue, no network ports).
#   Max side  : start()  – heartbeat + executes queued commands (insert asset, open scene).
#   App side  : max_running(), send(action, path)
import os, json, time, uuid, glob

from .core import APP_DIR

BRIDGE = os.path.join(APP_DIR, "bridge")
QUEUE = os.path.join(BRIDGE, "commands")
BEAT = os.path.join(BRIDGE, "max_alive.json")
_timer = None
_licensed = None


def _ensure():
    os.makedirs(QUEUE, exist_ok=True)


# ---------------------------------------------------------------- app side
def max_running(max_age=6.0):
    try:
        with open(BEAT, "r", encoding="utf-8") as f:
            d = json.load(f)
        return time.time() - float(d.get("t", 0)) < max_age
    except Exception:
        return False


def send(action, path):
    _ensure()
    name = "%d_%s.json" % (int(time.time() * 1000), uuid.uuid4().hex[:8])
    tmp = os.path.join(QUEUE, name + ".tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump({"action": action, "path": path, "t": time.time()}, f, ensure_ascii=False)
    os.replace(tmp, os.path.join(QUEUE, name))
    return True


# ---------------------------------------------------------------- Max side
def _beat():
    try:
        _ensure()
        tmp = BEAT + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump({"t": time.time(), "pid": os.getpid()}, f)
        os.replace(tmp, BEAT)
    except Exception:
        pass


def _tick():
    global _licensed
    _beat()
    files = sorted(glob.glob(os.path.join(QUEUE, "*.json")))
    if not files:
        return
    if _licensed is None:
        try:
            from . import core
            _licensed = core.check(core.Settings())[0]
        except Exception:
            _licensed = False
    for f in files[:10]:
        try:
            with open(f, "r", encoding="utf-8") as h:
                cmd = json.load(h)
        except Exception:
            cmd = None
        try:
            os.remove(f)
        except Exception:
            pass
        if not cmd or not _licensed or time.time() - float(cmd.get("t", 0)) > 120:
            continue
        _run(cmd)


def _run(cmd):
    from . import scan, maxops
    try:
        import pymxs
        p = cmd.get("path", "")
        if cmd.get("action") == "open":
            maxops.open_scene(p)
        else:
            a = scan.asset_for(p)
            if a is None:
                return
            with pymxs.undo(True, "ITQAN insert"):
                maxops.insert(a)
            pymxs.runtime.redrawViews()
        try:
            from .core import Settings
            Settings().push_recent(p)
        except Exception:
            pass
    except Exception as e:
        print("ITQAN bridge:", e)


def start(interval_ms=800):
    """Called from the 3ds Max startup script."""
    global _timer
    if _timer is not None:
        return
    from PySide6 import QtCore
    _timer = QtCore.QTimer()
    _timer.setInterval(interval_ms)
    _timer.timeout.connect(_tick)
    _timer.start()
    _beat()
