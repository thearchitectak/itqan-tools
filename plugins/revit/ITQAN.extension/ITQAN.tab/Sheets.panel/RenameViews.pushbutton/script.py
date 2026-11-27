# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | Rename views: find/replace, prefix, suffix.
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
from pyrevit import revit, forms, script
import itqan_rvt as it
if not it.require():
    script.exit()
doc = revit.doc
uidoc = revit.uidoc
T = u"أدوات إتقان"
from Autodesk.Revit.DB import Transaction, FilteredElementCollector, View
views = forms.select_views(title=u"اختر المساقط", use_selection=True)
if not views:
    script.exit()
op = forms.CommandSwitchWindow.show([u"بحث واستبدال", u"إضافة بادئة", u"إضافة لاحقة"], message=u"العملية:")
if not op:
    script.exit()
if op == u"بحث واستبدال":
    a = forms.ask_for_string(default=u"", prompt=u"ابحث عن:", title=T)
    if not a:
        script.exit()
    b = forms.ask_for_string(default=u"", prompt=u"استبدل بـ:", title=T)
    f = lambda n: n.replace(a, b or u"")
elif op == u"إضافة بادئة":
    a = forms.ask_for_string(default=u"", prompt=u"البادئة:", title=T)
    f = lambda n: (a or u"") + n
else:
    a = forms.ask_for_string(default=u"", prompt=u"اللاحقة:", title=T)
    f = lambda n: n + (a or u"")
used = set(v.Name for v in FilteredElementCollector(doc).OfClass(View))
t = Transaction(doc, u"ITQAN - إعادة تسمية المساقط")
t.Start()
n = 0
for v in views:
    new = f(v.Name)
    if new == v.Name or not new:
        continue
    base, k = new, 2
    while new in used:
        new = u"%s (%d)" % (base, k)
        k += 1
    try:
        used.discard(v.Name)
        v.Name = new
        used.add(new)
        n += 1
    except Exception:
        pass
t.Commit()
forms.alert(u"أعيدت تسمية %d مسقط." % n, title=T)
