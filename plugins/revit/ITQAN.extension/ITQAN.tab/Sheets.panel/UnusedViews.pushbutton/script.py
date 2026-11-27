# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | Find and delete views that are not on sheets.
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
from pyrevit import revit, forms, script
import itqan_rvt as it
if not it.require():
    script.exit()
doc = revit.doc
uidoc = revit.uidoc
T = u"أدوات إتقان"
from Autodesk.Revit.DB import FilteredElementCollector, View, Viewport, ScheduleSheetInstance, ViewType, Transaction, ElementId
from System.Collections.Generic import List
on_sheet = set()
for vp in FilteredElementCollector(doc).OfClass(Viewport):
    on_sheet.add(it.eid_int(vp.ViewId))
for si in FilteredElementCollector(doc).OfClass(ScheduleSheetInstance):
    on_sheet.add(it.eid_int(si.ScheduleId))
skip_types = (ViewType.DrawingSheet, ViewType.ProjectBrowser, ViewType.SystemBrowser, ViewType.Internal, ViewType.Undefined)
active = it.eid_int(doc.ActiveView.Id)
class Item(object):
    def __init__(self, v):
        self.v = v
    @property
    def name(self):
        return u"%s  ·  %s" % (self.v.Name, self.v.ViewType)
    def __str__(self):
        return self.name
cands = []
for v in FilteredElementCollector(doc).OfClass(View):
    try:
        if v.IsTemplate or v.ViewType in skip_types or it.eid_int(v.Id) == active:
            continue
        if it.eid_int(v.Id) in on_sheet:
            continue
        if v.ViewType == ViewType.Schedule and (v.IsTitleblockRevisionSchedule if hasattr(v, "IsTitleblockRevisionSchedule") else False):
            continue
        # a parent view whose dependent views are on sheets stays
        try:
            if any(it.eid_int(d) in on_sheet for d in v.GetDependentViewIds()):
                continue
        except Exception:
            pass
        cands.append(Item(v))
    except Exception:
        pass
if not cands:
    forms.alert(u"كل المساقط مستخدمة على لوحات.", title=T)
    script.exit()
cands.sort(key=lambda x: (u"%s" % x.v.ViewType, x.v.Name))
picked = forms.SelectFromList.show(cands, title=u"مساقط غير موضوعة على لوحات (%d)" % len(cands), multiselect=True, button_name=u"حذف المحدد")
if not picked:
    script.exit()
if not forms.alert(u"حذف %d مسقط نهائيًا؟" % len(picked), title=T, yes=True, no=True):
    script.exit()
t = Transaction(doc, u"ITQAN - حذف المساقط غير المستخدمة")
t.Start()
n = 0
for p in picked:
    try:
        doc.Delete(p.v.Id)
        n += 1
    except Exception:
        pass
t.Commit()
forms.alert(u"حُذف %d مسقط." % n, title=T)
