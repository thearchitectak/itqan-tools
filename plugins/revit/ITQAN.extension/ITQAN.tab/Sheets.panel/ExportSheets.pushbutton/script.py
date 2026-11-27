# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | Export sheets to PDF / DWG (PDF needs Revit 2022+).
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
# PDF export: Revit 2022+
from pyrevit import revit, forms, script
import itqan_rvt as it
if not it.require():
    script.exit()
doc = revit.doc
uidoc = revit.uidoc
T = u"أدوات إتقان"
import os, re
from Autodesk.Revit.DB import DWGExportOptions, ElementId
from System.Collections.Generic import List
sheets = forms.select_sheets(title=u"اختر اللوحات", use_selection=True)
if not sheets:
    script.exit()
year = it.revit_year(doc.Application)
opts = [u"PDF", u"DWG", u"PDF و DWG"] if year >= 2022 else [u"DWG"]
fmt = forms.CommandSwitchWindow.show(opts, message=u"صيغة التصدير:")
if not fmt:
    script.exit()
folder = forms.pick_folder(title=u"مجلد الحفظ")
if not folder:
    script.exit()
def clean(s):
    return re.sub(u'[\\\\/:*?"<>|]', u"_", s).strip()
done, failed = 0, []
for sh in sorted(sheets, key=lambda s: s.SheetNumber):
    name = clean(u"%s - %s" % (sh.SheetNumber, sh.Name))
    ids = List[ElementId]()
    ids.Add(sh.Id)
    try:
        if u"PDF" in fmt:
            from Autodesk.Revit.DB import PDFExportOptions
            po = PDFExportOptions()
            po.FileName = name
            po.Combine = True
            try:
                from Autodesk.Revit.DB import ZoomType
                po.ZoomType = ZoomType.Zoom
                po.ZoomPercentage = 100
            except Exception:
                pass
            doc.Export(folder, ids, po)
        if u"DWG" in fmt:
            do = DWGExportOptions()
            try:
                do.MergedViews = True
            except Exception:
                pass
            doc.Export(folder, name, ids, do)
        done += 1
    except Exception as e:
        failed.append(u"%s (%s)" % (sh.SheetNumber, e))
msg = u"صُدّرت %d لوحة إلى:\n%s" % (done, folder)
if failed:
    msg += u"\nتعذّر: " + u"، ".join(failed[:10])
if forms.alert(msg + u"\n\nفتح المجلد؟", title=T, yes=True, no=True):
    os.startfile(folder)
