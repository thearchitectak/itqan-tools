// أدوات إتقان لـ Revit: إضافة pyRevit تُنزَّل بعد التحقق من كود الاشتراك.
import { h, ico, toast, download } from '../ui.js';
import { licenseToken } from '../license.js';

const TOOLS = [
  ['list-ordered', 'ترقيم الغرف', 'رقّم الغرف بالنقر عليها بالترتيب الذي تريده، بادئًا من أي رقم (101 أو G-01)، دون رسائل تكرار الأرقام.'],
  ['layers', 'أرضيات من الغرف', 'أرضية (Floor) بالنوع الذي تختاره داخل حدود كل غرفة، مع فتحات الأعمدة والفراغات وارتفاع عن المنسوب.'],
  ['panel-top', 'أسقف معلقة من الغرف', 'سقف معلق (Ceiling) بالنوع والارتفاع اللذين تحددهما داخل حدود كل غرفة دفعة واحدة (Revit 2022 فأحدث).'],
  ['sheet', 'جدول الغرف إلى Excel', 'الرقم والاسم والمنسوب والمساحة بالمتر المربع والمحيط والارتفاع والتشطيبات، مع إجمالي كل منسوب والإجمالي العام.'],
  ['door-open', 'ترقيم الأبواب', 'حسب الغرفة التي يفتح إليها الباب (101-A، 101-B…) أو بتسلسل ببادئة تختارها (D01، D02…).'],
  ['files', 'إنشاء لوحات دفعة واحدة', 'انسخ عمودين من Excel (رقم اللوحة واسمها) أو حدد سلسلة أرقام، واختر إطار اللوحة، فتُنشأ كل اللوحات مرة واحدة.'],
  ['text-cursor-input', 'إعادة تسمية المساقط', 'بحث واستبدال، أو بادئة، أو لاحقة لعدد كبير من المساقط والقطاعات والواجهات، مع تجنّب الأسماء المكررة.'],
  ['file-output', 'تصدير اللوحات', 'كل لوحة في ملف PDF أو DWG أو كليهما باسم «الرقم - الاسم» في المجلد الذي تختاره (PDF من Revit 2022 فأحدث).'],
  ['eraser', 'المساقط غير المستخدمة', 'قائمة بالمساقط والجداول غير الموضوعة على أي لوحة، تحذف منها ما تختاره لتخفيف حجم الملف.'],
  ['box', 'صندوق قطع للمحدد', 'حدد عناصر في أي مسقط، فتظهر وحدها في مسقط ثلاثي الأبعاد بصندوق قطع (Section Box) حولها.'],
];

async function postBlob(body) {
  const r = await fetch('/api/plugins', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  if (!r.ok) { const d = await r.json().catch(() => ({})); throw new Error(d.error || 'تعذّر الاتصال بالخادم.'); }
  return r.blob();
}

export function renderRevitTools(body) {
  const ver = h('span', { class: 'muted' }, '');
  fetch('/api/plugins', { cache: 'no-store' }).then(r => r.json()).then(d => { if (d.revit) ver.textContent = 'الإصدار ' + d.revit; }).catch(() => { });
  const btn = h('button', { class: 'btn', type: 'button' }, ico('download', 18), 'تنزيل أدوات Revit (.zip)');
  btn.onclick = async () => {
    btn.disabled = true;
    try { download(await postBlob({ token: licenseToken(), pack: 'revit' }), 'ITQAN_Revit_Tools.zip'); toast('تم التنزيل. فك الضغط ثم شغّل install.bat.', false, 6000); }
    catch (e) { toast(e.message, true); }
    btn.disabled = false;
  };
  body.append(
    h('div', { class: 'panel pg-hero' },
      h('div', {}, h('h2', { style: { margin: '0 0 6px' } }, 'أدوات إتقان لـ Revit'),
        h('p', { class: 'muted', style: { margin: 0 } }, 'إضافة تعمل عبر pyRevit المجاني، وتضيف تبويب ITQAN إلى شريط Revit، بواجهة عربية. '), ver),
      btn),
    h('div', { class: 'pg-grid' }, ...TOOLS.map(([ic, t, d]) => h('div', { class: 'panel pg-card' }, h('div', { class: 'pg-card-h' }, ico(ic, 22), h('b', {}, t)), h('p', { style: { margin: '6px 0 0' } }, d)))),
    h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'التثبيت والتفعيل'), h('ol', { class: 'pg-list' },
      h('li', {}, 'ثبّت pyRevit المجاني إن لم يكن مثبتًا: ', h('a', { href: 'https://github.com/pyrevitlabs/pyRevit/releases', target: '_blank', rel: 'noopener' }, 'صفحة إصدارات pyRevit'), '.'),
      h('li', {}, 'نزّل الملف، وفك ضغطه، ثم شغّل install.bat (ينسخ المجلد ITQAN.extension إلى مجلد إضافات pyRevit).'),
      h('li', {}, 'افتح Revit، ثم من تبويب pyRevit اضغط Reload أو أعد تشغيل Revit، فيظهر تبويب ITQAN.'),
      h('li', {}, 'عند أول استخدام لأي أداة أدخل كود اشتراكك. ومن زر «الاشتراك» في التبويب تعرف حالة الاشتراك أو تغيّر الكود.')),
      h('p', { class: 'compat-line', style: { marginTop: '8px' } }, h('b', {}, 'يعمل على: '), h('bdi', { dir: 'ltr' }, 'Revit 2019 – 2026'), ' مع pyRevit 4.8 أو أحدث — إنشاء الأسقف المعلقة وتصدير PDF يتطلبان Revit 2022 فأحدث.'),
      h('p', { class: 'muted', style: { margin: '6px 0 0', fontSize: '13px' } }, 'كل عملية تُنفَّذ في خطوة واحدة يمكن التراجع عنها بـ Ctrl+Z. يتحقق من الاشتراك عبر الإنترنت مرة كل 12 ساعة، ويستمر في العمل دون إنترنت لعدة أيام.')));
}
