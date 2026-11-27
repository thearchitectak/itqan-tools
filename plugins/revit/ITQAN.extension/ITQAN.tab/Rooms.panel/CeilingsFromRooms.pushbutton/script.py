# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | Create ceilings from room boundaries (Revit 2022+).
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
# Ceilings: Revit 2022+
from pyrevit import revit, forms, script
import itqan_rvt as it
if not it.require():
    script.exit()
doc = revit.doc
uidoc = revit.uidoc
T = u"أدوات إتقان"
from Autodesk.Revit.DB import FilteredElementCollector, CeilingType, Transaction, CurveLoop
from System.Collections.Generic import List
if it.revit_year(doc.Application) < 2022:
    forms.alert(u"إنشاء الأسقف المعلقة يتطلب Revit 2022 أو أحدث.", title=T)
    script.exit()
from Autodesk.Revit.DB import Ceiling
rooms = it.selected_or_all_rooms(doc, uidoc)
if not rooms:
    script.exit()
types = list(FilteredElementCollector(doc).OfClass(CeilingType))
names = sorted(set(t.get_Parameter(it.bip("SYMBOL_NAME_PARAM")).AsString() or u"" for t in types))
pick = forms.ask_for_one_item(names, default=names[0] if names else None, prompt=u"نوع السقف:", title=T)
if not pick:
    script.exit()
ctype = [t for t in types if (t.get_Parameter(it.bip("SYMBOL_NAME_PARAM")).AsString() or u"") == pick][0]
hs = forms.ask_for_string(default=u"2800", prompt=u"ارتفاع السقف عن المنسوب (مم):", title=T)
try:
    h_ft = it.mm_to_ft(float(hs or 2800))
except Exception:
    h_ft = it.mm_to_ft(2800)
made, failed = 0, []
t = Transaction(doc, u"ITQAN - أسقف من الغرف")
t.Start()
for room in rooms:
    try:
        loops = it.room_loops(room, True)
        if not loops:
            failed.append(room.Number)
            continue
        cls = List[CurveLoop]()
        for lp in loops:
            cls.Add(it.curve_loop(lp))
        c = Ceiling.Create(doc, cls, ctype.Id, room.LevelId)
        p = c.get_Parameter(it.bip("CEILING_HEIGHTABOVELEVEL_PARAM"))
        if p is not None and not p.IsReadOnly:
            p.Set(h_ft)
        made += 1
    except Exception as e:
        failed.append(u"%s (%s)" % (room.Number, e))
t.Commit()
msg = u"أُنشئ %d سقف." % made
if failed:
    msg += u"\nتعذّر إنشاء: " + u"، ".join(failed[:15])
forms.alert(msg, title=T)
