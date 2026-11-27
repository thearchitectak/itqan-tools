# -*- coding: utf-8 -*-
# ITQAN Tools for Revit | subscription status, change code, sign out
# Supported: Revit 2019 - 2026 (pyRevit 4.8+)
import time
from pyrevit import forms, script
import itqan_rvt as it
T = u"أدوات إتقان"
ok, msg = it.status()
lic = it.licence_info()
if ok:
    exp = lic.get("expires") or u"بلا تاريخ انتهاء"
    info = u"الاشتراك مفعّل.\nمرخص لـ: %s\nالكود: %s\nينتهي: %s\nالإصدار: %s" % (lic.get("name") or it.LIC_NAME or u"—", lic.get("code") or u"—", exp, it.VERSION)
else:
    info = u"لم يُفعَّل اشتراك على هذا الجهاز." if msg == u"no_code" else msg
opts = [u"تفعيل كود جديد", u"فتح موقع أدوات إتقان"] + ([u"تسجيل الخروج من الكود"] if lic.get("token") else [])
pick = forms.CommandSwitchWindow.show(opts, message=info)
if pick == u"تفعيل كود جديد":
    code = forms.ask_for_string(default=u"", prompt=u"كود الاشتراك (ITQ-XXXX-XXXX-XXXX):", title=T)
    if code:
        ok, err = it.activate(code)
        forms.alert(u"تم التفعيل." if ok else err, title=T)
elif pick == u"فتح موقع أدوات إتقان":
    script.open_url(it.SITE.rstrip("/") + "/#/tool/revit-tools")
elif pick == u"تسجيل الخروج من الكود":
    it.sign_out()
    forms.alert(u"سُجّل الخروج. ستطلب الأدوات الكود عند تشغيلها.", title=T)
