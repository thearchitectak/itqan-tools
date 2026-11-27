# App strings on top of the shared panel strings
from itq_pm.i18n import T as BASE, Tr as _Tr, bidi

APP = {
    "app_title": ("إتقان — مدير المشاريع والمكتبات", "ITQAN — Project & Library Manager"),
    "m_library": ("المكتبة", "Library"), "m_tools": ("أدوات", "Tools"), "m_account": ("الحساب", "Account"),
    "add_project": ("إضافة مجلد مشروع…", "Add project folder…"), "remove_project": ("إزالة المشروع من القائمة", "Remove project"),
    "projects": ("مشاريعي", "My projects"), "tags": ("الوسوم", "Tags"), "reindex": ("إعادة فهرسة المكتبات", "Re-index libraries"), "quit": ("خروج", "Quit"),
    "gen_thumbs": ("توليد الصور المصغرة لكل المكتبة", "Generate thumbnails for the whole library"), "dupes": ("البحث عن الملفات المكررة", "Find duplicate files"),
    "rename": ("إعادة تسمية جماعية…", "Batch rename…"), "to_max": ("إدراج في 3ds Max", "Insert into 3ds Max"), "open": ("فتح", "Open"),
    "max_on": ("3ds Max متصل", "3ds Max connected"), "max_off_short": ("3ds Max غير متصل", "3ds Max not connected"),
    "max_off": ("افتح 3ds Max أولًا (مع تثبيت مدير المشاريع داخله) ليصل إليه الإدراج مباشرة. ويمكنك سحب العنصر وإفلاته في ماكس أو أي برنامج آخر.",
                "Open 3ds Max (with the Project Manager installed in it) to insert directly. You can also drag the item into Max or any other program."),
    "sent": ("أُرسل إلى 3ds Max: ", "Sent to 3ds Max: "), "no_sel": ("اختر عنصرًا لعرض تفاصيله", "Select an item to see its details"),
    "tags_ph": ("وسوم مفصولة بفواصل: مودرن، صالة، مشروع الفيلا", "Comma separated tags: modern, living room, villa project"), "save_tags": ("حفظ", "Save"), "tags_saved": ("حُفظت الوسوم.", "Tags saved."),
    "indexing": ("جارٍ فهرسة «%s»… %d عنصر", "Indexing “%s”… %d items"), "indexed": ("الفهرس جاهز: %d عنصر في كل المكتبات.", "Index ready: %d items in all libraries."),
    "thumbs_run": ("جارٍ توليد الصور المصغرة لـ %d عنصر في الخلفية…", "Generating thumbnails for %d items in the background…"), "thumbs_done": ("اكتمل توليد %d صورة مصغرة.", "%d thumbnails generated."),
    "dupes_run": ("جارٍ البحث عن المكررات…", "Looking for duplicates…"), "no_dupes": ("لا توجد ملفات مكررة في مكتباتك.", "No duplicate files in your libraries."),
    "dupes_info": ("%d مجموعة من الملفات المتطابقة — مساحة يمكن توفيرها: %s", "%d groups of identical files — space you can free: %s"),
    "dupes_hint": ("نقرتان على أي ملف تفتح مكانه في المستكشف. لا يُحذف أي شيء تلقائيًا.", "Double-click a file to show it in Explorer. Nothing is deleted automatically."),
    "pattern": ("نمط الاسم", "Name pattern"), "start_no": ("يبدأ الترقيم من", "Numbering starts at"), "find": ("بحث عن", "Find"), "replace": ("استبدال بـ", "Replace with"),
    "pattern_help": ("{name} الاسم الحالي — {n} رقم بثلاث خانات (001) — {nn} رقم بلا أصفار", "{name} current name — {n} 3-digit number (001) — {nn} plain number"),
    "renamed": ("أعيدت تسمية %d عنصر.", "%d item(s) renamed."), "p_scenes": ("مشاهد ماكس في المشروع (الأحدث أولًا)", "Max scenes in the project (newest first)"),
    "p_check": ("فحص ملفات المشهد", "Check scene files"), "p_open_max": ("فتح في 3ds Max", "Open in 3ds Max"), "p_archive": ("أرشفة المشروع في ZIP…", "Archive project to ZIP…"),
    "p_count": ("%d مشهد", "%d scene(s)"), "p_noassets": ("لم أجد مسارات ملفات داخل هذا المشهد.", "No file paths found in this scene."), "archiving": ("جارٍ الأرشفة…", "Archiving…"),
    "archived": ("أُرشف المشهد مع %d ملف في: %s", "Archived the scene with %d file(s) into: %s"), "archive_missing": ("ملفات مفقودة لم تُضمَّن (%d):", "Missing files not included (%d):"),
    "restart": ("أعد تشغيل البرنامج لتطبيق اللغة.", "Restart the app to apply the language."),
}
T = dict(BASE)
T.update(APP)


class Tr(_Tr):
    def __call__(self, key):
        v = T.get(key)
        if not v:
            return key
        return bidi(v[0]) if self.lang == "ar" else v[1]
