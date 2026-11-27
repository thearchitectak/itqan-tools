// مكتبات الخامات المجانية (CC0): Poly Haven و ambientCG — البحث والتنزيل بكل الدقات.
import { libs } from '../ui.js';
import { classify } from './taxonomy.js';

/* ---------- الجلب: مباشرة من المكتبة، ثم عبر وسيط الموقع إن منع المتصفح ذلك ---------- */
const viaProxy = new Set();
const proxied = (u) => '/api/asset?u=' + encodeURIComponent(u);
export async function smartFetch(url, { onProgress, signal } = {}) {
  const host = new URL(url).hostname;
  let r = null;
  if (!viaProxy.has(host)) {
    try { r = await fetch(url, { mode: 'cors', signal }); if (!r.ok) r = null; } catch (e) { if (e.name === 'AbortError') throw e; viaProxy.add(host); r = null; }
  }
  if (!r) { r = await fetch(proxied(url), { signal }); if (!r.ok) throw new Error('تعذّر تنزيل الملف من المكتبة (' + r.status + ').'); }
  if (!onProgress || !r.body) return r;
  const total = +r.headers.get('content-length') || 0, reader = r.body.getReader(), parts = []; let got = 0;
  for (;;) { const { done, value } = await reader.read(); if (done) break; parts.push(value); got += value.length; onProgress(got, total); }
  return new Response(new Blob(parts, { type: r.headers.get('content-type') || '' }));
}
const getJson = async (u) => (await smartFetch(u)).json();

/* ---------- البحث بالعربية: قاموس مصطلحات الخامات ---------- */
const AR = {
  'رخام': 'marble', 'جرانيت': 'granite', 'حجر': 'stone', 'صخر': 'rock', 'خشب': 'wood', 'باركيه': 'parquet floor wood', 'أرضية': 'floor', 'ارضية': 'floor', 'بلوط': 'oak', 'جوز': 'walnut',
  'خرسانة': 'concrete', 'خرسانه': 'concrete', 'أسمنت': 'concrete', 'اسمنت': 'concrete', 'محارة': 'plaster', 'لياسة': 'plaster', 'بلاستر': 'plaster', 'جبس': 'plaster', 'دهان': 'paint', 'طلاء': 'paint',
  'طوب': 'brick', 'بلوك': 'block', 'بلاط': 'tiles', 'سيراميك': 'ceramic tiles', 'بورسلين': 'porcelain tiles', 'موزاييك': 'mosaic', 'تيرازو': 'terrazzo', 'موزايكو': 'terrazzo',
  'معدن': 'metal', 'حديد': 'iron metal', 'صدأ': 'rust', 'نحاس': 'copper', 'ذهبي': 'gold', 'ألومنيوم': 'aluminium', 'ستانلس': 'steel', 'فولاذ': 'steel',
  'قماش': 'fabric', 'كتان': 'linen', 'قطن': 'cotton', 'مخمل': 'velvet', 'جلد': 'leather', 'سجاد': 'carpet', 'موكيت': 'carpet', 'ورق حائط': 'wallpaper',
  'أسفلت': 'asphalt', 'اسفلت': 'asphalt', 'تراب': 'soil ground', 'أرض': 'ground', 'رمل': 'sand', 'عشب': 'grass', 'نجيل': 'grass', 'حصى': 'gravel', 'زلط': 'gravel', 'طين': 'mud',
  'سقف': 'roof', 'قرميد': 'roof tiles', 'زجاج': 'glass', 'بلاستيك': 'plastic', 'فلين': 'cork', 'بامبو': 'bamboo', 'خيزران': 'rattan wicker', 'لحاء': 'bark',
  'أبيض': 'white', 'ابيض': 'white', 'أسود': 'black', 'اسود': 'black', 'رمادي': 'grey', 'بيج': 'beige', 'بني': 'brown', 'أحمر': 'red', 'أخضر': 'green', 'أزرق': 'blue', 'كريمي': 'cream',
  'ستانلس ستيل': 'stainless', 'كروم': 'chrome', 'ذهب': 'gold', 'فضة': 'silver', 'فضي': 'silver', 'برونز': 'bronze', 'نحاس أصفر': 'brass', 'نحاس أحمر': 'copper', 'شبكي': 'mesh', 'شبك': 'mesh', 'مخرم': 'perforated', 'صاج': 'sheet metal', 'مموج': 'corrugated', 'شيكر': 'diamond plate', 'جريلات': 'grate',
  'ترافرتين': 'travertine', 'أونكس': 'onyx', 'اونكس': 'onyx', 'أردواز': 'slate', 'اردواز': 'slate', 'جيري': 'limestone', 'رملي': 'sandstone', 'إنترلوك': 'pavers', 'انترلوك': 'pavers', 'رصيف': 'paving', 'أرصفة': 'paving', 'بردورة': 'curb', 'كوبل': 'cobblestone',
  'تيراكوتا': 'terracotta', 'سداسي': 'hexagon', 'هيرينغبون': 'herringbone', 'ميترو': 'subway', 'منقوش': 'pattern', 'قش': 'thatched', 'شينجل': 'shingles', 'فرو': 'fur', 'صوف': 'wool', 'ساتان': 'satin', 'جينز': 'denim', 'خوص': 'wicker', 'حصير': 'tatami', 'حبال': 'rope',
  'فلين': 'cork', 'مطاط': 'rubber', 'إسفنج': 'foam', 'ثلج': 'snow', 'جليد': 'ice', 'طحالب': 'moss', 'أوراق': 'leaves', 'ورق': 'paper', 'كرتون': 'cardboard', 'كونتر': 'plywood', 'حبيبي': 'chipboard', 'قشرة': 'veneer', 'لحاء': 'bark', 'مدهون': 'painted', 'واجهة': 'facade',
  'مصقول': 'polished', 'لامع': 'glossy', 'مطفي': 'matte', 'خشن': 'rough', 'قديم': 'old weathered', 'متشقق': 'cracked', 'نظيف': 'clean', 'مكشوف': 'exposed', 'مقلم': 'striped',
};
export function toQuery(text) {
  const words = String(text || '').toLowerCase().replace(/[،,]/g, ' ').split(/\s+/).filter(Boolean);
  const out = [];
  for (let i = 0; i < words.length; i++) {
    const two = words[i] + ' ' + (words[i + 1] || '');
    if (AR[two]) { out.push(...AR[two].split(' ')); i++; continue; }
    const w = words[i].replace(/^ال/, '');
    if (AR[words[i]]) out.push(...AR[words[i]].split(' '));
    else if (AR[w]) out.push(...AR[w].split(' '));
    else if (/[a-z0-9]/.test(w)) out.push(w);
  }
  return [...new Set(out)];
}

/* ---------- Poly Haven ---------- */
let phList = null;
async function phAll() {
  if (!phList) phList = getJson('https://api.polyhaven.com/assets?t=textures').then(o => Object.entries(o).map(([id, a]) => ({
    src: 'ph', id, name: a.name, thumb: `https://cdn.polyhaven.com/asset_img/thumbs/${id}.png?width=256&height=256`,
    tags: [...(a.tags || []), ...(a.categories || []), ...String(a.category || '').toLowerCase().split(/[\/&,\s]+/)].map(t => String(t).toLowerCase()),
    desc: (a.description || '').toLowerCase(), size_m: Array.isArray(a.dimensions) && a.dimensions[0] ? [a.dimensions[0] / 1000, a.dimensions[1] / 1000] : null,
    pop: a.download_count || 0, date: (a.date_published || 0) * 1000, type: 'Material', url: `https://polyhaven.com/a/${id}`, license: 'CC0 — Poly Haven',
    phCats: (a.categories || []).map(c => String(c).toLowerCase()),
  })).map(classify)).catch(e => { phList = null; throw e; });
  return phList;
}
function score(item, words) {
  if (!words.length) return 1;
  const hay = item.name.toLowerCase() + ' ' + item.tags.join(' ') + ' ' + (item.desc || '') + ' ' + (item.cat || '') + ' ' + (item.sub || '');
  let s = 0;
  for (const w of words) { if (item.tags.includes(w)) s += 3; else if (item.name.toLowerCase().includes(w)) s += 3; else if (hay.includes(w)) s += 1; }
  return s;
}

/* ---------- تخزين الفهارس على الجهاز (يوم واحد) لتسريع الفتح ---------- */
const CDB = 'itq-catalog';
function cdb() { return new Promise((res) => { try { const r = indexedDB.open(CDB, 1); r.onupgradeneeded = () => r.result.createObjectStore('c'); r.onsuccess = () => res(r.result); r.onerror = () => res(null); } catch { res(null); } }); }
async function cget(k) { const d = await cdb(); if (!d) return null; return new Promise(res => { try { const t = d.transaction('c').objectStore('c').get(k); t.onsuccess = () => res(t.result || null); t.onerror = () => res(null); } catch { res(null); } }); }
async function cset(k, v) { const d = await cdb(); if (!d) return; try { d.transaction('c', 'readwrite').objectStore('c').put(v, k); } catch { } }
async function cached(key, ttl, fn) {
  const c = await cget(key); if (c && Date.now() - c.t < ttl && Array.isArray(c.v) && c.v.length) return c.v;
  try { const v = await fn(); cset(key, { t: Date.now(), v }); return v; } catch (e) { if (c?.v) return c.v; throw e; }
}

/* ---------- ambientCG: الفهرس الكامل (خامات + ملصقات Decals + أطالس) ---------- */
const ACG_API = 'https://ambientcg.com/api/v2/full_json';
async function acgPages(type, include) {
  const out = []; let offset = 0, total = Infinity;
  while (offset < total && offset < 6000) {
    const d = await getJson(`${ACG_API}?type=${type}&limit=250&offset=${offset}&sort=Popular&include=${include}`);
    total = d.numberOfResults || 0; const arr = d.foundAssets || []; if (!arr.length) break;
    arr.forEach((a, i) => out.push([a, offset + i])); offset += arr.length;
  }
  return out;
}
const acgThumb = (a) => a.previewImage?.['256-JPG-FFFFFF'] || a.previewImage?.['256-PNG'] || a.previewImage?.['256-WEBP'] || '';
let acgList = null;
async function acgAll() {
  if (!acgList) acgList = cached('acg-materials-v1', 864e5, async () => (await acgPages('Material,Decal,Atlas', 'tagData,displayData,previewData,dimensionsData')).map(([a, i]) => ({
    src: 'acg', id: a.assetId, name: a.displayName || a.assetId, thumb: acgThumb(a), type: a.dataType || 'Material',
    tags: (a.tags || []).map(t => String(t).toLowerCase()).concat(String(a.displayCategory || '').toLowerCase().split(/\s+/)), desc: '',
    size_m: a.dimensionX ? [a.dimensionX / 100, (a.dimensionY || a.dimensionX) / 100] : null, pop: a.downloadCount || 100000 - i,
    date: Date.parse(a.releaseDate || '') || 0, url: `https://ambientcg.com/a/${a.assetId}`, license: 'CC0 — ambientCG',
  }))).then(list => list.map(classify)).catch(e => { acgList = null; throw e; });
  return acgList;
}
// روابط التنزيل تُجلب عند الحاجة فقط (تخفيفًا لحجم الفهرس)
async function acgDownloads(m) {
  if (m.downloads) return m.downloads;
  const d = await getJson(`${ACG_API}?id=${encodeURIComponent(m.id)}&include=downloadData`);
  const a = (d.foundAssets || [])[0]; const dl = a?.downloadFolders?.default?.downloadFiletypeCategories?.zip?.downloads || [];
  return (m.downloads = dl.map(x => ({ attr: x.attribute, url: x.fullDownloadPath || x.downloadLink, size: x.size })));
}

/* ---------- الفهرس الموحّد ---------- */
export async function catalog() {
  const [ph, acg] = await Promise.allSettled([phAll(), acgAll()]);
  const out = [...(ph.status === 'fulfilled' ? ph.value : []), ...(acg.status === 'fulfilled' ? acg.value : [])];
  if (!out.length) throw new Error('تعذّر الوصول إلى مكتبات الخامات. تحقّق من الاتصال بالإنترنت.');
  return out;
}

// بحث موحّد في المكتبتين، مرتب بالتطابق ثم الشهرة (الخامات فقط، دون الملصقات والأطالس)
export async function searchMaterials(text, { limit = 48, words, types = ['Material'], tax = null } = {}) {
  words = words || toQuery(text);
  const all = await catalog();
  const out = all.filter(x => types.includes(x.type || 'Material') && (!tax?.cat || x.cat === tax.cat) && (!tax?.sub || x.sub === tax.sub)).map(x => ({ ...x, _s: score(x, words) })).filter(x => !words.length || x._s > 0);
  out.sort((a, b) => b._s - a._s || b.pop - a.pop);
  return out.slice(0, limit);
}

// تصفح كامل مع تصفية وترتيب وتقسيم إلى صفحات
// opts: { words, catWords, src: ''|'ph'|'acg', type: 'Material'|'Decal'|'Atlas', sort: 'relevance'|'popular'|'new'|'name', offset, limit }
export async function browseMaterials({ words = [], tcat = '', tsub = '', group = '', src = '', type = 'Material', sort = 'relevance', offset = 0, limit = 48 } = {}) {
  const all = await catalog();
  let list = all.filter(x => (x.type || 'Material') === type && (!src || x.src === src));
  if (type === 'Material') { if (tcat) list = list.filter(x => x.cat === tcat); if (tsub) list = list.filter(x => x.sub === tsub); }
  else if (group) list = list.filter(x => acgGroup(x) === group);
  if (words.length) list = list.map(x => ({ ...x, _s: score(x, words) })).filter(x => x._s > 0);
  const cmp = { popular: (a, b) => b.pop - a.pop, new: (a, b) => b.date - a.date, name: (a, b) => a.name.localeCompare(b.name), relevance: (a, b) => (b._s || 0) - (a._s || 0) || b.pop - a.pop }[sort] || ((a, b) => b.pop - a.pop);
  list.sort(cmp);
  return { items: list.slice(offset, offset + limit), total: list.length, totalAll: all.length };
}
// عدّ الخامات لكل قسم رئيسي وفرعي (لنوع ومصدر محددين)
export async function taxCounts(type = 'Material', src = '') {
  const all = await catalog(), c = { all: 0, cat: {}, sub: {}, group: {} };
  for (const x of all) {
    if ((x.type || 'Material') !== type || (src && x.src !== src)) continue;
    c.all++;
    if (type === 'Material') { c.cat[x.cat] = (c.cat[x.cat] || 0) + 1; const k = x.cat + '/' + x.sub; c.sub[k] = (c.sub[k] || 0) + 1; }
    else { const g = acgGroup(x); c.group[g] = (c.group[g] || 0) + 1; }
  }
  return c;
}
export const acgGroup = (x) => String(x.id || '').replace(/\d+[A-Z]?(_.*)?$/, '').replace(/\d+$/, '');
export async function catalogCounts() {
  const all = await catalog(), c = { all: all.length, ph: 0, acg: 0, Material: 0, Decal: 0, Atlas: 0 };
  for (const x of all) { c[x.src]++; c[x.type || 'Material']++; }
  return c;
}

/* ---------- الدقات المتاحة ---------- */
export const RES_ORDER = ['2k', '4k', '8k', '16k'];
export async function resolutionsOf(m) {
  if (m.src === 'ph') { const f = await phFiles(m.id); return RES_ORDER.filter(r => f.Diffuse?.[r]); }
  if (m.src === 'acg') { const dl = await acgDownloads(m); return RES_ORDER.filter(r => dl.some(d => d.attr.toLowerCase().startsWith(r + '-'))); }
  return ['2k'];
}
const phCache = {};
const phFiles = (id) => (phCache[id] = phCache[id] || getJson('https://api.polyhaven.com/files/' + id).catch(e => { delete phCache[id]; throw e; }));

/* ---------- تنزيل الخرائط ---------- */
// يعيد { maps: { basecolor, normal, roughness, ao, height, metal, opacity }, ext }
export async function fetchMaps(m, res, fmt, onProgress) {
  const ext = fmt === 'png' ? 'png' : 'jpg';
  if (m.src === 'ph') {
    const f = await phFiles(m.id);
    const pick = (k) => f[k]?.[res]?.[ext] || f[k]?.[res]?.jpg || f[k]?.[res]?.png;
    const want = { basecolor: 'Diffuse', normal: 'nor_dx', roughness: 'Rough', ao: 'AO', height: 'Displacement' };
    for (const k of Object.keys(f)) { if (/^metal/i.test(k)) want.metal = k; if (/alpha|opacity|mask/i.test(k)) want.opacity = k; }
    const jobs = Object.entries(want).map(([k, key]) => [k, pick(key)]).filter(([, x]) => x);
    const total = jobs.reduce((a, [, x]) => a + (x.size || 0), 0) || 1; const got = {};
    const maps = {};
    await Promise.all(jobs.map(async ([k, x]) => {
      const r = await smartFetch(x.url, { onProgress: (g) => { got[k] = g; onProgress?.(Object.values(got).reduce((a, b) => a + b, 0) / total); } });
      maps[k] = await r.blob();
    }));
    if (!maps.basecolor) throw new Error('لا تتوفر خريطة اللون لهذه الدقة.');
    return { maps, ext };
  }
  if (m.src === 'acg') {
    const want = `${res.toUpperCase()}-${ext.toUpperCase()}`;
    const dl = await acgDownloads(m);
    const d = dl.find(x => x.attr.toUpperCase() === want) || dl.find(x => x.attr.toUpperCase().startsWith(res.toUpperCase() + '-'));
    if (!d) throw new Error('هذه الدقة غير متاحة لهذه الخامة.');
    const r = await smartFetch(d.url, { onProgress: (g, t) => onProgress?.(g / (t || d.size || 1)) });
    const JSZip = await libs.jszip(); const z = await JSZip.loadAsync(await r.blob());
    const maps = {}; let e2 = ext;
    const rules = [['basecolor', /_Color\./i], ['normal', /_NormalDX\./i], ['roughness', /_Roughness\./i], ['ao', /_AmbientOcclusion\./i], ['height', /_Displacement\./i], ['metal', /_Metalness\./i], ['opacity', /_Opacity\./i]];
    for (const name of Object.keys(z.files)) {
      if (z.files[name].dir || !/\.(jpe?g|png)$/i.test(name)) continue;
      for (const [k, re] of rules) if (re.test(name) && !maps[k]) { maps[k] = await z.files[name].async('blob'); e2 = name.split('.').pop().toLowerCase().replace('jpeg', 'jpg'); }
    }
    if (!maps.normal) for (const name of Object.keys(z.files)) if (/_NormalGL\./i.test(name)) { maps.normal = await z.files[name].async('blob'); maps._normalGL = true; }
    if (!maps.basecolor) throw new Error('لم تُعثر على خريطة اللون في ملف الخامة.');
    return { maps, ext: e2 };
  }
  throw new Error('مصدر غير معروف.');
}

/* ---------- HDRI: Poly Haven + ambientCG ---------- */
// توحيد التصنيفات بين المكتبتين لتعمل فلاتر نوع اللقطة على الاثنتين
const HSYN = { sky: 'skies', skies: 'skies', sunset: 'sunrise-sunset', sunrise: 'sunrise-sunset', dusk: 'sunrise-sunset', dawn: 'sunrise-sunset', night: 'night', 'blue hour': 'night', overcast: 'overcast', cloudy: 'partly cloudy', clear: 'clear', noon: 'midday', midday: 'midday', day: 'midday', indoor: 'indoor', interior: 'indoor', studio: 'studio', outdoor: 'outdoor', urban: 'urban', city: 'urban', nature: 'nature', forest: 'nature', field: 'nature' };
let hdriList = null;
export async function hdris() {
  if (!hdriList) hdriList = (async () => {
    const [ph, acg] = await Promise.allSettled([
      getJson('https://api.polyhaven.com/assets?t=hdris').then(o => Object.entries(o).map(([id, a]) => ({
        src: 'ph', id, name: a.name, cats: (a.categories || []).map(c => c.toLowerCase()), tags: (a.tags || []).map(t => t.toLowerCase()), pop: a.download_count || 0,
        thumb: `https://cdn.polyhaven.com/asset_img/thumbs/${id}.png?width=320&height=160`, url: `https://polyhaven.com/a/${id}`,
      }))),
      cached('acg-hdri-v1', 864e5, async () => (await acgPages('HDRI', 'tagData,displayData,previewData')).map(([a, i]) => {
        const tags = (a.tags || []).map(t => String(t).toLowerCase());
        const cats = [...new Set(tags.map(t => HSYN[t]).filter(Boolean).concat(tags.includes('indoor') ? [] : ['outdoor']))];
        return { src: 'acg', id: a.assetId, name: a.displayName || a.assetId, cats, tags, pop: Math.round((5000 - i) / 10), thumb: a.previewImage?.['512-JPG-242424'] || acgThumb(a), url: `https://ambientcg.com/a/${a.assetId}` };
      })),
    ]);
    const out = [...(ph.status === 'fulfilled' ? ph.value : []), ...(acg.status === 'fulfilled' ? acg.value : [])];
    if (!out.length) throw new Error('تعذّر الوصول إلى مكتبات HDRI.');
    return out;
  })().catch(e => { hdriList = null; throw e; });
  return hdriList;
}
// الدقات المتاحة لخريطة (x: عنصر من hdris())
export async function hdriResolutions(x) {
  if (typeof x === 'string') x = { src: 'ph', id: x };
  if (x.src === 'acg') { const dl = await acgDownloads(x); return dl.map(d => d.attr.toLowerCase()).filter(r => /^\d+k$/.test(r)).sort((a, b) => parseInt(a) - parseInt(b)); }
  const f = await getJson('https://api.polyhaven.com/files/' + x.id); return Object.keys(f.hdri || {}).sort((a, b) => parseInt(a) - parseInt(b));
}
// تنزيل الخريطة: يعيد { blob, ext } (hdr أو exr)
export async function hdriBlob(x, res, onProgress) {
  if (typeof x === 'string') x = { src: 'ph', id: x };
  if (x.src === 'acg') {
    const dl = await acgDownloads(x), d = dl.find(z => z.attr.toLowerCase() === res); if (!d) throw new Error('هذه الدقة غير متاحة.');
    const r = await smartFetch(d.url, { onProgress: (g, t) => onProgress?.(g / (t || d.size || 1)) });
    const z = await (await libs.jszip()).loadAsync(await r.blob());
    const names = Object.keys(z.files).filter(n => !z.files[n].dir);
    const pick = names.find(n => /\.hdr$/i.test(n)) || names.find(n => /\.exr$/i.test(n));
    if (!pick) throw new Error('لم يُعثر على ملف HDR داخل الحزمة.');
    return { blob: await z.files[pick].async('blob'), ext: pick.split('.').pop().toLowerCase() };
  }
  const f = await getJson('https://api.polyhaven.com/files/' + x.id);
  const y = f.hdri?.[res]?.hdr || f.hdri?.[res]?.exr; if (!y) throw new Error('هذه الدقة غير متاحة.');
  const r = await smartFetch(y.url, { onProgress: (g, t) => onProgress?.(g / (t || y.size || 1)) });
  return { blob: await r.blob(), ext: f.hdri[res].hdr ? 'hdr' : 'exr' };
}
// توافق مع الاستخدام القديم
export async function hdriFile(id, res, fmt = 'hdr') {
  const f = await getJson('https://api.polyhaven.com/files/' + id);
  const x = f.hdri?.[res]?.[fmt] || f.hdri?.[res]?.hdr; if (!x) throw new Error('هذه الدقة غير متاحة.');
  return x;
}

/* ---------- الموديلات: Poly Haven (CC0) ---------- */
let modelList = null;
export async function models() {
  if (!modelList) modelList = getJson('https://api.polyhaven.com/assets?t=models').then(o => Object.entries(o).map(([id, a]) => ({
    src: 'ph', id, name: a.name, cats: (a.categories || []).map(c => c.toLowerCase()), tags: (a.tags || []).map(t => t.toLowerCase()), pop: a.download_count || 0,
    date: (a.date_published || 0) * 1000, polycount: a.polycount || 0, thumb: `https://cdn.polyhaven.com/asset_img/thumbs/${id}.png?width=256&height=256`, url: `https://polyhaven.com/a/${id}`,
  }))).catch(e => { modelList = null; throw e; });
  return modelList;
}
// ملفات الموديل بصيغة ودقة خامات محددة: يعيد { fmt, res, files: [[relPath, url, size]] }
export async function modelFiles(id, res = '2k', prefer = ['fbx', 'gltf', 'blend']) {
  const f = await getJson('https://api.polyhaven.com/files/' + id);
  for (const fmt of prefer) {
    const byRes = f[fmt]; if (!byRes) continue;
    const ress = Object.keys(byRes).sort((a, b) => parseInt(a) - parseInt(b));
    const r = ress.includes(res) ? res : ress.filter(x => parseInt(x) <= parseInt(res)).pop() || ress[0];
    const main = byRes[r]?.[fmt]; if (!main) continue;
    const files = [[main.url.split('/').pop(), main.url, main.size || 0]];
    for (const [p, inc] of Object.entries(main.include || {})) files.push([p, inc.url, inc.size || 0]);
    return { fmt, res: r, files, formats: prefer.filter(k => f[k]) };
  }
  throw new Error('لا تتوفر صيغة مناسبة لهذا الموديل.');
}
