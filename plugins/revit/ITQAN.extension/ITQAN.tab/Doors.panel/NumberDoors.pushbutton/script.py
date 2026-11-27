# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | Number doors by room or in sequence.
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
from pyrevit import revit, forms, script
import itqan_rvt as it
if not it.require():
    script.exit()
doc = revit.doc
uidoc = revit.uidoc
T = u"أدوات إتقان"
from Autodesk.Revit.DB import FilteredElementCollector, BuiltInCategory, Transaction, Category
DOOR_CAT = it.eid_int(Category.GetCategory(doc, BuiltInCategory.OST_Doors).Id)
mode = forms.CommandSwitchWindow.show([u"حسب رقم الغرفة (101-A)", u"تسلسل (D01، D02…)"], message=u"طريقة ترقيم الأبواب:")
if not mode:
    script.exit()
sel = [doc.GetElement(i) for i in uidoc.Selection.GetElementIds()]
doors = [d for d in sel if d is not None and d.Category is not None and it.eid_int(d.Category.Id) == DOOR_CAT]
if not doors:
    doors = list(FilteredElementCollector(doc).OfCategory(BuiltInCategory.OST_Doors).WhereElementIsNotElementType())
if not doors:
    forms.alert(u"لا توجد أبواب.", title=T)
    script.exit()
def loc(d):
    try:
        p = d.Location.Point
        return (round(p.Y, 2), round(p.X, 2))
    except Exception:
        return (0, 0)
phases = list(doc.Phases)
phase = phases[-1] if phases else None
def room_of(d):
    for attr in ("ToRoom", "FromRoom"):
        r = None
        try:
            r = getattr(d, "get_" + attr)(phase)
        except Exception:
            try:
                r = getattr(d, attr)[phase]
            except Exception:
                r = None
        if r is not None:
            return r
    return None
marks = {}
if mode.startswith(u"حسب"):
    groups = {}
    nor = []
    for d in doors:
        r = room_of(d)
        if r is None:
            nor.append(d)
        else:
            groups.setdefault(r.Number or u"?", []).append(d)
    for num, ds in groups.items():
        ds.sort(key=loc)
        for i, d in enumerate(ds):
            marks[d.Id] = num if len(ds) == 1 else u"%s-%s" % (num, it.letters(i))
    nor.sort(key=loc)
    for i, d in enumerate(nor):
        marks[d.Id] = u"D-%02d" % (i + 1)
else:
    pre = forms.ask_for_string(default=u"D", prompt=u"البادئة:", title=T)
    if pre is None:
        script.exit()
    doors.sort(key=lambda d: (it.param_str(d, it.bip("FAMILY_LEVEL_PARAM")), loc(d)))
    w = max(2, len(str(len(doors))))
    for i, d in enumerate(doors):
        marks[d.Id] = u"%s%s" % (pre, str(i + 1).zfill(w))
t = Transaction(doc, u"ITQAN - ترقيم الأبواب")
t.Start()
n = 0
for d in doors:
    p = d.get_Parameter(it.bip("ALL_MODEL_MARK"))
    if p is not None and not p.IsReadOnly and d.Id in marks:
        p.Set(marks[d.Id])
        n += 1
t.Commit()
forms.alert(u"رُقّم %d باب." % n, title=T)
