// أدوات Photoshop: صانع الأنماط (.pat) وصانع الفُرَش (.abr) وصانع أنماط الطبقات (سكربت .jsx).
// كل شيء يعمل داخل المتصفح؛ لا تُرفع الصور إلى أي خادم.
import { h, ico, toast, download, select, field, dropzone, baseName } from '../ui.js';
import { tilePreview } from './seam.js';

/* ---------- كاتب ملفات ثنائية (Big-endian كما يكتبها Photoshop) ---------- */
export class BW {
  constructor() { this.parts = []; this.len = 0; }
  push(u8) { this.parts.push(u8); this.len += u8.length; return this; }
  u8(v) { return this.push(new Uint8Array([v & 255])); }
  u16(v) { const b = new Uint8Array(2); new DataView(b.buffer).setUint16(0, v); return this.push(b); }
  u32(v) { const b = new Uint8Array(4); new DataView(b.buffer).setUint32(0, v >>> 0); return this.push(b); }
  ascii(s) { return this.push(new TextEncoder().encode(s)); }
  // نص Unicode بطول يسبقه (عدد الحروف شاملًا صفر النهاية) بترميز UTF-16BE
  ustr(s) {
    const t = String(s) + '\0';
    this.u32(t.length);
    const b = new Uint8Array(t.length * 2), dv = new DataView(b.buffer);
    for (let i = 0; i < t.length; i++) dv.setUint16(i * 2, t.charCodeAt(i));
    return this.push(b);
  }
  pascal(s) { const b = new TextEncoder().encode(s).slice(0, 255); this.u8(b.length); return this.push(b); }
  bytes() { const out = new Uint8Array(this.len); let p = 0; for (const x of this.parts) { out.set(x, p); p += x.length; } return out; }
}

/* ---------- قراءة الصور ---------- */
function loadImg(file) {
  return new Promise((res, rej) => { const u = URL.createObjectURL(file), im = new Image(); im.onload = () => res(im); im.onerror = () => rej(new Error('تعذّر فتح الصورة: ' + file.name)); im.src = u; });
}
export function toCanvas(src, maxSide, bg) {
  const w0 = src.naturalWidth || src.width, h0 = src.naturalHeight || src.height;
  const k = Math.min(1, maxSide / Math.max(w0, h0));
  const c = document.createElement('canvas'); c.width = Math.max(1, Math.round(w0 * k)); c.height = Math.max(1, Math.round(h0 * k));
  const x = c.getContext('2d', { willReadFrequently: true });
  if (bg) { x.fillStyle = bg; x.fillRect(0, 0, c.width, c.height); }
  x.imageSmoothingQuality = 'high'; x.drawImage(src, 0, 0, c.width, c.height);
  return c;
}
// تكرار دون فواصل: مزج الصورة بنسخة مزاحة نصف عرضها، فتختفي الحواف ويبقى الوسط من الأصل
export function makeSeamless(c) {
  const w = c.width, hh = c.height, x = c.getContext('2d');
  const a = x.getImageData(0, 0, w, hh).data, out = x.createImageData(w, hh), o = out.data;
  const hw = w / 2, hh2 = hh / 2;
  for (let y = 0; y < hh; y++) {
    const ty = Math.min(y, hh - 1 - y) / hh2;
    for (let i = 0; i < w; i++) {
      const tx = Math.min(i, w - 1 - i) / hw;
      let m = Math.min(tx, ty) * 2.2; m = m >= 1 ? 1 : m * m * (3 - 2 * m);          // وزن الأصل: صفر عند الحواف وواحد في الوسط
      const sx = (i + Math.floor(hw)) % w, sy = (y + Math.floor(hh2)) % hh;
      const p = (y * w + i) * 4, q = (sy * w + sx) * 4;
      for (let k = 0; k < 4; k++) o[p + k] = a[p + k] * m + a[q + k] * (1 - m);
    }
  }
  x.putImageData(out, 0, 0);
  return c;
}

/* ================================================================ الأنماط (.pat) */
// بنية ملف الأنماط: '8BPT' + إصدار + العدد، ثم لكل نمط: الإصدار 1، نظام الألوان RGB، الارتفاع والعرض، الاسم، المعرّف،
// ثم قائمة القنوات (Virtual Memory Array List): ثلاث قنوات R و G و B غير مضغوطة.
export function patFile(items) {
  const w = new BW();
  w.ascii('8BPT').u16(1).u32(items.length);
  for (const it of items) {
    const W = it.canvas.width, H = it.canvas.height;
    const px = it.canvas.getContext('2d', { willReadFrequently: true }).getImageData(0, 0, W, H).data;
    w.u32(1).u32(3).u16(H).u16(W).ustr(it.name || 'Pattern').pascal(crypto.randomUUID ? crypto.randomUUID() : String(Date.now() + Math.random()));
    const chans = [0, 1, 2].map(ch => { const d = new Uint8Array(W * H); for (let i = 0, j = ch; i < d.length; i++, j += 4) d[i] = px[j]; return d; });
    const NUM = 24;                                   // يكتب Photoshop عادةً 24 خانة قنوات + قناعين
    const body = new BW();
    body.u32(0).u32(0).u32(H).u32(W).u32(NUM);
    for (let i = 0; i < NUM + 2; i++) {
      if (i < 3) {
        body.u32(1).u32(23 + chans[i].length).u32(8).u32(0).u32(0).u32(H).u32(W).u16(8).u8(0).push(chans[i]);
      } else body.u32(0);
    }
    w.u32(3).u32(body.len).push(body.bytes());
  }
  return w.bytes();
}

export function renderPatterns(root) {
  const items = [];
  let sel = 0;
  const size = select([['4096', 'الأصلي (حتى 4096 بكسل)'], ['2048', '2048 بكسل'], ['1024', '1024 بكسل'], ['512', '512 بكسل'], ['256', '256 بكسل']], '1024');
  const seam = h('input', { type: 'checkbox' });
  const list = h('div', { class: 'ps-list' }), prev = h('div', { class: 'ps-prev' });
  const btn = h('button', { class: 'btn', type: 'button', disabled: true }, ico('download', 18), 'تنزيل ملف الأنماط (.pat)');
  const build = (it) => { let c = toCanvas(it.img, +size.value, '#ffffff'); if (seam.checked) c = makeSeamless(c); it.canvas = c; };
  const paint = () => {
    list.innerHTML = '';
    items.forEach((it, i) => {
      const nm = h('input', { class: 'input', value: it.name, oninput: (e) => { it.name = e.target.value; } });
      const card = h('div', { class: 'ps-item' + (i === sel ? ' on' : '') },
        h('img', { src: it.canvas.toDataURL('image/jpeg', 0.7), onclick: () => { sel = i; paint(); } }), nm,
        h('small', { class: 'muted' }, h('bdi', { dir: 'ltr' }, `${it.canvas.width} × ${it.canvas.height}`)),
        h('button', { type: 'button', class: 'btn ghost sm', title: 'حذف', onclick: () => { items.splice(i, 1); sel = Math.max(0, Math.min(sel, items.length - 1)); paint(); } }, ico('x', 16)));
      list.append(card);
    });
    prev.innerHTML = '';
    if (items[sel]) prev.append(h('figure', {}, tilePreview(items[sel].canvas, 3, 520), h('figcaption', {}, 'معاينة التكرار 3×3 — ' + items[sel].name)));
    btn.disabled = !items.length;
  };
  const rebuild = () => { items.forEach(build); paint(); };
  size.onchange = rebuild; seam.onchange = rebuild;
  const dz = dropzone({ accept: 'image/*', multiple: true, label: 'اختر الصور', hint: 'JPG أو PNG أو WEBP — كل صورة تصبح نمطًا في الملف نفسه', onFiles: async (files) => {
    for (const f of files) { try { const img = await loadImg(f); const it = { img, name: baseName(f.name).replace(/[_-]+/g, ' ') }; build(it); items.push(it); } catch (e) { toast(e.message, true); } }
    paint();
  } });
  btn.onclick = () => { if (!items.length) return; download(patFile(items), 'ITQAN_Patterns.pat'); toast('تم التنزيل. افتح الملف بالنقر المزدوج أو اسحبه إلى Photoshop.'); };
  root.append(
    h('div', { class: 'panel' }, dz,
      h('div', { class: 'ps-opts' }, field('مقاس النمط', size),
        h('label', { class: 'check' }, seam, ' جعل الصور متكررة دون فواصل (Seamless)'))),
    list, prev,
    h('div', { class: 'panel ps-actions' }, btn),
    howTo(['نزّل الملف ITQAN_Patterns.pat.', 'انقر الملف نقرًا مزدوجًا أو اسحبه داخل Photoshop، أو من لوحة Patterns (Window ← Patterns) اختر Import Patterns.',
      'استخدم الأنماط في Pattern Overlay أو Fill ← Pattern أو أداة Pattern Stamp.']));
}

/* ================================================================ الفُرَش (.abr) */
// فُرَش من نوع Sampled بصيغة ABR الإصدار 2 (يقرؤها Photoshop من الإصدار 7 حتى أحدث الإصدارات):
// لكل فرشاة: النوع 2، الطول، المسافة بين الطبعات، الاسم، الحدود، عمق 8 بت، ثم البيانات (255 = لون كامل).
export function abrFile(brushes) {
  const w = new BW();
  w.u16(2).u16(brushes.length);
  for (const b of brushes) {
    const body = new BW();
    body.u32(0).u16(Math.max(1, Math.min(999, b.spacing || 25))).ustr(b.name || 'Brush').u8(1)
      .u16(0).u16(0).u16(b.h).u16(b.w)
      .u32(0).u32(0).u32(b.h).u32(b.w)
      .u16(8).u8(0).push(b.data);
    w.u16(2).u32(body.len).push(body.bytes());
  }
  return w.bytes();
}
// صورة → قناع فرشاة: الداكن يرسم والفاتح شفاف (أو العكس)، مع مستويات للتباين وقص الفراغ حول الشكل
function brushFrom(canvas, { invert = false, black = 0, white = 255, pad = 4 } = {}) {
  const W = canvas.width, H = canvas.height, d = canvas.getContext('2d', { willReadFrequently: true }).getImageData(0, 0, W, H).data;
  const m = new Uint8Array(W * H);
  let x0 = W, y0 = H, x1 = -1, y1 = -1;
  const rng = Math.max(1, white - black);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const p = (y * W + x) * 4, a = d[p + 3] / 255;
    let l = 0.299 * d[p] + 0.587 * d[p + 1] + 0.114 * d[p + 2];
    l = Math.max(0, Math.min(255, (l - black) * 255 / rng));
    let v = (invert ? l : 255 - l) * a;
    v = v < 3 ? 0 : Math.round(v);
    m[y * W + x] = v;
    if (v) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
  }
  if (x1 < 0) return null;
  x0 = Math.max(0, x0 - pad); y0 = Math.max(0, y0 - pad); x1 = Math.min(W - 1, x1 + pad); y1 = Math.min(H - 1, y1 + pad);
  const w = x1 - x0 + 1, hh = y1 - y0 + 1, out = new Uint8Array(w * hh);
  for (let y = 0; y < hh; y++) out.set(m.subarray((y + y0) * W + x0, (y + y0) * W + x0 + w), y * w);
  return { w, h: hh, data: out };
}
function brushPreview(b, max = 140) {
  const k = Math.min(1, max / Math.max(b.w, b.h)), c = document.createElement('canvas');
  c.width = Math.max(1, Math.round(b.w * k)); c.height = Math.max(1, Math.round(b.h * k));
  const t = document.createElement('canvas'); t.width = b.w; t.height = b.h;
  const tx = t.getContext('2d'), im = tx.createImageData(b.w, b.h);
  for (let i = 0; i < b.data.length; i++) { const v = 255 - b.data[i]; im.data[i * 4] = im.data[i * 4 + 1] = im.data[i * 4 + 2] = v; im.data[i * 4 + 3] = 255; }
  tx.putImageData(im, 0, 0);
  const x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(t, 0, 0, c.width, c.height);
  return c;
}
const FONTS = [['Tajawal', 'Tajawal'], ['Cairo', 'Cairo'], ['Amiri', 'Amiri (نسخ)'], ['Reem Kufi', 'Reem Kufi (كوفي)'], ['Aref Ruqaa', 'Aref Ruqaa (رقعة)'], ['Arial', 'Arial'], ['Times New Roman', 'Times New Roman']];
function textCanvas(text, font, px) {
  const c = document.createElement('canvas'), x = c.getContext('2d');
  x.font = `${px}px "${font}"`;
  const lines = String(text).split('\n'), lw = Math.max(...lines.map(l => x.measureText(l).width));
  c.width = Math.ceil(lw + px * 0.6); c.height = Math.ceil(lines.length * px * 1.5 + px * 0.4);
  const y = c.getContext('2d'); y.fillStyle = '#fff'; y.fillRect(0, 0, c.width, c.height); y.fillStyle = '#000';
  y.font = `${px}px "${font}"`; y.textAlign = 'center'; y.textBaseline = 'middle'; y.direction = 'rtl';
  lines.forEach((l, i) => y.fillText(l, c.width / 2, px * 0.9 + i * px * 1.5));
  return c;
}

export function renderBrushes(root) {
  const items = [];
  const maxS = select([['2500', '2500 بكسل (الحد الأقصى)'], ['1500', '1500 بكسل'], ['1000', '1000 بكسل'], ['500', '500 بكسل']], '1500');
  const spacing = h('input', { class: 'input', type: 'number', min: 1, max: 999, value: 25 });
  const inv = h('input', { type: 'checkbox' });
  const blackPt = h('input', { type: 'range', min: 0, max: 200, value: 0 }), whitePt = h('input', { type: 'range', min: 55, max: 255, value: 235 });
  const list = h('div', { class: 'ps-list' });
  const btn = h('button', { class: 'btn', type: 'button', disabled: true }, ico('download', 18), 'تنزيل ملف الفُرَش (.abr)');
  const make = (it) => { const c = toCanvas(it.src, +maxS.value); it.brush = brushFrom(c, { invert: inv.checked, black: +blackPt.value, white: +whitePt.value }); };
  const paint = () => {
    list.innerHTML = '';
    items.forEach((it, i) => {
      list.append(h('div', { class: 'ps-item' },
        it.brush ? brushPreview(it.brush) : h('div', { class: 'muted' }, 'فارغة'),
        h('input', { class: 'input', value: it.name, oninput: (e) => { it.name = e.target.value; } }),
        h('small', { class: 'muted' }, it.brush ? h('bdi', { dir: 'ltr' }, `${it.brush.w} × ${it.brush.h}`) : ''),
        h('button', { type: 'button', class: 'btn ghost sm', title: 'حذف', onclick: () => { items.splice(i, 1); paint(); } }, ico('x', 16))));
    });
    btn.disabled = !items.some(x => x.brush);
  };
  const rebuild = () => { items.forEach(make); paint(); };
  for (const el of [maxS, inv, blackPt, whitePt]) el.onchange = rebuild;
  const dz = dropzone({ accept: 'image/*', multiple: true, label: 'اختر الصور', hint: 'PNG شفاف أو صورة بخلفية بيضاء: الأجزاء الداكنة هي التي ترسم', onFiles: async (files) => {
    for (const f of files) { try { const img = await loadImg(f); const it = { src: img, name: baseName(f.name).replace(/[_-]+/g, ' ') }; make(it); items.push(it); } catch (e) { toast(e.message, true); } }
    paint();
  } });
  // فرشاة من نص (توقيع، شعار مكتب، عبارة بالخط العربي)
  const txt = h('textarea', { class: 'input', rows: 2, placeholder: 'مثال: م. أحمد خالد' });
  const font = select(FONTS, 'Amiri'), fsize = h('input', { class: 'input', type: 'number', min: 40, max: 600, value: 220 });
  const addTxt = h('button', { type: 'button', class: 'btn ghost' }, ico('type', 18), 'إضافة فرشاة من النص');
  addTxt.onclick = async () => {
    const t = txt.value.trim(); if (!t) return toast('اكتب النص أولًا.', true);
    try { await document.fonts.load(`${+fsize.value}px "${font.value}"`, t); } catch { }
    const it = { src: textCanvas(t, font.value, +fsize.value), name: t.split('\n')[0].slice(0, 40) };
    make(it); items.push(it); paint();
  };
  btn.onclick = () => {
    const bs = items.filter(x => x.brush).map(x => ({ ...x.brush, name: x.name, spacing: +spacing.value || 25 }));
    if (!bs.length) return;
    download(abrFile(bs), 'ITQAN_Brushes.abr');
    toast('تم التنزيل. افتح الملف بالنقر المزدوج أو اسحبه إلى Photoshop.');
  };
  root.append(
    h('div', { class: 'panel' }, dz,
      h('div', { class: 'ps-opts' }, field('أقصى مقاس للفرشاة', maxS), field('المسافة بين الطبعات ٪', spacing),
        field('نقطة الأسود', blackPt, 'لزيادة كثافة الأجزاء الفاتحة'), field('نقطة الأبيض', whitePt, 'ما فوقها يصبح شفافًا'),
        h('label', { class: 'check' }, inv, ' عكس (الفاتح يرسم)'))),
    h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, ico('type', 20), ' فرشاة من نص أو توقيع'),
      h('div', { class: 'ps-opts' }, field('النص', txt), field('الخط', font), field('حجم الخط (بكسل)', fsize)), addTxt),
    list,
    h('div', { class: 'panel ps-actions' }, btn),
    howTo(['نزّل الملف ITQAN_Brushes.abr.', 'انقر الملف نقرًا مزدوجًا أو اسحبه داخل Photoshop، أو من لوحة Brushes اختر Import Brushes.',
      'الفُرَش تظهر في آخر لوحة Brushes، وتعمل مع أي لون تختاره.']));
}

/* ================================================================ أنماط الطبقات (Layer Styles) */
const NEW_FX = () => ({
  drop: { on: false, color: '#000000', opacity: 35, angle: 120, distance: 8, spread: 0, size: 20, mode: 'Mltp' },
  inner: { on: false, color: '#000000', opacity: 50, angle: 120, distance: 4, spread: 0, size: 8, mode: 'Mltp' },
  glow: { on: false, color: '#ffffbe', opacity: 75, spread: 0, size: 18, mode: 'Scrn' },
  bevel: { on: false, style: 'InrB', depth: 100, size: 6, soften: 0, angle: 120, altitude: 30, hiColor: '#ffffff', hiOpacity: 75, shColor: '#000000', shOpacity: 75 },
  stroke: { on: false, size: 3, pos: 'OutF', color: '#000000', opacity: 100 },
  color: { on: false, color: '#c0392b', opacity: 100, mode: 'Nrml' },
  grad: { on: false, c1: '#b8860b', c2: '#ffe08a', angle: 90, opacity: 100, mode: 'Nrml' },
});
const PRESETS = [
  ['ظل ناعم للصور', { drop: { on: true, opacity: 35, distance: 10, size: 28 } }],
  ['ظل حاد طويل', { drop: { on: true, opacity: 55, distance: 22, size: 4, angle: 135 } }],
  ['إطار أبيض للصور', { stroke: { on: true, size: 14, pos: 'InsF', color: '#ffffff' }, drop: { on: true, opacity: 30, distance: 6, size: 14 } }],
  ['عنوان ذهبي', { grad: { on: true, c1: '#9c6b12', c2: '#ffe08a', angle: 90 }, bevel: { on: true, depth: 150, size: 4, hiOpacity: 80, shOpacity: 55 }, drop: { on: true, opacity: 40, distance: 4, size: 8 } }],
  ['نقش بارز (حجر وخرسانة)', { bevel: { on: true, style: 'Embs', depth: 120, size: 5, soften: 1 } }],
  ['محفور', { inner: { on: true, opacity: 75, distance: 2, size: 3 }, drop: { on: true, color: '#ffffff', opacity: 60, distance: 1, size: 0, mode: 'Scrn' } }],
  ['زجاج', { color: { on: true, color: '#ffffff', opacity: 22 }, inner: { on: true, color: '#ffffff', opacity: 55, distance: 3, size: 6, mode: 'Scrn' }, stroke: { on: true, size: 1, pos: 'InsF', color: '#ffffff', opacity: 55 }, drop: { on: true, opacity: 20, distance: 6, size: 18 } }],
  ['توهج نيون', { color: { on: true, color: '#e0fbff' }, glow: { on: true, color: '#22d3ee', opacity: 90, size: 26, spread: 8 }, stroke: { on: true, size: 2, pos: 'OutF', color: '#22d3ee' } }],
  ['حدود خارجية للنص', { stroke: { on: true, size: 4, pos: 'OutF', color: '#1f2937' } }],
  ['لوحة عرض معمارية', { color: { on: true, color: '#f8fafc' }, stroke: { on: true, size: 1, pos: 'InsF', color: '#cbd5e1' }, drop: { on: true, opacity: 18, distance: 4, size: 16 } }],
];
const merge = (base, over) => { const o = JSON.parse(JSON.stringify(base)); for (const k in over) Object.assign(o[k], over[k]); return o; };
const hex = (c) => [parseInt(c.slice(1, 3), 16), parseInt(c.slice(3, 5), 16), parseInt(c.slice(5, 7), 16)];
const rgba = (c, a) => { const [r, g, b] = hex(c); return `rgba(${r},${g},${b},${(a / 100).toFixed(2)})`; };

// سكربت ExtendScript يضيف الأنماط إلى لوحة Styles في Photoshop
export function stylesJsx(styles) {
  const js = (v) => JSON.stringify(v);
  return `#target photoshop
// ITQAN Tools — Photoshop layer styles (${styles.length})
// Supported: Photoshop CS6 – 2026. Run: File > Scripts > Browse… then pick this file.
app.bringToFront();
(function () {
  var STYLES = ${js(styles)};
  function c(s) { return charIDToTypeID(s); }
  function s(x) { return stringIDToTypeID(x); }
  function rgb(hx) { var d = new ActionDescriptor(); d.putDouble(c('Rd  '), parseInt(hx.substr(1, 2), 16)); d.putDouble(c('Grn '), parseInt(hx.substr(3, 2), 16)); d.putDouble(c('Bl  '), parseInt(hx.substr(5, 2), 16)); return d; }
  function linear() { var d = new ActionDescriptor(); d.putString(c('Nm  '), 'Linear'); return d; }
  function pct(d, k, v) { d.putUnitDouble(c(k), c('#Prc'), v); }
  function px(d, k, v) { d.putUnitDouble(c(k), c('#Pxl'), v); }
  function ang(d, k, v) { d.putUnitDouble(c(k), c('#Ang'), v); }
  function mode(d, k, m) { d.putEnumerated(c(k), c('BlnM'), c(m)); }
  function shadow(o, inner) {
    var d = new ActionDescriptor();
    d.putBoolean(c('enab'), true); mode(d, 'Md  ', o.mode); d.putObject(c('Clr '), c('RGBC'), rgb(o.color)); pct(d, 'Opct', o.opacity);
    d.putBoolean(c('uglg'), false); ang(d, 'lagl', o.angle); px(d, 'Dstn', o.distance); pct(d, 'Ckmt', o.spread); px(d, 'blur', o.size);
    pct(d, 'Nose', 0); d.putBoolean(c('AntA'), false); d.putObject(c('TrnS'), c('ShpC'), linear());
    if (!inner) d.putBoolean(s('layerConceals'), true);
    return d;
  }
  function effects(st) {
    var fx = new ActionDescriptor(); pct(fx, 'Scl ', 100);
    if (st.drop.on) fx.putObject(c('DrSh'), c('DrSh'), shadow(st.drop, false));
    if (st.inner.on) fx.putObject(c('IrSh'), c('IrSh'), shadow(st.inner, true));
    if (st.glow.on) {
      var g = new ActionDescriptor(); g.putBoolean(c('enab'), true); mode(g, 'Md  ', st.glow.mode); g.putObject(c('Clr '), c('RGBC'), rgb(st.glow.color));
      pct(g, 'Opct', st.glow.opacity); g.putEnumerated(c('GlwT'), c('BETE'), c('SfBL')); pct(g, 'Ckmt', st.glow.spread); px(g, 'blur', st.glow.size);
      pct(g, 'Nose', 0); pct(g, 'ShdN', 0); g.putBoolean(c('AntA'), false); g.putObject(c('TrnS'), c('ShpC'), linear()); pct(g, 'Inpr', 50);
      fx.putObject(c('OrGl'), c('OrGl'), g);
    }
    if (st.bevel.on) {
      var b = new ActionDescriptor(), v = st.bevel; b.putBoolean(c('enab'), true);
      mode(b, 'hglM', 'Scrn'); b.putObject(c('hglC'), c('RGBC'), rgb(v.hiColor)); pct(b, 'hglO', v.hiOpacity);
      mode(b, 'sdwM', 'Mltp'); b.putObject(c('sdwC'), c('RGBC'), rgb(v.shColor)); pct(b, 'sdwO', v.shOpacity);
      b.putEnumerated(c('bvlT'), c('bvlT'), c('SfBL')); b.putEnumerated(c('bvlS'), c('BESl'), c(v.style));
      b.putBoolean(c('uglg'), false); ang(b, 'lagl', v.angle); ang(b, 'Lald', v.altitude); pct(b, 'srgR', v.depth); px(b, 'blur', v.size);
      b.putEnumerated(c('bvlD'), c('BESs'), c('In  ')); b.putObject(c('TrnS'), c('ShpC'), linear()); b.putBoolean(s('antialiasGloss'), false); px(b, 'Sftn', v.soften);
      b.putBoolean(s('useShape'), false); b.putBoolean(s('useTexture'), false);
      fx.putObject(c('ebbl'), c('ebbl'), b);
    }
    if (st.color.on) {
      var f = new ActionDescriptor(); f.putBoolean(c('enab'), true); mode(f, 'Md  ', st.color.mode); pct(f, 'Opct', st.color.opacity); f.putObject(c('Clr '), c('RGBC'), rgb(st.color.color));
      fx.putObject(c('SoFi'), c('SoFi'), f);
    }
    if (st.grad.on) {
      var gr = new ActionDescriptor(), gd = new ActionDescriptor(), cl = new ActionList(), tl = new ActionList(), i, cs = [st.grad.c1, st.grad.c2];
      gr.putBoolean(c('enab'), true); mode(gr, 'Md  ', st.grad.mode); pct(gr, 'Opct', st.grad.opacity);
      gd.putString(c('Nm  '), 'ITQAN'); gd.putEnumerated(c('GrdF'), c('GrdF'), c('CstS')); gd.putDouble(c('Intr'), 4096);
      for (i = 0; i < 2; i++) { var k = new ActionDescriptor(); k.putObject(c('Clr '), c('RGBC'), rgb(cs[i])); k.putEnumerated(c('Type'), c('Clry'), c('UsrS')); k.putInteger(c('Lctn'), i * 4096); k.putInteger(c('Mdpn'), 50); cl.putObject(c('Clrt'), k); }
      for (i = 0; i < 2; i++) { var t = new ActionDescriptor(); pct(t, 'Opct', 100); t.putInteger(c('Lctn'), i * 4096); t.putInteger(c('Mdpn'), 50); tl.putObject(c('TrnS'), t); }
      gd.putList(c('Clrs'), cl); gd.putList(c('Trns'), tl);
      gr.putObject(c('Grad'), c('Grdn'), gd); ang(gr, 'Angl', st.grad.angle); gr.putEnumerated(c('Type'), c('GrdT'), c('Lnr ')); gr.putBoolean(c('Rvrs'), false); gr.putBoolean(c('Algn'), true); pct(gr, 'Scl ', 100);
      var of = new ActionDescriptor(); pct(of, 'Hrzn', 0); pct(of, 'Vrtc', 0); gr.putObject(c('Ofst'), c('Pnt '), of);
      fx.putObject(c('GrFl'), c('GrFl'), gr);
    }
    if (st.stroke.on) {
      var k2 = new ActionDescriptor(); k2.putBoolean(c('enab'), true); k2.putEnumerated(c('Styl'), c('FStl'), c(st.stroke.pos)); k2.putEnumerated(c('PntT'), c('FrFl'), c('SClr'));
      mode(k2, 'Md  ', 'Nrml'); pct(k2, 'Opct', st.stroke.opacity); px(k2, 'Sz  ', st.stroke.size); k2.putObject(c('Clr '), c('RGBC'), rgb(st.stroke.color));
      fx.putObject(c('FrFX'), c('FrFX'), k2);
    }
    return fx;
  }
  var units = app.preferences.rulerUnits; app.preferences.rulerUnits = Units.PIXELS;
  var doc = app.documents.add(400, 400, 72, 'ITQAN styles', NewDocumentMode.RGB, DocumentFill.TRANSPARENT);
  var lay = doc.artLayers.add();
  doc.selection.select([[60, 60], [340, 60], [340, 340], [60, 340]]);
  var col = new SolidColor(); col.rgb.red = 128; col.rgb.green = 128; col.rgb.blue = 128; doc.selection.fill(col); doc.selection.deselect();
  var ok = 0, bad = [];
  for (var n = 0; n < STYLES.length; n++) {
    try {
      var ref = new ActionReference(); ref.putProperty(c('Prpr'), c('Lefx')); ref.putEnumerated(c('Lyr '), c('Ordn'), c('Trgt'));
      var d = new ActionDescriptor(); d.putReference(c('null'), ref); d.putObject(c('T   '), c('Lefx'), effects(STYLES[n].fx));
      executeAction(c('setd'), d, DialogModes.NO);
      var m = new ActionDescriptor(), r1 = new ActionReference(), r2 = new ActionReference();
      r1.putClass(s('styleClass')); m.putReference(c('null'), r1); m.putString(c('Nm  '), STYLES[n].name);
      r2.putEnumerated(c('Lyr '), c('Ordn'), c('Trgt')); m.putReference(c('Usng'), r2);
      m.putBoolean(s('blendOptions'), false); m.putBoolean(c('Lefx'), true);
      executeAction(c('Mk  '), m, DialogModes.NO);
      ok++;
    } catch (e) { bad.push(STYLES[n].name + ': ' + e.message); }
  }
  doc.close(SaveOptions.DONOTSAVECHANGES);
  app.preferences.rulerUnits = units;
  alert('ITQAN Tools\\n' + ok + ' style(s) were added to the Styles panel (Window > Styles).' + (bad.length ? '\\n\\nNot added:\\n' + bad.join('\\n') : ''));
})();
`;
}

function cssPreview(st, el, txt) {
  const sh = [], ins = [];
  const off = (o) => { const a = o.angle * Math.PI / 180; return [-Math.cos(a) * o.distance, Math.sin(a) * o.distance]; };
  if (st.drop.on) { const [x, y] = off(st.drop); sh.push(`${x.toFixed(1)}px ${y.toFixed(1)}px ${st.drop.size}px ${rgba(st.drop.color, st.drop.opacity)}`); }
  if (st.glow.on) sh.push(`0 0 ${st.glow.size}px ${Math.round(st.glow.size * st.glow.spread / 100)}px ${rgba(st.glow.color, st.glow.opacity)}`);
  if (st.stroke.on && st.stroke.pos !== 'InsF') sh.push(`0 0 0 ${st.stroke.size}px ${rgba(st.stroke.color, st.stroke.opacity)}`);
  if (st.stroke.on && st.stroke.pos === 'InsF') ins.push(`inset 0 0 0 ${st.stroke.size}px ${rgba(st.stroke.color, st.stroke.opacity)}`);
  if (st.inner.on) { const [x, y] = off(st.inner); ins.push(`inset ${x.toFixed(1)}px ${y.toFixed(1)}px ${st.inner.size}px ${rgba(st.inner.color, st.inner.opacity)}`); }
  if (st.bevel.on) { const s = Math.max(1, st.bevel.size / 2); ins.push(`inset ${s}px ${s}px ${st.bevel.size}px ${rgba(st.bevel.hiColor, st.bevel.hiOpacity * 0.8)}`, `inset -${s}px -${s}px ${st.bevel.size}px ${rgba(st.bevel.shColor, st.bevel.shOpacity * 0.6)}`); }
  el.style.boxShadow = [...ins, ...sh].join(', ') || 'none';
  let bg = '#8a8f98';
  if (st.color.on) bg = `linear-gradient(${rgba(st.color.color, st.color.opacity)}, ${rgba(st.color.color, st.color.opacity)}), #8a8f98`;
  if (st.grad.on) bg = `linear-gradient(${180 - st.grad.angle + 90}deg, ${rgba(st.grad.c1, st.grad.opacity)}, ${rgba(st.grad.c2, st.grad.opacity)}), #8a8f98`;
  el.style.background = bg;
  // النص
  const ts = [];
  if (st.drop.on) { const [x, y] = off(st.drop); ts.push(`${x.toFixed(1)}px ${y.toFixed(1)}px ${st.drop.size / 2}px ${rgba(st.drop.color, st.drop.opacity)}`); }
  if (st.glow.on) ts.push(`0 0 ${st.glow.size / 2}px ${rgba(st.glow.color, st.glow.opacity)}`, `0 0 ${st.glow.size}px ${rgba(st.glow.color, st.glow.opacity)}`);
  if (st.bevel.on) ts.push(`-1px -1px 0 ${rgba(st.bevel.hiColor, st.bevel.hiOpacity)}`, `1px 1px 0 ${rgba(st.bevel.shColor, st.bevel.shOpacity)}`);
  txt.style.textShadow = ts.join(', ') || 'none';
  txt.style.webkitTextStroke = st.stroke.on ? `${Math.min(st.stroke.size, 6)}px ${rgba(st.stroke.color, st.stroke.opacity)}` : '0';
  if (st.grad.on) { txt.style.background = `linear-gradient(${180 - st.grad.angle + 90}deg, ${st.grad.c1}, ${st.grad.c2})`; txt.style.webkitBackgroundClip = 'text'; txt.style.backgroundClip = 'text'; txt.style.color = 'transparent'; }
  else { txt.style.background = 'none'; txt.style.color = st.color.on ? st.color.color : '#8a8f98'; }
}

export function renderStyles(root) {
  const styles = PRESETS.map(([name, over]) => ({ name, on: true, fx: merge(NEW_FX(), over) }));
  let cur = 0;
  const list = h('div', { class: 'ps-styles' });
  const box = h('div', { class: 'ps-box' }), txt = h('div', { class: 'ps-txt' }, 'إتقان ITQAN');
  const editor = h('div', { class: 'ps-editor' });
  const btn = h('button', { class: 'btn', type: 'button' }, ico('download', 18), 'تنزيل السكربت (.jsx)');
  const num = (o, k, min, max, label, step = 1) => field(label, h('input', { class: 'input', type: 'number', min, max, step, value: o[k], oninput: (e) => { o[k] = +e.target.value; refresh(); } }));
  const col = (o, k, label) => field(label, h('input', { class: 'input', type: 'color', value: o[k], oninput: (e) => { o[k] = e.target.value; refresh(); } }));
  const sel = (o, k, opts, label) => { const s = select(opts, o[k]); s.onchange = () => { o[k] = s.value; refresh(); }; return field(label, s); };
  const sect = (o, title, ...fields) => {
    const cb = h('input', { type: 'checkbox', checked: o.on, onchange: (e) => { o.on = e.target.checked; refresh(); paintEd(); } });
    return h('details', { class: 'ps-fx', open: o.on }, h('summary', {}, h('label', { class: 'check', onclick: (e) => e.stopPropagation() }, cb, ' ' + title)), h('div', { class: 'ps-opts' }, ...fields));
  };
  const MODES = [['Nrml', 'عادي Normal'], ['Mltp', 'Multiply'], ['Scrn', 'Screen'], ['Ovrl', 'Overlay']];
  const paintEd = () => {
    const st = styles[cur]; editor.innerHTML = '';
    if (!st) return;
    const f = st.fx;
    editor.append(
      field('اسم النمط', h('input', { class: 'input', value: st.name, oninput: (e) => { st.name = e.target.value; paintList(); } })),
      sect(f.drop, 'ظل خارجي Drop Shadow', col(f.drop, 'color', 'اللون'), num(f.drop, 'opacity', 0, 100, 'الشفافية ٪'), num(f.drop, 'angle', -180, 180, 'الزاوية'), num(f.drop, 'distance', 0, 300, 'المسافة'), num(f.drop, 'spread', 0, 100, 'الانتشار ٪'), num(f.drop, 'size', 0, 250, 'الحجم'), sel(f.drop, 'mode', MODES, 'المزج')),
      sect(f.inner, 'ظل داخلي Inner Shadow', col(f.inner, 'color', 'اللون'), num(f.inner, 'opacity', 0, 100, 'الشفافية ٪'), num(f.inner, 'angle', -180, 180, 'الزاوية'), num(f.inner, 'distance', 0, 300, 'المسافة'), num(f.inner, 'size', 0, 250, 'الحجم'), sel(f.inner, 'mode', MODES, 'المزج')),
      sect(f.glow, 'توهج خارجي Outer Glow', col(f.glow, 'color', 'اللون'), num(f.glow, 'opacity', 0, 100, 'الشفافية ٪'), num(f.glow, 'spread', 0, 100, 'الانتشار ٪'), num(f.glow, 'size', 0, 250, 'الحجم'), sel(f.glow, 'mode', MODES, 'المزج')),
      sect(f.bevel, 'بروز ونقش Bevel & Emboss', sel(f.bevel, 'style', [['InrB', 'بروز داخلي'], ['OtrB', 'بروز خارجي'], ['Embs', 'نقش Emboss'], ['PlEb', 'نقش وسادي']], 'النوع'),
        num(f.bevel, 'depth', 1, 1000, 'العمق ٪'), num(f.bevel, 'size', 0, 250, 'الحجم'), num(f.bevel, 'soften', 0, 16, 'التنعيم'), num(f.bevel, 'angle', -180, 180, 'الزاوية'), num(f.bevel, 'altitude', 0, 90, 'الارتفاع'),
        num(f.bevel, 'hiOpacity', 0, 100, 'شفافية الإضاءة ٪'), num(f.bevel, 'shOpacity', 0, 100, 'شفافية الظل ٪')),
      sect(f.stroke, 'حدود Stroke', num(f.stroke, 'size', 1, 250, 'السُّمك'), sel(f.stroke, 'pos', [['OutF', 'خارج الحافة'], ['InsF', 'داخل الحافة'], ['CtrF', 'على الحافة']], 'الموضع'), col(f.stroke, 'color', 'اللون'), num(f.stroke, 'opacity', 0, 100, 'الشفافية ٪')),
      sect(f.color, 'تلوين Color Overlay', col(f.color, 'color', 'اللون'), num(f.color, 'opacity', 0, 100, 'الشفافية ٪'), sel(f.color, 'mode', MODES, 'المزج')),
      sect(f.grad, 'تدرّج Gradient Overlay', col(f.grad, 'c1', 'اللون الأول'), col(f.grad, 'c2', 'اللون الثاني'), num(f.grad, 'angle', -180, 180, 'الزاوية'), num(f.grad, 'opacity', 0, 100, 'الشفافية ٪'), sel(f.grad, 'mode', MODES, 'المزج')));
  };
  const paintList = () => {
    list.innerHTML = '';
    styles.forEach((st, i) => {
      const sw = h('div', { class: 'ps-sw' }); cssPreview(st.fx, sw, h('span'));
      list.append(h('div', { class: 'ps-style' + (i === cur ? ' on' : ''), onclick: () => { cur = i; paintList(); paintEd(); refresh(); } },
        h('input', { type: 'checkbox', checked: st.on, title: 'ضمن الملف', onclick: (e) => e.stopPropagation(), onchange: (e) => { st.on = e.target.checked; } }), sw, h('span', {}, st.name)));
    });
    list.append(h('button', { type: 'button', class: 'btn ghost sm', onclick: () => { styles.push({ name: 'نمط جديد ' + (styles.length + 1), on: true, fx: merge(NEW_FX(), { drop: { on: true } }) }); cur = styles.length - 1; paintList(); paintEd(); refresh(); } }, ico('plus', 16), 'نمط جديد'));
  };
  const refresh = () => { const st = styles[cur]; if (st) cssPreview(st.fx, box, txt); paintList(); };
  btn.onclick = () => {
    const out = styles.filter(s => s.on).map(s => ({ name: s.name || 'ITQAN', fx: s.fx }));
    if (!out.length) return toast('اختر نمطًا واحدًا على الأقل.', true);
    download(stylesJsx(out), 'ITQAN_Styles.jsx', 'text/plain');
    toast('تم التنزيل. شغّله من Photoshop: File ← Scripts ← Browse.');
  };
  root.append(
    h('div', { class: 'ps-st-wrap' },
      h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'الأنماط'), list),
      h('div', { class: 'panel' }, h('div', { class: 'ps-stage' }, box, txt), editor)),
    h('div', { class: 'panel ps-actions' }, btn,
      h('p', { class: 'muted', style: { margin: 0 } }, 'المعاينة هنا تقريبية؛ الشكل النهائي يظهر في Photoshop بدقة.')),
    howTo(['اختر الأنماط التي تريدها وعدّلها، ثم نزّل الملف ITQAN_Styles.jsx.', 'في Photoshop: File ← Scripts ← Browse… واختر الملف، فتُضاف الأنماط إلى لوحة Styles (Window ← Styles).',
      'لحفظها ملفًا دائمًا (.asl): حدّد الأنماط في لوحة Styles ثم من قائمة اللوحة اختر Export Selected Styles.']));
  paintList(); paintEd(); refresh();
}

function howTo(steps) {
  return h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'الاستخدام في Photoshop'), h('ol', { class: 'pg-list' }, ...steps.map(s => h('li', {}, s))),
    h('p', { class: 'compat-line', style: { marginTop: '8px' } }, h('b', {}, 'يعمل على: '), h('bdi', { dir: 'ltr' }, 'Photoshop CS6 – 2026'), ' — على ويندوز وماك'));
}
