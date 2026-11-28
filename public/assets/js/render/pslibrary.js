// مكتبة المصمم لـ Photoshop: خطوط مجانية (عربية ولاتينية)، أيقونات وأشكال متجهة، أنماط من خامات CC0 بصيغة .pat،
// لوحات ألوان بصيغتي .aco و .ase، صور وخلفيات بتراخيص مفتوحة، ودليل لأفضل المواقع المجانية للموكب والفُرَش والأكشن.
// كل التحويلات تجري داخل المتصفح؛ لا تُرفع ملفات المستخدم إلى أي خادم.
import { h, ico, toast, download, select, libs } from '../ui.js';
import { BW, patFile, toCanvas, makeSeamless } from './photoshop.js';
import { smartFetch, browseMaterials, fetchMaps, toQuery } from './lib.js';

const fmtN = (n) => (n || 0).toLocaleString('ar-SA-u-nu-latn');
const loadImgUrl = (src) => new Promise((res, rej) => { const im = new Image(); im.crossOrigin = 'anonymous'; im.onload = () => res(im); im.onerror = () => rej(new Error('تعذّر فتح الصورة.')); im.src = src; });
const blobImg = async (b) => { const u = URL.createObjectURL(b); try { return await loadImgUrl(u); } finally { setTimeout(() => URL.revokeObjectURL(u), 4000); } };
const safeName = (s) => String(s || 'item').replace(/[\\/:*?"<>|]+/g, ' ').replace(/\s+/g, '_').slice(0, 60);
async function zipDownload(files, name) {
  const JSZip = await libs.jszip(), z = new JSZip();
  for (const [p, d] of files) z.file(p, d);
  download(await z.generateAsync({ type: 'blob' }), name);
}

// قاموس بحث عربي صغير للأيقونات والصور (يكمّل قاموس الخامات)
const AR = { 'بيت': 'home', 'منزل': 'home', 'هاتف': 'phone', 'تليفون': 'phone', 'جوال': 'phone', 'بريد': 'mail', 'إيميل': 'mail', 'رسالة': 'message', 'سهم': 'arrow', 'نجمة': 'star', 'قلب': 'heart', 'سيارة': 'car', 'شخص': 'user', 'مستخدم': 'user',
  'أشخاص': 'users', 'إعدادات': 'settings', 'بحث': 'search', 'موقع': 'location', 'خريطة': 'map', 'سلة': 'cart', 'تسوق': 'shopping', 'متجر': 'store', 'كاميرا': 'camera', 'صورة': 'image', 'فيديو': 'video', 'موسيقى': 'music', 'تقويم': 'calendar', 'ساعة': 'clock',
  'وقت': 'time', 'قفل': 'lock', 'مفتاح': 'key', 'سحابة': 'cloud', 'شمس': 'sun', 'قمر': 'moon', 'مطر': 'rain', 'شجرة': 'tree', 'ورقة': 'leaf', 'زهرة': 'flower', 'ماء': 'water', 'نار': 'fire', 'كتاب': 'book', 'قلم': 'pen', 'تعليم': 'education', 'مدرسة': 'school',
  'جامعة': 'university', 'طعام': 'food', 'قهوة': 'coffee', 'مطعم': 'restaurant', 'طائرة': 'plane', 'سفر': 'travel', 'فندق': 'hotel', 'مستشفى': 'hospital', 'طبيب': 'doctor', 'صحة': 'health', 'رياضة': 'sport', 'كرة': 'ball', 'مال': 'money', 'دولار': 'dollar',
  'بنك': 'bank', 'رسم': 'chart', 'إحصاء': 'chart', 'ملف': 'file', 'مجلد': 'folder', 'تحميل': 'download', 'رفع': 'upload', 'مشاركة': 'share', 'حذف': 'delete', 'تعديل': 'edit', 'إضافة': 'add', 'صح': 'check', 'خطأ': 'close', 'تنبيه': 'alert', 'جرس': 'bell',
  'هدية': 'gift', 'مسجد': 'mosque', 'هلال': 'crescent', 'رمضان': 'ramadan', 'فانوس': 'lantern', 'عيد': 'celebration', 'واتساب': 'whatsapp', 'فيسبوك': 'facebook', 'انستجرام': 'instagram', 'يوتيوب': 'youtube', 'تويتر': 'twitter', 'لينكدإن': 'linkedin', 'تيك': 'tiktok',
  'مبنى': 'building', 'عمارة': 'building', 'هندسة': 'engineering', 'أدوات': 'tools', 'مطرقة': 'hammer', 'خلفية': 'background', 'ورق': 'paper', 'قماش': 'fabric', 'خشب': 'wood', 'رخام': 'marble', 'حجر': 'stone', 'سماء': 'sky', 'غيوم': 'clouds', 'بحر': 'sea',
  'صحراء': 'desert', 'جبل': 'mountain', 'مدينة': 'city', 'ليل': 'night', 'غروب': 'sunset', 'دخان': 'smoke', 'ضوء': 'light', 'توهج': 'glow', 'بوكيه': 'bokeh', 'غبار': 'dust', 'خدوش': 'scratches', 'جرانج': 'grunge', 'ألوان مائية': 'watercolor', 'مائي': 'watercolor',
  'زخرفة': 'ornament', 'إسلامي': 'islamic pattern', 'إطار': 'frame', 'شريط': 'ribbon', 'شعار': 'logo', 'دائرة': 'circle', 'مربع': 'square', 'مثلث': 'triangle', 'خط': 'line', 'نقاط': 'dots', 'أوراق': 'leaves', 'نخلة': 'palm', 'جمل': 'camel', 'قط': 'cat', 'كلب': 'dog', 'حصان': 'horse', 'طائر': 'bird' };
function arQuery(text) {
  const words = String(text || '').toLowerCase().replace(/[،,]/g, ' ').split(/\s+/).filter(Boolean), out = [];
  for (let i = 0; i < words.length; i++) {
    const two = words[i] + ' ' + (words[i + 1] || '');
    if (AR[two]) { out.push(AR[two]); i++; continue; }
    const w = words[i].replace(/^ال/, '');
    if (AR[words[i]]) out.push(AR[words[i]]); else if (AR[w]) out.push(AR[w]); else if (/[a-z0-9]/.test(w)) out.push(w);
    else { const t = toQuery(words[i]); if (t.length) out.push(...t); }
  }
  return [...new Set(out)].join(' ');
}

// شبكة نتائج مع تحميل تلقائي عند النزول
function pager(loadMore) {
  const more = h('button', { type: 'button', class: 'btn light hidden' }, 'عرض المزيد');
  more.onclick = loadMore;
  if ('IntersectionObserver' in window) new IntersectionObserver((en) => { if (en.some(e => e.isIntersecting) && !more.classList.contains('hidden') && !more.disabled) loadMore(); }, { rootMargin: '300px' }).observe(more);
  return more;
}

/* ================================================================ الخطوط */
const FS_API = 'https://api.fontsource.org/v1/fonts';
const FS_CAT = { 'sans-serif': 'بلا زوائد (Sans)', serif: 'بزوائد (Serif)', display: 'عناوين وزخرفية', handwriting: 'يدوية', monospace: 'ثابتة العرض', other: 'أخرى' };
const LIC_DIR = { 'OFL-1.1': 'ofl', 'Apache-2.0': 'apache', 'UFL-1.0': 'ufl' };
let fontList = null;
async function fonts() {
  if (!fontList) fontList = smartFetch(FS_API).then(r => r.json()).then(a => a.filter(f => f.category !== 'icons')).catch(e => { fontList = null; throw e; });
  return fontList;
}
const loadedFaces = new Set();
function previewFace(f, subset) {
  const w = f.weights.includes(400) ? 400 : f.weights[0], fam = 'itqfs-' + f.id;
  if (!loadedFaces.has(fam)) {
    loadedFaces.add(fam);
    const ff = new FontFace(fam, `url(https://cdn.jsdelivr.net/fontsource/fonts/${f.id}@latest/${subset}-${w}-normal.woff2)`, { weight: String(w) });
    ff.load().then(x => document.fonts.add(x)).catch(() => { });
  }
  return `'${fam}', sans-serif`;
}
// الملف الكامل (كل الحروف) من مستودع Google Fonts الرسمي، وإلا الحزمة من Fontsource
async function fontFiles(f) {
  const files = [];
  const dir = LIC_DIR[f.license];
  if (f.type === 'google' && dir) {
    try {
      const base = `https://api.github.com/repos/google/fonts/contents/${dir}/${f.family.toLowerCase().replace(/[^a-z0-9]/g, '')}`;
      let list = await (await fetch(base)).json();
      if (!Array.isArray(list)) throw new Error('nolist');
      let ttf = list.filter(x => x.type === 'file' && /\.(ttf|otf)$/i.test(x.name));
      if (!ttf.length && list.some(x => x.name === 'static')) { list = await (await fetch(base + '/static')).json(); ttf = list.filter(x => /\.(ttf|otf)$/i.test(x.name)); }
      if (!ttf.length) throw new Error('nottf');
      for (const x of ttf.concat(list.filter(x => /^(OFL|LICENSE)\.txt$/i.test(x.name)))) files.push([x.name, await (await fetch(x.download_url)).blob()]);
      return files;
    } catch { }
  }
  const r = await smartFetch(`https://api.fontsource.org/v1/download/${f.id}`);
  return [[`${f.id}.zip`, await r.blob()]];
}
function fontsTab() {
  const q = h('input', { class: 'input', type: 'search', placeholder: 'ابحث باسم الخط: Cairo، Tajawal، Amiri، Reem Kufi…' });
  const script = select([['arabic', 'تدعم العربية'], ['latin', 'لاتينية'], ['', 'كل الخطوط']], 'arabic');
  const cat = select([['', 'كل الأنواع'], ...Object.entries(FS_CAT)], '');
  const sample = h('input', { class: 'input', value: 'إتقان في كل تفصيلة — أبجد هوز 123' });
  const size = select([['28', 'صغير'], ['40', 'متوسط'], ['56', 'كبير']], '40');
  const grid = h('div', { class: 'psl-fonts' }), info = h('p', { class: 'muted' });
  let list = [], shown = 0;
  const card = (f) => {
    const sub = script.value === 'latin' || !f.subsets.includes('arabic') ? 'latin' : 'arabic';
    const prev = h('div', { class: 'psl-fprev', style: { fontFamily: previewFace(f, sub), fontSize: size.value + 'px' }, dir: 'auto' }, sample.value || f.family);
    const b = h('button', { type: 'button', class: 'btn sm' }, ico('download', 15), 'تنزيل الخط');
    b.onclick = async () => {
      b.disabled = true; const t = b.lastChild.textContent; b.lastChild.textContent = 'جارٍ التنزيل…';
      try { const files = await fontFiles(f); files.length === 1 && /\.zip$/.test(files[0][0]) ? download(files[0][1], files[0][0]) : await zipDownload(files, `${safeName(f.family)}_font.zip`); toast('تم التنزيل. فك الضغط ثم انقر ملف الخط نقرًا مزدوجًا واختر «تثبيت»، ثم أعد تشغيل Photoshop.', false, 7000); }
      catch (e) { toast('تعذّر تنزيل الخط: ' + e.message, true); }
      b.disabled = false; b.lastChild.textContent = t;
    };
    return h('div', { class: 'psl-fcard' }, h('div', { class: 'psl-fhead' }, h('b', { dir: 'ltr' }, f.family), h('small', { class: 'muted' }, [FS_CAT[f.category] || f.category, f.weights.length + ' أوزان', f.variable ? 'متغير' : '', f.subsets.includes('arabic') ? 'عربي' : ''].filter(Boolean).join(' · '))),
      prev, h('div', { class: 'psl-frow' }, b, h('a', { class: 'btn ghost sm', href: `https://fonts.google.com/specimen/${encodeURIComponent(f.family)}`, target: '_blank', rel: 'noopener' }, ico('external-link', 14), 'صفحة الخط'), h('small', { class: 'muted', dir: 'ltr' }, f.license)));
  };
  const page = () => { const part = list.slice(shown, shown + 24); shown += part.length; part.forEach(f => grid.append(card(f))); more.classList.toggle('hidden', shown >= list.length); info.textContent = `${fmtN(list.length)} خط مجاني مسموح تجاريًا (رخصة OFL أو Apache) — يُعرض ${fmtN(shown)}.`; };
  const more = pager(page);
  const run = async () => {
    grid.innerHTML = ''; shown = 0; info.textContent = 'جارٍ تحميل قائمة الخطوط…';
    try {
      const all = await fonts(), w = q.value.trim().toLowerCase();
      list = all.filter(f => (!script.value || f.subsets.includes(script.value)) && (!cat.value || f.category === cat.value) && (!w || f.family.toLowerCase().includes(w)));
      list.sort((a, b) => (b.type === 'google') - (a.type === 'google') || a.family.localeCompare(b.family));
      page();
      if (!list.length) grid.append(h('p', { class: 'muted center' }, 'لا توجد خطوط بهذه المواصفات.'));
    } catch (e) { info.textContent = 'تعذّر الوصول إلى مكتبة الخطوط: ' + e.message; }
  };
  let tm; q.oninput = () => { clearTimeout(tm); tm = setTimeout(run, 350); };
  script.onchange = () => { if (script.value === 'latin' && /[؀-ۿ]/.test(sample.value)) sample.value = 'The quick brown fox jumps 123'; run(); };
  cat.onchange = run;
  sample.oninput = () => grid.querySelectorAll('.psl-fprev').forEach(p => p.textContent = sample.value || '—');
  size.onchange = () => grid.querySelectorAll('.psl-fprev').forEach(p => p.style.fontSize = size.value + 'px');
  return { el: h('div', {}, h('div', { class: 'psl-bar' }, q, script, cat, size), h('label', { class: 'field' }, h('span', {}, 'نص المعاينة'), sample), info, grid, h('div', { class: 'actions center' }, more),
    h('p', { class: 'muted credit' }, 'الخطوط من Google Fonts عبر Fontsource، وكلها مجانية للاستخدام التجاري. يُنزَّل الملف الكامل (TTF) من المستودع الرسمي لـ Google Fonts.')), run };
}

/* ================================================================ الأيقونات والأشكال */
const ICON_SETS = [['', 'كل المجموعات'], ['mdi', 'Material Design'], ['material-symbols', 'Material Symbols'], ['tabler', 'Tabler'], ['lucide', 'Lucide'], ['ph', 'Phosphor'], ['fluent', 'Fluent'], ['solar', 'Solar'],
  ['carbon', 'Carbon'], ['ri', 'Remix'], ['bi', 'Bootstrap'], ['heroicons', 'Heroicons'], ['iconoir', 'Iconoir'], ['mingcute', 'MingCute'], ['fa6-solid', 'Font Awesome'], ['simple-icons', 'شعارات العلامات']];
const ICON_FREE = ICON_SETS.slice(1).map(x => x[0]).join(',');
function iconsTab() {
  const q = h('input', { class: 'input', type: 'search', placeholder: 'ابحث بالعربية أو الإنجليزية: هاتف، بيت، سهم، مسجد، phone, arrow…' });
  const set = select(ICON_SETS, ''), style = select([['', 'كل الأنماط'], ['fill', 'مصمتة'], ['line', 'خطية']], '');
  const color = h('input', { type: 'color', value: '#0f766e', class: 'psl-color' });
  const px = select([['512', 'PNG 512'], ['1024', 'PNG 1024'], ['2048', 'PNG 2048']], '1024');
  const grid = h('div', { class: 'psl-icons' }), info = h('p', { class: 'muted' });
  const picked = new Set();
  const dl = h('button', { type: 'button', class: 'btn', disabled: true }, ico('download', 16), 'تنزيل المحدد (SVG و PNG)');
  // رسم الأيقونات من بيانات Iconify (JSON) محليًا: أسرع، ولا يتأثر بحجب روابط SVG في بعض الشبكات
  const bodies = new Map();
  async function loadBodies(ids) {
    const by = {};
    for (const id of ids) { if (bodies.has(id)) continue; const [p, n] = id.split(':'); (by[p] = by[p] || []).push(n); }
    await Promise.all(Object.entries(by).map(async ([p, names]) => {
      for (let i = 0; i < names.length; i += 80) {
        const part = names.slice(i, i + 80);
        try {
          const d = await (await fetch(`https://api.iconify.design/${p}.json?icons=${part.join(',')}`)).json();
          for (const n of part) {
            let k = n, extra = {}; const al = d.aliases?.[n]; if (!d.icons?.[k] && al) { k = al.parent; extra = al; }
            const ic = d.icons?.[k]; if (!ic) continue;
            bodies.set(`${p}:${n}`, { body: ic.body, l: ic.left || 0, t: ic.top || 0, w: ic.width || d.width || 24, h: ic.height || d.height || 24, hf: extra.hFlip || ic.hFlip, vf: extra.vFlip || ic.vFlip });
          }
        } catch { }
      }
    }));
  }
  const svgOf = (id, size) => {
    const b = bodies.get(id); if (!b) return '';
    const tf = b.hf || b.vf ? `<g transform="translate(${b.hf ? b.w : 0} ${b.vf ? b.h : 0}) scale(${b.hf ? -1 : 1} ${b.vf ? -1 : 1})">${b.body}</g>` : b.body;
    const k = size ? size / Math.max(b.w, b.h) : 1;
    return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${b.l} ${b.t} ${b.w} ${b.h}" width="${+(b.w * k).toFixed(2)}" height="${+(b.h * k).toFixed(2)}" fill="currentColor" style="color:${color.value}">${tf}</svg>`;
  };
  const svgUrl = (id) => 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svgOf(id, 48));
  const refreshBtn = () => { dl.disabled = !picked.size; dl.lastChild.textContent = picked.size ? `تنزيل المحدد: ${fmtN(picked.size)} (SVG و PNG)` : 'تنزيل المحدد (SVG و PNG)'; };
  let all = [], shown = 0;
  const page = async () => {
    const part = all.slice(shown, shown + 96); shown += part.length;
    more.disabled = true; await loadBodies(part); more.disabled = false;
    for (const id of part) {
      if (!bodies.has(id)) continue;
      const b = h('button', { type: 'button', class: 'psl-icon' + (picked.has(id) ? ' on' : ''), title: id }, h('img', { src: svgUrl(id), alt: '', loading: 'lazy' }));
      b.onclick = () => { picked.has(id) ? picked.delete(id) : picked.add(id); b.classList.toggle('on'); refreshBtn(); };
      grid.append(b);
    }
    more.classList.toggle('hidden', shown >= all.length);
    info.textContent = `${fmtN(all.length)} أيقونة — اضغط الأيقونات لتحديدها ثم نزّلها بلونك وحجمك.`;
  };
  const more = pager(page);
  const run = async () => {
    const w = arQuery(q.value) || 'home';
    grid.innerHTML = ''; shown = 0; info.textContent = 'جارٍ البحث…';
    try {
      const p = new URLSearchParams({ query: w + (style.value ? ' style=' + style.value : ''), limit: '480', prefixes: set.value || ICON_FREE });
      const d = await (await fetch('https://api.iconify.design/search?' + p)).json();
      all = d.icons || []; await page();
      if (!all.length) grid.append(h('p', { class: 'muted center' }, 'لا توجد نتائج. جرّب كلمة إنجليزية أخرى.'));
    } catch (e) { info.textContent = 'تعذّر الاتصال بمكتبة الأيقونات: ' + e.message; }
  };
  async function svgToPng(svg, size) {
    const img = await loadImgUrl('data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg.replace(/ width="[^"]+" height="[^"]+"/, ` width="${size}" height="${size}"`)));
    const c = document.createElement('canvas'); c.width = c.height = size; c.getContext('2d').drawImage(img, 0, 0, size, size);
    return new Promise(res => c.toBlob(res, 'image/png'));
  }
  dl.onclick = async () => {
    dl.disabled = true;
    try {
      const files = [];
      for (const id of picked) {
        const svg = svgOf(id), nm = id.replace(':', '_');
        if (!svg) continue;
        files.push([`SVG/${nm}.svg`, svg], [`PNG/${nm}.png`, await svgToPng(svg, +px.value)]);
      }
      files.push(['LICENSES.txt', 'Icons provided via Iconify (iconify.design). Each icon keeps the license of its set (MIT, Apache 2.0, ISC or CC BY 4.0).\r\nSets used: ' + [...new Set([...picked].map(x => x.split(':')[0]))].join(', ') + '\r\n']);
      await zipDownload(files, 'ITQAN_Icons.zip');
      toast('تم التنزيل. في Photoshop: File ← Place Embedded واختر ملف SVG ليبقى متجهًا بأي حجم.', false, 7000);
    } catch (e) { toast('تعذّر التنزيل: ' + e.message, true); }
    refreshBtn();
  };
  color.onchange = () => grid.querySelectorAll('.psl-icon img').forEach(im => im.src = svgUrl(im.parentNode.title));
  let tm; q.oninput = () => { clearTimeout(tm); tm = setTimeout(run, 450); };
  set.onchange = run; style.onchange = run;
  const clear = h('button', { type: 'button', class: 'btn ghost sm' }, 'إلغاء التحديد');
  clear.onclick = () => { picked.clear(); grid.querySelectorAll('.psl-icon.on').forEach(b => b.classList.remove('on')); refreshBtn(); };
  return { el: h('div', {}, h('div', { class: 'psl-bar' }, q, set, style, h('label', { class: 'psl-cl' }, 'اللون ', color), px), info, grid, h('div', { class: 'actions center' }, more),
    h('div', { class: 'panel ps-actions psl-sticky' }, dl, clear), h('p', { class: 'muted credit' }, 'أكثر من 200 ألف أيقونة مفتوحة المصدر عبر Iconify، من مجموعات تسمح بالاستخدام التجاري. شعارات العلامات التجارية تخضع لإرشادات أصحابها.')), run };
}

/* ================================================================ الأنماط من الخامات */
function patternsTab() {
  const q = h('input', { class: 'input', type: 'search', placeholder: 'ابحث: خشب، رخام، قماش، طوب، جلد، ورق، خرسانة، wood, marble…' });
  const size = select([['512', 'نمط 512 بكسل'], ['1024', 'نمط 1024 بكسل'], ['2048', 'نمط 2048 بكسل']], '1024');
  const seam = h('input', { type: 'checkbox' });
  const grid = h('div', { class: 'rs-grid' }), info = h('p', { class: 'muted' });
  const picked = new Map();
  const dl = h('button', { type: 'button', class: 'btn', disabled: true }, ico('download', 16), 'إنشاء ملف الأنماط (.pat)');
  const refreshBtn = () => { dl.disabled = !picked.size; dl.lastChild.textContent = picked.size ? `إنشاء ملف الأنماط (.pat) من ${fmtN(picked.size)} خامة` : 'إنشاء ملف الأنماط (.pat)'; };
  let offset = 0, total = 0, words = [];
  const page = async () => {
    more.disabled = true;
    try {
      const r = await browseMaterials({ words, sort: words.length ? 'relevance' : 'popular', offset, limit: 48 });
      total = r.total; offset += r.items.length;
      for (const m of r.items) {
        const k = m.src + ':' + m.id;
        // معاينة مسطحة للخامة (لا كرة ثلاثية الأبعاد): Poly Haven تتيح صورة مسطحة، ومعاينة ambientCG تُقصّ من وسطها
        const img = m.src === 'ph' ? h('img', { src: `https://cdn.polyhaven.com/asset_img/primary/${m.id}.png?width=320`, alt: '', loading: 'lazy' }) : h('img', { src: m.thumb, alt: '', loading: 'lazy', class: 'psl-crop' });
        const b = h('button', { type: 'button', class: 'rs-card psl-tex' + (picked.has(k) ? ' on' : ''), title: m.name }, h('div', { class: 'psl-texim' }, img), h('span', {}, m.name), h('small', { class: 'rs-st' }, m.src === 'ph' ? 'Poly Haven · CC0' : 'ambientCG · CC0'));
        b.onclick = () => { picked.has(k) ? picked.delete(k) : picked.set(k, m); b.classList.toggle('on'); refreshBtn(); };
        grid.append(b);
      }
      info.textContent = `${fmtN(total)} خامة مجانية (CC0) — اختر ما تريد ثم أنشئ ملف .pat واحدًا يضمها كلها.`;
      more.classList.toggle('hidden', offset >= total);
    } catch (e) { info.textContent = e.message; }
    more.disabled = false;
  };
  const more = pager(page);
  const run = () => { grid.innerHTML = ''; offset = 0; words = toQuery(q.value); info.textContent = 'جارٍ تحميل الخامات…'; page(); };
  const quick = h('div', { class: 'rs-chips' }, ...[['خشب', 'wood'], ['باركيه', 'parquet'], ['رخام', 'marble'], ['حجر', 'stone'], ['طوب', 'brick'], ['خرسانة', 'concrete'], ['بلاط', 'tiles'], ['قماش', 'fabric'], ['جلد', 'leather'], ['ورق وكرتون', 'paper cardboard'],
    ['نجيل وعشب', 'grass'], ['رمل وتربة', 'ground'], ['أسفلت', 'asphalt'], ['معدن', 'metal'], ['مياه', 'water']].map(([a, e]) => h('button', { type: 'button', onclick: () => { q.value = e; run(); } }, a)));
  dl.onclick = async () => {
    dl.disabled = true; const items = []; let i = 0;
    for (const m of picked.values()) {
      dl.lastChild.textContent = `جارٍ تجهيز ${fmtN(++i)} من ${fmtN(picked.size)}…`;
      try {
        let blob;
        const res = +size.value > 1024 ? '2k' : '1k';
        if (m.src === 'ph') { try { blob = await (await smartFetch(`https://dl.polyhaven.org/file/ph-assets/Textures/jpg/${res}/${m.id}/${m.id}_diff_${res}.jpg`)).blob(); } catch { blob = (await fetchMaps(m, '2k', 'jpg')).maps.basecolor; } }
        else { try { blob = await (await smartFetch(`https://f003.backblazeb2.com/file/ambientCG-Web/media/surface-preview/${m.id}/${m.id}_SQ_Color.jpg`)).blob(); } catch { blob = (await fetchMaps(m, res, 'jpg')).maps.basecolor; } }
        let c = toCanvas(await blobImg(blob), +size.value, '#ffffff'); if (seam.checked) c = makeSeamless(c);
        items.push({ canvas: c, name: m.name });
      } catch (e) { toast(`تعذّر تجهيز ${m.name}: ${e.message}`, true); }
    }
    if (items.length) { download(patFile(items), 'ITQAN_Texture_Patterns.pat'); toast('تم التنزيل. انقر الملف نقرًا مزدوجًا أو اسحبه إلى Photoshop لتظهر الأنماط في لوحة Patterns.', false, 7000); }
    refreshBtn();
  };
  let tm; q.oninput = () => { clearTimeout(tm); tm = setTimeout(run, 450); };
  return { el: h('div', {}, h('div', { class: 'note info' }, 'صور أسطح حقيقية متكررة دون فواصل (خشب، رخام، طوب، بلاط، قماش، عشب…) تتحول إلى أنماط Photoshop. يستخدمها المصمم في تلوين المساقط والواجهات المعمارية ولوحات العرض، وفي الخلفيات والموكب وPattern Overlay وأداة Pattern Stamp.'),
    h('div', { class: 'psl-bar' }, q, size, h('label', { class: 'check' }, seam, ' معالجة إضافية لإخفاء الفواصل')), quick, info, grid, h('div', { class: 'actions center' }, more),
    h('div', { class: 'panel ps-actions psl-sticky' }, dl, h('a', { class: 'btn ghost sm', href: '#/tool/ps-patterns' }, 'أو حوّل صورك أنت إلى أنماط')),
    h('p', { class: 'muted credit' }, 'الخامات من Poly Haven و ambientCG، وكلها CC0: مجانية تمامًا للاستخدام التجاري دون ذكر المصدر. خامات المكتبتين متكررة أصلًا دون فواصل.')), run };
}

/* ================================================================ لوحات الألوان (.aco و .ase) */
const PALETTES = [
  ['رمال الصحراء', ['#f4e1c1', '#e3bb88', '#c98f52', '#8c5a2b', '#3e2a1a']], ['النيل', ['#e8f4f8', '#9fd3e0', '#3d9ab8', '#1d5f82', '#0b2e45']], ['زيتون وطين', ['#eeeadb', '#b8b58a', '#7d7a4b', '#a0613d', '#4b3424']],
  ['ذهب وأسود فاخر', ['#0e0e0e', '#2b2b2b', '#8a6d2f', '#c9a24a', '#f2dfa7']], ['نعناع منعش', ['#f1faf6', '#b9e7d4', '#5cc2a0', '#1f8a6c', '#0f4b3c']], ['غروب', ['#2d1b3d', '#6b2d5c', '#c94b4b', '#f0884a', '#f9d27a']],
  ['ليل المدينة', ['#0d1321', '#1d2d44', '#3e5c76', '#748cab', '#f0ebd8']], ['ورد مجفف', ['#f7ece9', '#e3c1b9', '#c48b85', '#8f5a5f', '#4a2f37']], ['خرساني صناعي', ['#f2f2f0', '#c9c8c3', '#8e8d88', '#55544f', '#2a2a28']],
  ['اسكندنافي', ['#fbf8f3', '#e7ded1', '#c7b8a1', '#7b8b7a', '#384238']], ['تركواز وبرتقالي', ['#073b4c', '#118ab2', '#06d6a0', '#ffd166', '#ef476f']], ['شاي بالحليب', ['#fdf6ec', '#ead7bb', '#c9a77c', '#8d6a46', '#4e3826']],
  ['غابة', ['#e9f1e2', '#a7c38f', '#5e8a4a', '#2f5233', '#17261b']], ['بحر هادئ', ['#f0f7fa', '#c5e2ea', '#7fb8c7', '#3b7d92', '#1b3f4f']], ['ألوان الخريف', ['#f6e7cb', '#e0a458', '#c1666b', '#7a3e48', '#3d2c2e']],
  ['حلوى الباستيل', ['#fde2e4', '#fad2e1', '#e2ece9', '#bee1e6', '#cddafd']], ['بنفسجي ملكي', ['#f3eefc', '#cbb7ef', '#9670d6', '#5b3aa0', '#2b1b52']], ['نحاس وأخضر', ['#1f3a33', '#3c6e5d', '#b87333', '#e0a96d', '#f5e6cc']],
  ['أحادي أزرق', ['#eef4ff', '#c6d8ff', '#7ea6f6', '#3767d6', '#173a8a']], ['هوية تقنية', ['#0f172a', '#334155', '#0ea5e9', '#22d3ee', '#f8fafc']], ['طبيعي دافئ', ['#fffaf0', '#f0d9b5', '#d4a373', '#a3b18a', '#588157']],
  ['قهوة', ['#f5ebe0', '#d5bdaf', '#a68a64', '#6f4e37', '#3b2418']], ['أحمر عنابي', ['#fbeaea', '#e6a5a5', '#b23a48', '#7a1e2c', '#3d0e16']], ['بحر متوسط', ['#ffffff', '#e8eef2', '#7fa7c9', '#2f6690', '#d9a441']],
  ['ذهبي إسلامي', ['#0b3d2e', '#14594a', '#c8a951', '#efe1b0', '#faf6ea']], ['مكتب حديث', ['#f7f7f7', '#dcdcdc', '#2e86ab', '#f18f01', '#1b1b1e']], ['ريفي', ['#efe6dd', '#c7b299', '#8c6e54', '#5b7553', '#2f2a24']],
  ['نيون', ['#0b0b0f', '#ff2e88', '#7a00ff', '#00e5ff', '#d6ff00']], ['رمادي دافئ', ['#f6f4f1', '#dedad3', '#b6afa4', '#7e776d', '#45403a']], ['ربيع', ['#fff8e1', '#ffd54f', '#aed581', '#4fc3f7', '#f48fb1']],
];
const hexRgb = (c) => [1, 3, 5].map(i => parseInt(c.slice(i, i + 2), 16));
const rgbHex = (r, g, b) => '#' + [r, g, b].map(v => Math.max(0, Math.min(255, Math.round(v))).toString(16).padStart(2, '0')).join('');
export function acoFile(colors) {
  const w = new BW();
  w.u16(1).u16(colors.length);
  for (const [c] of colors) { const [r, g, b] = hexRgb(c); w.u16(0).u16(r * 257).u16(g * 257).u16(b * 257).u16(0); }
  w.u16(2).u16(colors.length);
  for (const [c, n] of colors) { const [r, g, b] = hexRgb(c); w.u16(0).u16(r * 257).u16(g * 257).u16(b * 257).u16(0).ustr(n || c); }
  return w.bytes();
}
export function aseFile(groups) {
  const w = new BW(), blocks = [];
  const nameBytes = (s) => { const t = String(s) + '\0', b = new BW(); b.u16(t.length); for (let i = 0; i < t.length; i++) b.u16(t.charCodeAt(i)); return b.bytes(); };
  for (const [gname, colors] of groups) {
    const nb = nameBytes(gname); blocks.push([0xC001, nb]);
    for (const [c, n] of colors) {
      const b = new BW(); b.push(nameBytes(n || c)).ascii('RGB ');
      const f = new Uint8Array(12), dv = new DataView(f.buffer); hexRgb(c).forEach((v, i) => dv.setFloat32(i * 4, v / 255)); b.push(f).u16(2);
      blocks.push([0x0001, b.bytes()]);
    }
    blocks.push([0xC002, new Uint8Array(0)]);
  }
  w.ascii('ASEF').u16(1).u16(0).u32(blocks.length);
  for (const [t, d] of blocks) w.u16(t).u32(d.length).push(d);
  return w.bytes();
}
// تناغمات لونية من لون أساسي
function hsl2hex(hh, s, l) { s /= 100; l /= 100; const k = (n) => (n + hh / 30) % 12, a = s * Math.min(l, 1 - l), f = (n) => l - a * Math.max(-1, Math.min(k(n) - 3, Math.min(9 - k(n), 1))); return rgbHex(f(0) * 255, f(8) * 255, f(4) * 255); }
function hex2hsl(c) { let [r, g, b] = hexRgb(c).map(v => v / 255); const mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2; let hh = 0, s = 0; if (mx !== mn) { const d = mx - mn; s = l > .5 ? d / (2 - mx - mn) : d / (mx + mn); hh = mx === r ? (g - b) / d + (g < b ? 6 : 0) : mx === g ? (b - r) / d + 2 : (r - g) / d + 4; hh *= 60; } return [hh, s * 100, l * 100]; }
function harmonies(base) {
  const [hh, s, l] = hex2hsl(base), H = (d) => (hh + d + 360) % 360;
  return [['متدرج أحادي', [92, 75, 55, 38, 22].map(L => hsl2hex(hh, s, L))], ['متكامل', [base, hsl2hex(hh, s, Math.min(90, l + 25)), hsl2hex(H(180), s, l), hsl2hex(H(180), s, Math.max(15, l - 20)), hsl2hex(hh, 10, 95)]],
    ['ثلاثي', [base, hsl2hex(H(120), s, l), hsl2hex(H(240), s, l), hsl2hex(hh, s * .3, 92), hsl2hex(hh, s * .4, 18)]], ['متجاور', [hsl2hex(H(-30), s, l), base, hsl2hex(H(30), s, l), hsl2hex(H(60), s, Math.min(90, l + 15)), hsl2hex(hh, s * .3, 15)]],
    ['منقسم متكامل', [base, hsl2hex(H(150), s, l), hsl2hex(H(210), s, l), hsl2hex(hh, s * .2, 96), hsl2hex(hh, s * .5, 20)]]];
}
// استخراج الألوان الغالبة من صورة (تجميع k-means)
async function imagePalette(file, k = 6) {
  const img = await blobImg(file), c = toCanvas(img, 160), d = c.getContext('2d').getImageData(0, 0, c.width, c.height).data, px = [];
  for (let i = 0; i < d.length; i += 4) if (d[i + 3] > 128) px.push([d[i], d[i + 1], d[i + 2]]);
  let cs = Array.from({ length: k }, (_, i) => px[Math.floor((i + .5) * px.length / k)].slice());
  for (let it = 0; it < 12; it++) {
    const sum = cs.map(() => [0, 0, 0, 0]);
    for (const p of px) { let bi = 0, bd = 1e9; cs.forEach((q, j) => { const dd = (p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 + (p[2] - q[2]) ** 2; if (dd < bd) { bd = dd; bi = j; } }); const s = sum[bi]; s[0] += p[0]; s[1] += p[1]; s[2] += p[2]; s[3]++; }
    cs = cs.map((q, j) => sum[j][3] ? [sum[j][0] / sum[j][3], sum[j][1] / sum[j][3], sum[j][2] / sum[j][3], sum[j][3]] : q);
  }
  return cs.sort((a, b) => (b[3] || 0) - (a[3] || 0)).map(q => rgbHex(q[0], q[1], q[2])).sort((a, b) => hex2hsl(b)[2] - hex2hsl(a)[2]);
}
function palettesTab() {
  const box = h('div', { class: 'psl-pals' }), gen = h('div', { class: 'psl-pals' });
  const palCard = (name, cols) => {
    const sw = h('div', { class: 'psl-sw' }, ...cols.map(c => { const s = h('button', { type: 'button', style: { background: c }, title: c }, h('small', { dir: 'ltr' }, c)); s.onclick = () => { navigator.clipboard?.writeText(c); toast('نُسخ ' + c); }; return s; }));
    const named = cols.map((c, i) => [c, `${name} ${i + 1}`]);
    const aco = h('button', { type: 'button', class: 'btn ghost sm', onclick: () => download(acoFile(named), safeName(name) + '.aco') }, h('bdi', { dir: 'ltr' }, '.aco'));
    const ase = h('button', { type: 'button', class: 'btn ghost sm', onclick: () => download(aseFile([[name, named]]), safeName(name) + '.ase') }, h('bdi', { dir: 'ltr' }, '.ase'));
    return h('div', { class: 'psl-pal' }, sw, h('div', { class: 'psl-frow' }, h('b', {}, name), aco, ase));
  };
  PALETTES.forEach(([n, c]) => box.append(palCard(n, c)));
  const all = h('button', { type: 'button', class: 'btn' }, ico('download', 16), 'تنزيل كل اللوحات في ملف واحد (.ase)');
  all.onclick = () => download(aseFile(PALETTES.map(([n, c]) => [n, c.map((x, i) => [x, `${n} ${i + 1}`])])), 'ITQAN_Palettes.ase');
  const allAco = h('button', { type: 'button', class: 'btn light' }, 'أو ملف Photoshop (.aco)');
  allAco.onclick = () => download(acoFile(PALETTES.flatMap(([n, c]) => c.map((x, i) => [x, `${n} ${i + 1}`]))), 'ITQAN_Palettes.aco');
  const base = h('input', { type: 'color', value: '#0f766e', class: 'psl-color' });
  const paintGen = () => { gen.innerHTML = ''; harmonies(base.value).forEach(([n, c]) => gen.append(palCard(n, c))); };
  base.oninput = paintGen;
  const imgIn = h('input', { type: 'file', accept: 'image/*', class: 'hidden' }), imgBtn = h('button', { type: 'button', class: 'btn light sm' }, ico('image', 15), 'استخرج لوحة من صورة');
  imgBtn.onclick = () => imgIn.click();
  imgIn.onchange = async () => { const f = imgIn.files[0]; imgIn.value = ''; if (!f) return; try { const cols = await imagePalette(f); gen.prepend(palCard('من صورة ' + f.name.replace(/\.[^.]+$/, '').slice(0, 20), cols)); } catch (e) { toast(e.message, true); } };
  paintGen();
  return { el: h('div', {}, h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'أنشئ لوحتك'), h('div', { class: 'psl-bar' }, h('label', { class: 'psl-cl' }, 'اللون الأساسي ', base), imgBtn, imgIn), gen),
    h('h3', {}, 'لوحات جاهزة'), box, h('div', { class: 'panel ps-actions' }, all, allAco),
    h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'الاستخدام'), h('ol', { class: 'pg-list' }, h('li', {}, 'ملف .aco: في Photoshop افتح لوحة Swatches ← من قائمتها Import Swatches.'), h('li', {}, 'ملف .ase: يعمل في Photoshop و Illustrator و InDesign، ويحفظ كل لوحة مجموعةً باسمها.'), h('li', {}, 'اضغط أي لون لنسخ رمزه.')))), run: () => { } };
}

/* ================================================================ الصور والخلفيات (Openverse) */
const OV_CAT = [['', 'الكل'], ['photograph', 'صور فوتوغرافية'], ['illustration', 'رسوم توضيحية'], ['digitized_artwork', 'أعمال فنية']];
const QUICK = [['خلفيات', 'background'], ['خامات ورق', 'paper texture'], ['أوفرلاي بوكيه', 'bokeh'], ['دخان', 'smoke'], ['سماء وغيوم', 'sky clouds'], ['ألوان مائية', 'watercolor texture'], ['جرانج', 'grunge texture'], ['زخارف إسلامية', 'islamic pattern'], ['طبيعة', 'landscape'], ['مدن', 'city skyline']];
function imagesTab() {
  const q = h('input', { class: 'input', type: 'search', placeholder: 'ابحث: خلفية، سماء، دخان، ورق، مدينة، زخارف إسلامية…' });
  const cat = select(OV_CAT, ''), lic = select([['commercial', 'مسموح تجاريًا'], ['cc0', 'CC0 فقط (بلا شروط)']], 'commercial');
  const grid = h('div', { class: 'rs-grid hdri' }), info = h('p', { class: 'muted' });
  const quick = h('div', { class: 'rs-chips' }, ...QUICK.map(([a, e]) => h('button', { type: 'button', onclick: () => { q.value = a; run(e); } }, a)));
  let pageN = 1, words = '', more;
  const page = async () => {
    more.disabled = true;
    try {
      const p = new URLSearchParams({ q: words, page_size: '20', page: String(pageN), mature: 'false' });
      if (lic.value === 'cc0') p.set('license', 'cc0'); else p.set('license_type', 'commercial');
      if (cat.value) p.set('category', cat.value);
      const d = await (await smartFetch('https://api.openverse.org/v1/images/?' + p)).json();
      for (const x of d.results || []) {
        const st = h('small', { class: 'rs-st' }, `${(x.license || '').toUpperCase()} ${x.license_version || ''} · ${x.width || '?'}×${x.height || '?'}`);
        const b = h('button', { type: 'button', class: 'rs-card', title: x.title || '' }, h('img', { src: x.thumbnail, alt: '', loading: 'lazy' }), h('span', {}, x.title || 'صورة'), h('small', { class: 'md-by' }, x.creator ? 'بواسطة ' + x.creator : ''), st);
        b.onclick = () => saveImg(x, st);
        grid.append(b);
      }
      info.textContent = `${fmtN(d.result_count)} صورة بتراخيص مفتوحة من Openverse — اضغط الصورة لتنزيلها مع ملف نسبتها لصاحبها.`;
      pageN++; more.classList.toggle('hidden', pageN > (d.page_count || 1));
    } catch (e) { info.textContent = 'تعذّر الاتصال بمكتبة الصور: ' + e.message; }
    more.disabled = false;
  };
  more = pager(page);
  async function saveImg(x, st) {
    const credit = `${x.title || 'Image'} by ${x.creator || 'unknown'}\r\nLicense: ${(x.license || '').toUpperCase()} ${x.license_version || ''} ${x.license_url || ''}\r\nSource: ${x.foreign_landing_url || x.url}\r\n${x.attribution || ''}\r\n`;
    st.textContent = 'جارٍ التنزيل…';
    try {
      const r = await smartFetch(x.url), blob = await r.blob(), ext = (blob.type.split('/')[1] || 'jpg').replace('jpeg', 'jpg');
      await zipDownload([[`${safeName(x.title)}.${ext}`, blob], ['CREDIT.txt', credit]], `${safeName(x.title)}.zip`);
      st.textContent = '✓ نُزّلت مع ملف النسبة';
    } catch {
      window.open(x.foreign_landing_url || x.url, '_blank', 'noopener');
      st.textContent = 'فُتحت صفحة الصورة لتنزيلها من مصدرها';
    }
  }
  const run = (eng) => { grid.innerHTML = ''; pageN = 1; words = eng || arQuery(q.value) || 'background texture'; info.textContent = 'جارٍ البحث…'; page(); };
  let tm; q.oninput = () => { clearTimeout(tm); tm = setTimeout(() => run(), 500); };
  cat.onchange = () => run(words); lic.onchange = () => run(words);
  return { el: h('div', {}, h('div', { class: 'psl-bar' }, q, cat, lic), quick, info, grid, h('div', { class: 'actions center' }, more),
    h('p', { class: 'muted credit' }, 'الصور من Openverse (فهرس مفتوح لأكثر من 800 مليون عمل بتراخيص Creative Commons). احتفظ بملف CREDIT.txt واذكر صاحب العمل إذا كان ترخيصه CC BY أو CC BY-SA.')), run: () => run() };
}

/* ================================================================ دليل المواقع وأدوات إتقان */
const SITES = [
  ['موكب (Mockups) مجانية', 'layers', [['Mockup World', 'https://www.mockupworld.co/', 'موكبات مجانية مختارة لكل شيء: شعارات وتغليف وشاشات'], ['Unblast', 'https://unblast.com/mockups/', 'موكبات وقوالب PSD مجانية للاستخدام التجاري'], ['Graphic Burger', 'https://graphicburger.com/mock-ups/', 'موكبات عالية الجودة'], ['Pixeden (المجاني)', 'https://www.pixeden.com/free-design-web-resources', 'موكبات وقوالب احترافية مجانية']]],
  ['فُرَش Photoshop', 'paintbrush', [['فُرَش Kyle Webster من Adobe', 'https://www.adobe.com/products/photoshop/brushes.html', 'مئات الفُرَش الاحترافية مجانًا لمشتركي Photoshop'], ['Brusheezy', 'https://www.brusheezy.com/free', 'آلاف الفُرَش المجانية (راجع ترخيص كل فرشاة)'], ['DeviantArt Resources', 'https://www.deviantart.com/tag/photoshopbrushes', 'فُرَش يشاركها الفنانون']]],
  ['أكشن وفلاتر وإعدادات ألوان', 'wand-sparkles', [['Brusheezy Actions', 'https://www.brusheezy.com/actions', 'أكشن Photoshop مجانية للتأثيرات'], ['Creative Market (المجاني أسبوعيًا)', 'https://creativemarket.com/free-goods', 'منتجات مدفوعة تُتاح مجانًا كل أسبوع'], ['FreePresets', 'https://www.freepresets.com/', 'إعدادات Lightroom و LUTs مجانية']]],
  ['خامات وأوفرلاي', 'images', [['Texturelabs', 'https://texturelabs.org/', 'خامات فوتوغرافية عالية الدقة مجانًا (ورق، جرانج، ضوء، غبار)'], ['ambientCG', 'https://ambientcg.com/', 'خامات PBR بترخيص CC0'], ['Poly Haven', 'https://polyhaven.com/textures', 'خامات و HDRI بترخيص CC0']]],
  ['صور مجانية', 'image', [['Unsplash', 'https://unsplash.com/', 'صور فوتوغرافية عالية الجودة مجانًا'], ['Pexels', 'https://www.pexels.com/', 'صور وفيديوهات مجانية'], ['Pixabay', 'https://pixabay.com/', 'صور ورسوم متجهة وفيديو مجانًا']]],
  ['تدرجات وألوان', 'palette', [['Adobe Color', 'https://color.adobe.com/', 'إنشاء لوحات الألوان واستكشافها'], ['Coolors', 'https://coolors.co/', 'مولد لوحات ألوان سريع'], ['uiGradients', 'https://uigradients.com/', 'تدرجات جاهزة بأكوادها']]],
  ['خطوط عربية', 'type', [['Google Fonts (العربية)', 'https://fonts.google.com/?subset=arabic', 'خطوط عربية مجانية للاستخدام التجاري'], ['Adobe Fonts', 'https://fonts.adobe.com/', 'مضمنة في اشتراك Creative Cloud']]],
];
function sitesTab() {
  const own = h('div', { class: 'psl-own' }, ...[['ps-patterns', 'grid-3x3', 'صانع الأنماط (.pat)', 'حوّل صورك إلى أنماط متكررة'], ['ps-brushes', 'paintbrush', 'صانع الفُرَش (.abr)', 'فُرَش من صورك أو نصوصك'], ['ps-styles', 'wand-sparkles', 'صانع أنماط الطبقات', 'ظلال وتوهج وحدود وتدرجات'], ['font-maker', 'type', 'صانع الخطوط', 'خط حاسوب من خط يدك']]
    .map(([id, ic, t, d]) => h('a', { class: 'psl-ownc', href: '#/tool/' + id }, ico(ic, 22), h('b', {}, t), h('small', { class: 'muted' }, d))));
  return { el: h('div', {}, h('h3', {}, 'أدوات إتقان لصناعة ملحقات Photoshop'), own,
    ...SITES.map(([t, ic, items]) => h('div', { class: 'panel psl-sites' }, h('h3', { style: { marginTop: 0 } }, ico(ic, 18), ' ', t),
      h('div', { class: 'psl-links' }, ...items.map(([n, u, d]) => h('a', { href: u, target: '_blank', rel: 'noopener' }, h('b', { dir: 'auto' }, n), h('small', { class: 'muted' }, d)))))),
    h('p', { class: 'muted' }, 'هذه مواقع خارجية؛ راجع ترخيص كل ملف قبل استخدامه تجاريًا.')), run: () => { } };
}

/* ================================================================ الواجهة */
export function renderPsLibrary(root) {
  const TABS = [['fonts', 'الخطوط', 'type', fontsTab], ['icons', 'الأيقونات والأشكال', 'shapes', iconsTab], ['patterns', 'أنماط الأسطح (.pat)', 'grid-3x3', patternsTab], ['palettes', 'لوحات الألوان', 'palette', palettesTab],
    ['images', 'الصور والخلفيات', 'images', imagesTab], ['sites', 'موكب وفُرَش وأكشن', 'layers', sitesTab]];
  const bar = h('div', { class: 'psl-tabs' }), body = h('div', {}), made = {};
  const show = (id) => {
    bar.querySelectorAll('button').forEach(b => b.classList.toggle('on', b.dataset.id === id));
    body.querySelectorAll(':scope > div').forEach(d => d.classList.add('hidden'));
    if (!made[id]) { const t = TABS.find(x => x[0] === id)[3](); made[id] = t; body.append(t.el); t.run(); }
    made[id].el.classList.remove('hidden');
    try { localStorage.setItem('itq-psl-tab', id); } catch { }
  };
  TABS.forEach(([id, t, ic]) => bar.append(h('button', { type: 'button', 'data-id': id, onclick: () => show(id) }, ico(ic, 17), t)));
  root.append(bar, body);
  let first = 'fonts'; try { first = localStorage.getItem('itq-psl-tab') || 'fonts'; } catch { }
  show(TABS.some(x => x[0] === first) ? first : 'fonts');
}
