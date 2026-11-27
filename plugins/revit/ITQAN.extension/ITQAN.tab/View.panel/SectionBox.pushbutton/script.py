# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | Section box around the selection in 3D.
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
from pyrevit import revit, forms, script
import itqan_rvt as it
if not it.require():
    script.exit()
doc = revit.doc
uidoc = revit.uidoc
T = u"أدوات إتقان"
from Autodesk.Revit.DB import BoundingBoxXYZ, XYZ, View3D, ViewFamilyType, ViewFamily, FilteredElementCollector, Transaction
ids = list(uidoc.Selection.GetElementIds())
if not ids:
    forms.alert(u"حدد عنصرًا أو أكثر أولًا.", title=T)
    script.exit()
mn = [1e30, 1e30, 1e30]
mx = [-1e30, -1e30, -1e30]
for i in ids:
    bb = doc.GetElement(i).get_BoundingBox(None)
    if bb is None:
        continue
    for k, a in enumerate(("X", "Y", "Z")):
        mn[k] = min(mn[k], getattr(bb.Min, a))
        mx[k] = max(mx[k], getattr(bb.Max, a))
if mn[0] > mx[0]:
    forms.alert(u"تعذّر حساب حدود العناصر المحددة.", title=T)
    script.exit()
pad = it.mm_to_ft(300)
box = BoundingBoxXYZ()
box.Min = XYZ(mn[0] - pad, mn[1] - pad, mn[2] - pad)
box.Max = XYZ(mx[0] + pad, mx[1] + pad, mx[2] + pad)
v = doc.ActiveView
t = Transaction(doc, u"ITQAN - صندوق قطع")
t.Start()
if not isinstance(v, View3D) or v.IsTemplate:
    vft = [x for x in FilteredElementCollector(doc).OfClass(ViewFamilyType) if x.ViewFamily == ViewFamily.ThreeDimensional][0]
    v = View3D.CreateIsometric(doc, vft.Id)
    try:
        v.Name = u"ITQAN 3D - تحديد"
    except Exception:
        pass
v.SetSectionBox(box)
v.IsSectionBoxActive = True
t.Commit()
uidoc.ActiveView = v
