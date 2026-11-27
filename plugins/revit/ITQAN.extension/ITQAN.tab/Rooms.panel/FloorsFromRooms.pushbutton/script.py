# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | Create floors from room boundaries.
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
from pyrevit import revit, forms, script
import itqan_rvt as it
if not it.require():
    script.exit()
doc = revit.doc
uidoc = revit.uidoc
T = u"أدوات إتقان"
from Autodesk.Revit.DB import FilteredElementCollector, FloorType, Transaction, CurveArray, ElementId
from System.Collections.Generic import List
from Autodesk.Revit.DB import CurveLoop
rooms = it.selected_or_all_rooms(doc, uidoc)
if not rooms:
    script.exit()
types = [t for t in FilteredElementCollector(doc).OfClass(FloorType) if not t.IsFoundationSlab]
names = sorted(set(t.get_Parameter(it.bip("SYMBOL_NAME_PARAM")).AsString() or u"" for t in types))
pick = forms.ask_for_one_item(names, default=names[0] if names else None, prompt=u"نوع الأرضية:", title=T)
if not pick:
    script.exit()
ftype = [t for t in types if (t.get_Parameter(it.bip("SYMBOL_NAME_PARAM")).AsString() or u"") == pick][0]
off = forms.ask_for_string(default=u"0", prompt=u"ارتفاع الأرضية عن المنسوب (مم):", title=T)
try:
    off_ft = it.mm_to_ft(float(off or 0))
except Exception:
    off_ft = 0.0
new_api = it.revit_year(doc.Application) >= 2022
made, failed = 0, []
t = Transaction(doc, u"ITQAN - أرضيات من الغرف")
t.Start()
for room in rooms:
    try:
        loops = it.room_loops(room, True)
        if not loops:
            failed.append(room.Number)
            continue
        if new_api:
            from Autodesk.Revit.DB import Floor
            cls = List[CurveLoop]()
            for lp in loops:
                cls.Add(it.curve_loop(lp))
            fl = Floor.Create(doc, cls, ftype.Id, room.LevelId)
        else:
            ca = CurveArray()
            for c in loops[0]:
                ca.Append(c)
            fl = doc.Create.NewFloor(ca, ftype, doc.GetElement(room.LevelId), False)
        p = fl.get_Parameter(it.bip("FLOOR_HEIGHTABOVELEVEL_PARAM"))
        if p is not None and not p.IsReadOnly:
            p.Set(off_ft)
        made += 1
    except Exception as e:
        failed.append(u"%s (%s)" % (room.Number, e))
t.Commit()
msg = u"أُنشئت %d أرضية." % made
if failed:
    msg += u"\nتعذّر إنشاء: " + u"، ".join(failed[:15])
if not new_api:
    msg += u"\n(في Revit 2021 وما قبله تُنشأ الحدود الخارجية فقط دون الفتحات الداخلية.)"
forms.alert(msg, title=T)
