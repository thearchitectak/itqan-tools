// صانع الخطوط — النواة: قائمة الحروف وأشكالها، وتحويل صورة الحرف إلى منحنيات، وبناء ملف الخط (OTF)
// مع جداول اتصال الحروف العربية (init / medi / fina) وربط لام ألف (rlig).
// لا تعتمد على الواجهة، فتعمل في المتصفح وفي Node للاختبار.

export const BOX = 256;            // مقاس صورة كل حرف (بكسل)
export const UPM = 1000;           // وحدات الخط
export const BASE_Y = 192;         // خط القاعدة داخل الصورة (75٪ من الأعلى)
export const SCALE = UPM / BOX;    // وحدة خط لكل بكسل
export const GUIDES = { asc: 40, cap: 64, x: 120, base: BASE_Y, desc: 240 };

/* ---------- الحروف ---------- */
// اتصال الحروف العربية: D = يتصل من الجهتين (4 أشكال)، R = من اليمين فقط (شكلان)، U = لا يتصل
const AR_D = 'بتثجحخسشصضطظعغفقكلمنهيئى';
const AR_R = 'اأإآدذرزوؤة';
const AR_U = 'ء';
const FORM_AR = { isol: 'منفرد', init: 'أول الكلمة', medi: 'وسط الكلمة', fina: 'آخر الكلمة' };
const TW = 'ـ';
const sample = (ch, form) => form === 'init' ? ch + TW : form === 'medi' ? TW + ch + TW : form === 'fina' ? TW + ch : ch;
const hex = (c) => c.codePointAt(0).toString(16).toUpperCase().padStart(4, '0');
const LAM_ALEFS = [['لا', 'ا'], ['لأ', 'أ'], ['لإ', 'إ'], ['لآ', 'آ']];

export const SETS = [
  { id: 'ar', label: 'الحروف العربية' },
  { id: 'arForms', label: 'أشكال الاتصال (أول ووسط وآخر الكلمة)' },
  { id: 'lamAlef', label: 'لام ألف (لا، لأ، لإ، لآ)' },
  { id: 'arDigits', label: 'الأرقام العربية ٠–٩' },
  { id: 'digits', label: 'الأرقام 0–9' },
  { id: 'upper', label: 'الحروف الإنجليزية الكبيرة A–Z' },
  { id: 'lower', label: 'الحروف الإنجليزية الصغيرة a–z' },
  { id: 'punct', label: 'علامات الترقيم' },
];

// قائمة الخانات المطلوب رسمها حسب المجموعات المختارة
export function glyphList(sets) {
  const on = new Set(sets), out = [];
  const add = (o) => out.push(o);
  if (on.has('ar')) {
    for (const ch of AR_D + AR_R + AR_U) add({ key: 'uni' + hex(ch), ch, form: 'isol', unicode: ch.codePointAt(0), join: AR_D.includes(ch) ? 'D' : AR_R.includes(ch) ? 'R' : 'U', label: ch, sub: FORM_AR.isol, sample: ch });
    if (on.has('arForms')) {
      for (const ch of AR_D) for (const f of ['init', 'medi', 'fina']) add({ key: 'uni' + hex(ch) + '.' + f, ch, form: f, base: 'uni' + hex(ch), label: sample(ch, f), sub: FORM_AR[f], sample: sample(ch, f), join: 'D' });
      for (const ch of AR_R) add({ key: 'uni' + hex(ch) + '.fina', ch, form: 'fina', base: 'uni' + hex(ch), label: sample(ch, 'fina'), sub: FORM_AR.fina, sample: sample(ch, 'fina'), join: 'R' });
    }
  }
  if (on.has('lamAlef')) for (const [lig, alef] of LAM_ALEFS) {
    add({ key: 'lam_' + hex(alef) + '.isol', lig: true, alef, form: 'isol', label: lig, sub: 'منفرد', sample: lig });
    add({ key: 'lam_' + hex(alef) + '.fina', lig: true, alef, form: 'fina', label: TW + lig, sub: 'متصل من اليمين', sample: TW + lig });
  }
  const simple = (chars, sub) => { for (const ch of chars) add({ key: 'uni' + hex(ch), ch, form: 'isol', unicode: ch.codePointAt(0), label: ch, sub, sample: ch }); };
  if (on.has('arDigits')) simple('٠١٢٣٤٥٦٧٨٩', 'رقم');
  if (on.has('digits')) simple('0123456789', 'رقم');
  if (on.has('upper')) simple('ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'حرف كبير');
  if (on.has('lower')) simple('abcdefghijklmnopqrstuvwxyz', 'حرف صغير');
  if (on.has('punct')) simple('.,،؛:؟?!-()"\'/', 'علامة');
  return out;
}

/* ---------- الصورة → قناع حبر ---------- */
// ink: Uint8Array بطول BOX*BOX (0 = ورق، 255 = حبر)
export function adjustWeight(ink, w, h, px) {
  if (!px) return ink;
  const r = Math.abs(px), grow = px > 0, out = new Uint8Array(ink.length);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    let v = grow ? 0 : 255;
    for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) {
      if (dx * dx + dy * dy > r * r + r) continue;
      const xx = x + dx, yy = y + dy;
      const s = xx < 0 || yy < 0 || xx >= w || yy >= h ? 0 : ink[yy * w + xx];
      v = grow ? Math.max(v, s) : Math.min(v, s);
    }
    out[y * w + x] = v;
  }
  return out;
}
export const inkCount = (ink) => { let n = 0; for (let i = 0; i < ink.length; i++) if (ink[i] > 127) n++; return n; };

/* ---------- تتبع الحواف (Marching squares) ---------- */
// يعيد حلقات مغلقة بإحداثيات الصورة (بكسل، y للأسفل)
export function trace(ink, w, h, thr = 128) {
  const W = w + 2, H = h + 2, v = new Float32Array(W * H);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) v[(y + 1) * W + x + 1] = ink[y * w + x];
  const at = (x, y) => v[y * W + x];
  const segs = new Map();                      // مفتاح حافة البداية → {to, p}
  // نقطة القطع على حافة بين ركنين
  const cut = (x1, y1, x2, y2) => { const a = at(x1, y1), b = at(x2, y2), t = (thr - a) / (b - a); return [x1 + (x2 - x1) * t - 1, y1 + (y2 - y1) * t - 1]; };
  for (let y = 0; y < H - 1; y++) for (let x = 0; x < W - 1; x++) {
    const tl = at(x, y) >= thr, tr = at(x + 1, y) >= thr, br = at(x + 1, y + 1) >= thr, bl = at(x, y + 1) >= thr;
    const code = (tl ? 8 : 0) | (tr ? 4 : 0) | (br ? 2 : 0) | (bl ? 1 : 0);
    if (code === 0 || code === 15) continue;
    const E = {
      T: { id: 'h' + x + '_' + y, p: () => cut(x, y, x + 1, y), on: tl !== tr },
      R: { id: 'v' + (x + 1) + '_' + y, p: () => cut(x + 1, y, x + 1, y + 1), on: tr !== br },
      B: { id: 'h' + x + '_' + (y + 1), p: () => cut(x, y + 1, x + 1, y + 1), on: bl !== br },
      L: { id: 'v' + x + '_' + y, p: () => cut(x, y, x, y + 1), on: tl !== bl },
    };
    const C = { tl: [x - 1, y - 1, tl], tr: [x, y - 1, tr], br: [x, y, br], bl: [x - 1, y, bl] };
    const shared = { TR: 'tr', RT: 'tr', BL: 'bl', LB: 'bl', TL: 'tl', LT: 'tl', BR: 'br', RB: 'br' };
    let pairs;
    if (code === 5 || code === 10) {
      const center = (at(x, y) + at(x + 1, y) + at(x + 1, y + 1) + at(x, y + 1)) / 4 >= thr;
      // مركز الخلية حبر: القطعتان تعزلان الركنين الفارغين، وإلا تعزلان ركني الحبر
      const pTR = [['T', 'R'], ['B', 'L']], pTL = [['T', 'L'], ['B', 'R']];
      const trInk = C.tr[2];
      pairs = (center ? !trInk : trInk) ? pTR : pTL;
    } else pairs = [Object.keys(E).filter(k => E[k].on)];
    // الاتجاه يُحسب من منتصفات الأضلاع (شكليًا) حتى لا يلتبس إذا وقعت نقطة القطع على الركن نفسه
    const MID = { T: [0.5, 0], R: [1, 0.5], B: [0.5, 1], L: [0, 0.5] }, UC = { tl: [0, 0], tr: [1, 0], br: [1, 1], bl: [0, 1] };
    for (const [a, b] of pairs) {
      const pa = E[a].p(), pb = E[b].p();
      // نقطة مرجعية في جهة الحبر
      let rk, refInk;
      const sc = shared[a + b];
      if (sc) { rk = sc; refInk = C[sc][2]; } else { rk = Object.keys(C).find(k => C[k][2]); refInk = true; }
      const ma = MID[a], mb = MID[b], ref = UC[rk];
      const cr = (mb[0] - ma[0]) * (ref[1] - ma[1]) - (mb[1] - ma[1]) * (ref[0] - ma[0]);
      const left = cr < 0;                     // y للأسفل: الإشارة السالبة = يسار الاتجاه
      if (left === refInk) segs.set(E[a].id, { to: E[b].id, p: pa });
      else segs.set(E[b].id, { to: E[a].id, p: pb });
    }
  }
  const loops = [];
  for (const start of [...segs.keys()]) {
    if (!segs.has(start)) continue;
    const pts = [];
    let k = start, guard = 0;
    while (segs.has(k) && guard++ < 1e6) { const s = segs.get(k); segs.delete(k); pts.push(s.p); k = s.to; }
    if (pts.length >= 3) loops.push(pts);
  }
  return loops;
}

/* ---------- تبسيط وتنعيم ---------- */
function rdp(pts, eps) {
  if (pts.length < 4) return pts;
  const keep = new Uint8Array(pts.length); keep[0] = keep[pts.length - 1] = 1;
  const stack = [[0, pts.length - 1]];
  while (stack.length) {
    const [a, b] = stack.pop(); let md = 0, mi = -1;
    const [x1, y1] = pts[a], [x2, y2] = pts[b], dx = x2 - x1, dy = y2 - y1, L = Math.hypot(dx, dy) || 1e-9;
    for (let i = a + 1; i < b; i++) { const d = Math.abs(dy * pts[i][0] - dx * pts[i][1] + x2 * y1 - y2 * x1) / L; if (d > md) { md = d; mi = i; } }
    if (md > eps && mi > 0) { keep[mi] = 1; stack.push([a, mi], [mi, b]); }
  }
  return pts.filter((_, i) => keep[i]);
}
export function simplifyLoop(loop, eps) {
  if (loop.length < 8) return loop;
  // نقسم الحلقة عند أبعد نقطتين ثم نبسّط كل نصف
  let far = 0, fd = 0; for (let i = 1; i < loop.length; i++) { const d = (loop[i][0] - loop[0][0]) ** 2 + (loop[i][1] - loop[0][1]) ** 2; if (d > fd) { fd = d; far = i; } }
  const a = rdp(loop.slice(0, far + 1), eps), b = rdp(loop.slice(far).concat([loop[0]]), eps);
  return a.slice(0, -1).concat(b.slice(0, -1));
}
const area = (p) => { let s = 0; for (let i = 0; i < p.length; i++) { const a = p[i], b = p[(i + 1) % p.length]; s += a[0] * b[1] - b[0] * a[1]; } return s / 2; };
function inside(pt, poly) {
  let c = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const [xi, yi] = poly[i], [xj, yj] = poly[j];
    if (((yi > pt[1]) !== (yj > pt[1])) && pt[0] < (xj - xi) * (pt[1] - yi) / (yj - yi) + xi) c = !c;
  }
  return c;
}

/* ---------- بناء الحرف ---------- */
// يحوّل حلقات الصورة إلى حلقات بوحدات الخط (y للأعلى) بالاتجاه الصحيح لخطوط CFF:
// الحدود الخارجية عكس عقارب الساعة والفتحات مع عقارب الساعة
export function inkToContours(ink, { smooth = 1.2, weight = 0 } = {}) {
  const m = adjustWeight(ink, BOX, BOX, weight);
  let loops = trace(m, BOX, BOX).map(l => simplifyLoop(l, smooth)).filter(l => l.length >= 3 && Math.abs(area(l)) > 2);
  loops = loops.map(l => l.map(([x, y]) => [x * SCALE, (BASE_Y - y) * SCALE]));
  return loops.map((l, i) => {
    let depth = 0; for (let j = 0; j < loops.length; j++) if (j !== i && inside(l[0], loops[j])) depth++;
    const ccw = area(l) > 0, wantCcw = depth % 2 === 0;
    return ccw === wantCcw ? l : l.slice().reverse();
  });
}
// سماكة الجرة التقريبية (لوصلات الحروف التلقائية): وسيط أطوال المقاطع الأفقية
export function strokeWidth(ink) {
  const runs = [];
  for (let y = 0; y < BOX; y += 2) { let r = 0; for (let x = 0; x < BOX; x++) { if (ink[y * BOX + x] > 127) r++; else if (r) { runs.push(r); r = 0; } } if (r) runs.push(r); }
  if (!runs.length) return 40;
  runs.sort((a, b) => a - b);
  return Math.max(20, Math.min(160, runs[Math.floor(runs.length / 2)] * SCALE));
}
function bounds(contours) {
  let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
  for (const c of contours) for (const [x, y] of c) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
  return { x0, y0, x1, y1 };
}
// منحنيات تربيعية عبر منتصفات الأضلاع، مع الإبقاء على الزوايا الحادة
function toPath(opentype, contours, dx) {
  const p = new opentype.Path();
  for (const c0 of contours) {
    const c = c0.map(([x, y]) => [Math.round((x + dx) * 10) / 10, Math.round(y * 10) / 10]), n = c.length;
    if (n < 3) continue;
    const mid = (a, b) => [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2];
    const sharp = (i) => {
      const a = c[(i - 1 + n) % n], b = c[i], d = c[(i + 1) % n];
      const v1 = [a[0] - b[0], a[1] - b[1]], v2 = [d[0] - b[0], d[1] - b[1]];
      const cos = (v1[0] * v2[0] + v1[1] * v2[1]) / ((Math.hypot(...v1) * Math.hypot(...v2)) || 1);
      return cos > -0.35;                           // زاوية أصغر من نحو 110 درجات
    };
    const m0 = mid(c[n - 1], c[0]);
    p.moveTo(m0[0], m0[1]);
    for (let i = 0; i < n; i++) {
      const cur = c[i], nx = mid(cur, c[(i + 1) % n]);
      if (sharp(i)) { p.lineTo(cur[0], cur[1]); p.lineTo(nx[0], nx[1]); }
      else p.quadraticCurveTo(cur[0], cur[1], nx[0], nx[1]);
    }
    p.close();
  }
  return p;
}
const rect = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];   // عكس عقارب الساعة

/* ---------- بناء الخط ---------- */
// glyphs: { key: ink } — opts: { family, style, spacing, weight, smooth, autoForms, designer }
export function buildFont(opentype, list, inks, opts = {}) {
  const sp = opts.spacing ?? 50, made = {}, glyphs = [];
  glyphs.push(new opentype.Glyph({ name: '.notdef', unicode: 0, advanceWidth: 500, path: new opentype.Path() }));
  glyphs.push(new opentype.Glyph({ name: 'space', unicode: 32, advanceWidth: opts.space || 280, path: new opentype.Path() }));
  const byKey = Object.fromEntries(list.map(g => [g.key, g]));
  const joinL = (f) => f === 'init' || f === 'medi';     // يتصل بالحرف التالي (يسار الحرف)
  const joinR = (f) => f === 'medi' || f === 'fina';     // يتصل بالحرف السابق (يمين الحرف)
  const shapes = {};                                     // key → {contours, stroke}
  const getShape = (key) => {
    if (shapes[key] !== undefined) return shapes[key];
    const ink = inks[key];
    if (!ink || inkCount(ink) < 12) return (shapes[key] = null);
    return (shapes[key] = { contours: inkToContours(ink, opts), stroke: strokeWidth(ink) });
  };
  const addGlyph = (g, shape, auto) => {
    let contours = shape.contours.slice();
    let b = bounds(contours);
    if (auto) {                                          // وصلة أفقية على خط القاعدة للأشكال المصنوعة تلقائيًا
      const t = shape.stroke, c = 70;
      if (joinL(g.form)) contours.push(rect(b.x0 - c, 0, b.x0 + t * 0.6, t));
      if (joinR(g.form)) contours.push(rect(b.x1 - t * 0.6, 0, b.x1 + c, t));
      b = bounds(contours);
    }
    const lsb = joinL(g.form) ? 0 : sp, rsb = joinR(g.form) ? 0 : sp;
    const glyph = new opentype.Glyph({ name: g.key, unicode: g.form === 'isol' && g.unicode ? g.unicode : undefined, advanceWidth: Math.round(b.x1 - b.x0 + lsb + rsb), path: toPath(opentype, contours, lsb - b.x0) });
    made[g.key] = glyphs.length; glyphs.push(glyph);
  };
  for (const g of list) {
    const s = getShape(g.key);
    if (s) addGlyph(g, s, false);
    else if (g.base && opts.autoForms !== false) {       // شكل غير مرسوم: من الشكل المنفرد مع وصلة
      const bs = getShape(g.base);
      if (bs) addGlyph(g, bs, true);
    }
  }
  // التطويل (ـ)
  if (list.some(g => g.form !== 'isol' || g.join)) {
    const t = Math.round(Object.values(shapes).find(Boolean)?.stroke || 60);
    const p = new opentype.Path(); p.moveTo(0, 0); p.lineTo(200, 0); p.lineTo(200, t); p.lineTo(0, t); p.close();
    made.tatweel = glyphs.length; glyphs.push(new opentype.Glyph({ name: 'uni0640', unicode: 0x640, advanceWidth: 200, path: p }));
  }
  const font = new opentype.Font({
    familyName: (opts.family || 'ITQAN Handwriting').replace(/[^\x20-\x7e]/g, '').trim() || 'ITQAN Handwriting',
    styleName: opts.style || 'Regular', unitsPerEm: UPM, ascender: 900, descender: -300,
    designer: opts.designer || 'ITQAN Tools', manufacturer: 'ITQAN Tools — itqan-tools.pages.dev', version: '1.000',
    glyphs,
  });
  // جداول الاتصال: تُضاف الخصائص بترتيب أبجدي (fina ثم init ثم medi ثم rlig)
  const subs = { fina: [], init: [], medi: [] };
  for (const g of list) if (g.base && made[g.key] && made[g.base]) subs[g.form].push({ sub: made[g.base], by: made[g.key] });
  for (const f of ['fina', 'init', 'medi']) for (const s of subs[f]) font.substitution.addSingle(f, s, 'arab');
  // لام ألف: لام (أول) + ألف (آخر) ← لا منفردة، ولام (وسط) + ألف (آخر) ← لا متصلة
  const lam = 'uni0644';
  for (const g of list) if (g.lig && made[g.key]) {
    const alef = 'uni' + hex(g.alef), alefF = made[alef + '.fina'], lamF = made[lam + (g.form === 'isol' ? '.init' : '.medi')];
    if (alefF && lamF) font.substitution.addLigature('rlig', { sub: [lamF, alefF], by: made[g.key] }, 'arab');
  }
  return { font, count: glyphs.length - 2, missing: list.filter(g => !made[g.key]).map(g => g.key) };
}
