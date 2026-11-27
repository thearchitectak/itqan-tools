# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | Renumber rooms by clicking them in order.
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
from pyrevit import revit, forms, script
import itqan_rvt as it
if not it.require():
    script.exit()
doc = revit.doc
uidoc = revit.uidoc
T = u"أدوات إتقان"
from Autodesk.Revit.DB import BuiltInCategory, FilteredElementCollector, Transaction
start = forms.ask_for_string(default=u"101", prompt=u"رقم أول غرفة (مثل 101 أو G-01):", title=T)
if not start:
    script.exit()
num = start
n = 0
while True:
    try:
        room = revit.pick_element_by_category(BuiltInCategory.OST_Rooms, u"انقر الغرفة رقم " + num + u" (Esc للإنهاء)")
    except Exception:
        room = None
    if room is None:
        break
    t = Transaction(doc, u"ITQAN - ترقيم الغرف")
    t.Start()
    try:
        # a room that already uses this number in the same phase gets a temporary one, so Revit does not complain
        ph = room.get_Parameter(it.bip("ROOM_PHASE")).AsElementId()
        for other in FilteredElementCollector(doc).OfCategory(BuiltInCategory.OST_Rooms).WhereElementIsNotElementType():
            if other.Id != room.Id and other.Number == num:
                p2 = other.get_Parameter(it.bip("ROOM_PHASE"))
                if p2 is None or p2.AsElementId() == ph:
                    other.Number = num + u"_old"
        room.Number = num
        t.Commit()
        n += 1
        num = it.next_number(num)
    except Exception as e:
        t.RollBack()
        forms.alert(u"تعذّر ترقيم الغرفة: %s" % e, title=T)
        break
if n:
    forms.alert(u"رُقّمت %d غرفة. الرقم التالي: %s" % (n, num), title=T)
