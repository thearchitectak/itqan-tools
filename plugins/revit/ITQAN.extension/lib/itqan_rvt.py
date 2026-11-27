# -*- coding: utf-8 -*-
# ITQAN Tools for Revit — shared helpers: subscription licence, units, Revit-version differences.
# Works with pyRevit on IronPython 2.7 and CPython 3 (no f-strings, no py3-only syntax).
# Supported: Revit 2019 - 2026 with pyRevit 4.8 or newer.
import os
import io
import json
import time
import hashlib

import clr
clr.AddReference("System")
from System import Environment
from System.Net import WebClient, ServicePointManager, SecurityProtocolType
from System.Text import Encoding

try:
    from itqan_site import SITE, LIC_NAME
except Exception:  # development copy without the generated file
    SITE, LIC_NAME = "https://itqan-tools.pages.dev", ""

TOOL_ID = "revit-tools"
VERSION = "1.0.0"
APP_DIR = os.path.join(os.environ.get("APPDATA") or os.path.expanduser("~"), "ITQAN")
LIC_FILE = os.path.join(APP_DIR, "revit_license.json")

FT_TO_M = 0.3048
SQFT_TO_M2 = 0.09290304
CUFT_TO_M3 = 0.028316846592


# ---------------------------------------------------------------- units (Revit stores feet internally)
def m_to_ft(v):
    return float(v) / FT_TO_M


def mm_to_ft(v):
    return float(v) / 304.8


def ft_to_m(v):
    return float(v) * FT_TO_M


def sqft_to_m2(v):
    return float(v) * SQFT_TO_M2


def eid_int(eid):
    """ElementId as a number (Revit 2024+ uses .Value, older versions .IntegerValue)."""
    try:
        return int(eid.Value)
    except Exception:
        return int(eid.IntegerValue)


def revit_year(app):
    try:
        return int(app.VersionNumber)
    except Exception:
        return 0


def param_str(el, bip):
    p = el.get_Parameter(bip)
    if p is None:
        return u""
    s = p.AsString()
    if s is None:
        s = p.AsValueString()
    return s or u""


def next_number(s):
    """'101' -> '102', 'A-09' -> 'A-10', 'R' -> 'R1' (keeps the width of the trailing digits)."""
    s = s or u""
    i = len(s)
    while i > 0 and s[i - 1].isdigit():
        i -= 1
    head, digits = s[:i], s[i:]
    if not digits:
        return s + u"1"
    return head + str(int(digits) + 1).zfill(len(digits))


# ---------------------------------------------------------------- licence (same codes as the ITQAN Tools website)
def _load():
    try:
        with io.open(LIC_FILE, "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return {}


def _save(d):
    try:
        if not os.path.isdir(APP_DIR):
            os.makedirs(APP_DIR)
        with io.open(LIC_FILE, "w", encoding="utf-8") as f:
            f.write(json.dumps(d, ensure_ascii=False))
    except Exception:
        pass


def device_id():
    raw = u""
    try:
        from Microsoft.Win32 import Registry
        k = Registry.LocalMachine.OpenSubKey(r"SOFTWARE\Microsoft\Cryptography")
        raw = u"%s" % k.GetValue("MachineGuid")
    except Exception:
        raw = u"%s-%s" % (Environment.MachineName, Environment.UserName)
    return "rvt-" + hashlib.sha256((u"itqan|" + raw).encode("utf-8")).hexdigest()[:32]


def _post(path, body):
    """POST JSON through .NET (works in both pyRevit engines). Returns (status, dict)."""
    try:
        ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12
    except Exception:
        pass
    wc = WebClient()
    wc.Headers.Add("content-type", "application/json")
    wc.Headers.Add("user-agent", "ITQAN-Revit/" + VERSION)
    wc.Encoding = Encoding.UTF8
    from System.Net import WebException
    from System.IO import StreamReader
    try:
        txt = wc.UploadString(SITE.rstrip("/") + path, "POST", json.dumps(body))
        return 200, json.loads(txt or "{}")
    except WebException as we:
        status, data = 0, {}
        try:
            resp = we.Response
            if resp is not None:
                status = int(resp.StatusCode)
                data = json.loads(StreamReader(resp.GetResponseStream()).ReadToEnd() or "{}")
        except Exception:
            pass
        return status, data
    except Exception:
        return 0, {}


def _has_tool(lic):
    tools = lic.get("tools") or []
    return "*" in tools or TOOL_ID in tools


def _store(d):
    lic = {"token": d.get("token", ""), "tools": d.get("tools", []), "tokenExp": d.get("tokenExp", 0),
           "name": d.get("name", ""), "expires": d.get("expires"), "code": d.get("code", ""), "checked": time.time()}
    _save(lic)
    return lic


def activate(code):
    st, d = _post("/api/license", {"action": "activate", "code": code.strip(), "device": device_id()})
    if st == 200 and d.get("token"):
        lic = _store(d)
        return (True, u"") if _has_tool(lic) else (False, u"اشتراكك لا يشمل أدوات Revit.")
    return False, d.get("error") or (u"لا يوجد اتصال بالإنترنت." if st == 0 else u"تعذّر التفعيل.")


def status():
    """(ok, message). Refreshes the token every 12 hours; works offline while the token is valid."""
    lic = _load()
    if not lic.get("token"):
        return False, u"no_code"
    now_ms = time.time() * 1000
    if time.time() - float(lic.get("checked") or 0) > 12 * 3600 or now_ms > float(lic.get("tokenExp") or 0):
        st, d = _post("/api/license", {"action": "refresh", "token": lic["token"], "device": device_id()})
        if st == 200 and d.get("token"):
            lic = _store(d)
        elif d.get("revoked") or st in (401, 403, 404):
            _save({})
            return False, d.get("error") or u"انتهى الاشتراك أو أُوقف."
    if now_ms > float(lic.get("tokenExp") or 0):
        return False, u"تعذّر التحقق من الاشتراك. اتصل بالإنترنت ثم أعد المحاولة."
    if not _has_tool(lic):
        return False, u"اشتراكك لا يشمل أدوات Revit."
    return True, u""


def licence_info():
    return _load()


def sign_out():
    _save({})


def require():
    """Call at the start of every tool. Asks for the code when needed. Returns True when the tool may run."""
    from pyrevit import forms
    ok, msg = status()
    if ok:
        return True
    if msg != u"no_code":
        forms.alert(msg, title=u"أدوات إتقان")
    code = forms.ask_for_string(default=u"", prompt=u"أدخل كود الاشتراك الذي وصلك من إتقان (ITQ-XXXX-XXXX-XXXX):",
                                title=u"تفعيل أدوات إتقان لـ Revit")
    if not code:
        return False
    ok, err = activate(code)
    if not ok:
        forms.alert(err, title=u"أدوات إتقان")
        return False
    forms.alert(u"تم التفعيل. شكرًا لاشتراكك.", title=u"أدوات إتقان")
    return True


# ---------------------------------------------------------------- rooms
def room_loops(room, finish=True):
    """Boundary loops of a room as lists of curves (outer loop first)."""
    from Autodesk.Revit.DB import SpatialElementBoundaryOptions, SpatialElementBoundaryLocation
    opt = SpatialElementBoundaryOptions()
    opt.SpatialElementBoundaryLocation = SpatialElementBoundaryLocation.Finish if finish else SpatialElementBoundaryLocation.Center
    loops = []
    segs = room.GetBoundarySegments(opt)
    if not segs:
        return loops
    for loop in segs:
        curves = [s.GetCurve() for s in loop]
        if len(curves) >= 2:
            loops.append(curves)
    return loops


def curve_loop(curves):
    from Autodesk.Revit.DB import CurveLoop
    cl = CurveLoop()
    for c in curves:
        cl.Append(c)
    return cl


def placed_rooms(doc, only_selected_ids=None):
    from Autodesk.Revit.DB import FilteredElementCollector, BuiltInCategory
    out = []
    for r in FilteredElementCollector(doc).OfCategory(BuiltInCategory.OST_Rooms).WhereElementIsNotElementType():
        try:
            if r.Area <= 0 or r.Location is None:
                continue
        except Exception:
            continue
        if only_selected_ids is not None and eid_int(r.Id) not in only_selected_ids:
            continue
        out.append(r)
    return out


def selected_or_all_rooms(doc, uidoc):
    """Rooms in the current selection, or (after asking) every placed room in the model."""
    from pyrevit import forms
    sel = set(eid_int(i) for i in uidoc.Selection.GetElementIds())
    rooms = placed_rooms(doc, sel) if sel else []
    if rooms:
        return rooms
    rooms = placed_rooms(doc)
    if not rooms:
        forms.alert(u"لا توجد غرف موضوعة في المشروع.", title=u"أدوات إتقان")
        return []
    items = sorted(rooms, key=lambda r: (param_str(r, bip("LEVEL_NAME")), r.Number or u""))
    picked = forms.SelectFromList.show([RoomItem(r) for r in items], title=u"اختر الغرف", multiselect=True, button_name=u"متابعة")
    return [p.room for p in picked] if picked else []


def bip(name):
    from Autodesk.Revit.DB import BuiltInParameter
    return getattr(BuiltInParameter, name)


class RoomItem(object):
    def __init__(self, room):
        self.room = room

    @property
    def name(self):
        lv = param_str(self.room, bip("LEVEL_NAME"))
        return u"%s  %s  ·  %s  (%.2f m²)" % (self.room.Number or u"", param_str(self.room, bip("ROOM_NAME")), lv, sqft_to_m2(self.room.Area))

    def __str__(self):
        return self.name


def letters(i):
    """0 -> A, 25 -> Z, 26 -> AA"""
    s = u""
    i += 1
    while i > 0:
        i, r = divmod(i - 1, 26)
        s = u"ABCDEFGHIJKLMNOPQRSTUVWXYZ"[r] + s
    return s
