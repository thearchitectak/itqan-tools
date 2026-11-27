# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | Create many sheets from Excel or a number series.
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
from pyrevit import revit, forms, script
import itqan_rvt as it
if not it.require():
    script.exit()
doc = revit.doc
uidoc = revit.uidoc
T = u"أدوات إتقان"
import clr
clr.AddReference("System.Windows.Forms")
from System.Windows.Forms import Clipboard
from Autodesk.Revit.DB import FilteredElementCollector, BuiltInCategory, ViewSheet, Transaction, ElementId
tbs = list(FilteredElementCollector(doc).OfCategory(BuiltInCategory.OST_TitleBlocks).WhereElementIsElementType())
tbmap = {}
for tb in tbs:
    tbmap[u"%s : %s" % (tb.FamilyName, tb.get_Parameter(it.bip("SYMBOL_NAME_PARAM")).AsString())] = tb.Id
names = sorted(tbmap.keys()) + [u"(بلا إطار)"]
tbn = forms.ask_for_one_item(names, default=names[0], prompt=u"إطار اللوحة (Title block):", title=T)
if not tbn:
    script.exit()
tbid = tbmap.get(tbn, ElementId.InvalidElementId)
mode = forms.CommandSwitchWindow.show([u"من الحافظة (عمودان من Excel: الرقم والاسم)", u"سلسلة أرقام"], message=u"مصدر اللوحات:")
if not mode:
    script.exit()
items = []
if mode.startswith(u"من"):
    txt = Clipboard.GetText() or u""
    for line in txt.splitlines():
        parts = [p.strip() for p in line.split(u"\t")]
        if parts and parts[0]:
            items.append((parts[0], parts[1] if len(parts) > 1 else u""))
    if not items:
        forms.alert(u"الحافظة فارغة. انسخ عمودين من Excel (رقم اللوحة واسمها) ثم أعد المحاولة.", title=T)
        script.exit()
else:
    first = forms.ask_for_string(default=u"A-101", prompt=u"رقم أول لوحة:", title=T)
    cnt = forms.ask_for_string(default=u"5", prompt=u"عدد اللوحات:", title=T)
    nm = forms.ask_for_string(default=u"مسقط", prompt=u"اسم اللوحات (يُضاف إليه رقم):", title=T)
    if not first or not cnt:
        script.exit()
    num = first
    for i in range(int(cnt)):
        items.append((num, u"%s %d" % (nm or u"", i + 1)))
        num = it.next_number(num)
existing = set(s.SheetNumber for s in FilteredElementCollector(doc).OfClass(ViewSheet))
made, skipped = 0, []
t = Transaction(doc, u"ITQAN - إنشاء لوحات")
t.Start()
for num, name in items:
    if num in existing:
        skipped.append(num)
        continue
    sh = ViewSheet.Create(doc, tbid)
    sh.SheetNumber = num
    if name:
        sh.Name = name
    existing.add(num)
    made += 1
t.Commit()
msg = u"أُنشئت %d لوحة." % made
if skipped:
    msg += u"\nأرقام موجودة من قبل تُركت: " + u"، ".join(skipped[:20])
forms.alert(msg, title=T)
