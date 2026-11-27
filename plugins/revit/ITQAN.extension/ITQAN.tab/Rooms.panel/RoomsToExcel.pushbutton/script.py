# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | Export rooms to a CSV file for Excel (m²).
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
from pyrevit import revit, forms, script
import itqan_rvt as it
if not it.require():
    script.exit()
doc = revit.doc
uidoc = revit.uidoc
T = u"أدوات إتقان"
import io, os
rooms = it.placed_rooms(doc)
if not rooms:
    forms.alert(u"لا توجد غرف موضوعة في المشروع.", title=T)
    script.exit()
path = forms.save_file(file_ext="csv", default_name=(doc.Title or u"rooms") + u"_rooms")
if not path:
    script.exit()
B = it.bip
rows = []
for r in rooms:
    rows.append([it.param_str(r, B("LEVEL_NAME")), r.Number or u"", it.param_str(r, B("ROOM_NAME")),
                 round(it.sqft_to_m2(r.Area), 2), round(it.ft_to_m(r.Perimeter), 2),
                 round(it.ft_to_m(r.UnboundedHeight), 2) if hasattr(r, "UnboundedHeight") else u"",
                 it.param_str(r, B("ROOM_DEPARTMENT")), it.param_str(r, B("ROOM_FINISH_FLOOR")),
                 it.param_str(r, B("ROOM_FINISH_WALL")), it.param_str(r, B("ROOM_FINISH_CEILING")), it.param_str(r, B("ROOM_FINISH_BASE"))])
rows.sort(key=lambda x: (x[0], x[1]))
head = [u"المنسوب", u"الرقم", u"الاسم", u"المساحة (م²)", u"المحيط (م)", u"الارتفاع (م)", u"القسم", u"تشطيب الأرضية", u"تشطيب الحوائط", u"تشطيب السقف", u"الوزرة"]
def cell(v):
    s = u"%s" % v
    return u'"' + s.replace(u'"', u'""') + u'"' if (u"," in s or u'"' in s or u"\n" in s) else s
lines = [u",".join(head)]
total, per = 0.0, {}
for row in rows:
    lines.append(u",".join(cell(v) for v in row))
    total += row[3]
    per[row[0]] = per.get(row[0], 0.0) + row[3]
lines.append(u"")
for lv in sorted(per):
    lines.append(u",".join([cell(lv), u"", u"إجمالي المنسوب", u"%.2f" % per[lv]]))
lines.append(u",".join([u"", u"", u"الإجمالي", u"%.2f" % total]))
with io.open(path, "w", encoding="utf-8-sig") as f:
    f.write(u"\r\n".join(lines) + u"\r\n")
if forms.alert(u"صُدّرت %d غرفة بإجمالي %.2f م².\nفتح الملف الآن؟" % (len(rows), total), title=T, yes=True, no=True):
    os.startfile(path)
