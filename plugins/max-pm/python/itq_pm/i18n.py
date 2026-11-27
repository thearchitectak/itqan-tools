# Interface strings (Arabic first, English second)
T = {
    "title": ("مدير المشاريع — إتقان", "Project Manager — ITQAN"),
    "library": ("المكتبة", "Library"), "scene": ("المشهد والمشروع", "Scene & Project"),
    "search": ("ابحث بالعربية أو الإنجليزية…", "Search…"), "all": ("الكل", "All"),
    "t_model": ("موديلات", "Models"), "t_material": ("خامات", "Materials"), "t_map": ("صور وخرائط", "Images & maps"), "t_hdri": ("HDRI", "HDRI"),
    "t_ies": ("IES", "IES"), "t_scene": ("مشاهد ماكس", "Max scenes"), "t_matlib": ("مكتبات خامات", "Material libraries"),
    "subfolders": ("مع المجلدات الفرعية", "Include subfolders"), "libraries": ("مكتباتي", "My libraries"), "favorites": ("المفضلة", "Favorites"),
    "recent": ("الأحدث استخدامًا", "Recently used"), "add_lib": ("إضافة مكتبة…", "Add library…"), "remove_lib": ("إزالة من المكتبات", "Remove library"),
    "empty": ("لا توجد عناصر هنا. أضف مجلد مكتبتك من زر «إضافة مكتبة».", "Nothing here. Add your library folder with “Add library”."),
    "items": ("عنصر", "items"),
    "a_insert": ("إدراج في المشهد", "Insert into scene"), "a_merge": ("دمج في المشهد (Merge)", "Merge into scene"), "a_open": ("فتح المشهد", "Open scene"),
    "a_apply": ("تطبيق على المحدد", "Apply to selection"), "a_env": ("تعيينها خلفية وإضاءة المشهد (Environment)", "Set as environment"),
    "a_ies": ("تطبيقه على الإضاءات المحددة أو إنشاء إضاءة", "Apply to selected lights / create light"), "a_matlib": ("فتح مكتبة الخامات", "Open material library"),
    "a_fav": ("إضافة إلى المفضلة / إزالتها", "Add to / remove from favorites"), "a_explorer": ("فتح المجلد في المستكشف", "Show in Explorer"), "a_copy": ("نسخ المسار", "Copy path"),
    "done_insert": ("تم الإدراج: ", "Inserted: "), "done_apply": ("طُبّقت الخامة على %d كائن", "Material applied to %d object(s)"),
    "select_first": ("حدد كائنًا أو أكثر أولًا.", "Select one or more objects first."),
    "act_title": ("تفعيل مدير المشاريع", "Activate Project Manager"),
    "act_text": ("أدخل كود الاشتراك الذي وصلك من إتقان. الأداة مدفوعة، ويمكنك طلب الاشتراك عبر واتساب.", "Enter your ITQAN subscription code. This is a paid tool; you can subscribe via WhatsApp."),
    "activate": ("تفعيل", "Activate"), "subscribe": ("طلب الاشتراك", "Subscribe"), "logout": ("تسجيل الخروج من الكود", "Sign out of code"),
    "lic_no_code": ("لم يُفعَّل كود بعد.", "No code activated yet."), "lic_not_included": ("اشتراكك لا يشمل مدير المشاريع.", "Your subscription does not include the Project Manager."),
    "lic_expired_offline": ("تعذّر التحقق من الاشتراك. اتصل بالإنترنت ثم أعد المحاولة.", "Could not verify the subscription. Connect to the internet and try again."),
    "lic_offline": ("لا يوجد اتصال بالإنترنت.", "No internet connection."),
    "missing": ("الملفات المفقودة", "Missing files"), "scan": ("فحص المشهد", "Scan scene"), "relink": ("البحث عنها في مجلد…", "Find them in a folder…"),
    "collect": ("تجميع المشروع في مجلد…", "Collect project into a folder…"), "project": ("مجلد المشروع", "Project folder"), "set_project": ("تعيين مجلد المشروع…", "Set project folder…"),
    "make_project": ("إنشاء مجلدات المشروع القياسية", "Create standard project folders"),
    "scan_result": ("ملفات المشهد: %d — المفقود منها: %d", "Scene files: %d — missing: %d"), "relinked": ("أعيد ربط %d ملف من %d", "Relinked %d of %d file(s)"),
    "collected": ("جُمع %d ملف في: %s\nوحُفظ المشهد باسم: %s", "Collected %d file(s) into: %s\nScene saved as: %s"),
    "col_file": ("الملف", "File"), "col_used": ("مستخدم في", "Used by"), "col_state": ("الحالة", "State"), "ok": ("موجود", "OK"), "lost": ("مفقود", "Missing"),
    "lang": ("English", "عربي"), "size": ("الحجم", "Size"), "licensed_to": ("مرخص لـ: ", "Licensed to: "), "refresh": ("تحديث", "Refresh"),
    "unsaved": ("احفظ المشهد أولًا ثم أعد المحاولة.", "Save the scene first, then try again."),
}


import re
_LATIN = re.compile(r"(?<![%\w])([A-Za-z0-9][A-Za-z0-9 ._()+/-]*[A-Za-z0-9)]|[A-Za-z])")


def bidi(text):
    """Wraps English runs inside Arabic text in Unicode isolates so they display in the right order."""
    return _LATIN.sub(lambda m: "\u2066" + m.group(1) + "\u2069", text)


class Tr:
    def __init__(self, lang="ar"):
        self.lang = lang

    def __call__(self, key):
        v = T.get(key)
        if not v:
            return key
        return bidi(v[0]) if self.lang == "ar" else v[1]

    @property
    def rtl(self):
        return self.lang == "ar"
