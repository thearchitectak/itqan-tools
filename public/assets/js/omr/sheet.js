// ورقة التظليل: القالب (الافتراضي لمسار، أو قالب يرفعه المستخدم وتُكتشف دوائره)، ورسم التظليل والتصحيح عليه،
// وإخراجه صورة PNG وملف PDF وملف PowerPoint (كل دائرة مظللة شكل مستقل باسمه).
import { libs, loadScript } from '../ui.js';
import { AR, arNum, MASAR } from './exam.js';

export const FILL = '#1A1A2E';
const FONT = "'Cairo Variable', 'Cairo', 'Segoe UI', Tahoma, sans-serif";

/* القالب الافتراضي: ورقة A4 طولية (١٢٤٠×١٧٥٤ بكسل) بأقسام مسار من اليمين إلى اليسار: عمود الرقم على اليمين،
   ثم أ ← ب ← ج ← د باتجاه اليسار */
export function defaultTemplate(exam = MASAR) {
  const W = 1240, H = 1754, m = 54, top = 330, bottom = 80;
  const nSec = exam.sections.length, colW = (W - 2 * m) / nSec;
  const rows = Math.max(...exam.sections.map(([a, b]) => b - a + 1));
  const rowH = (H - top - bottom) / (rows + 1);
  const r = Math.min(15, rowH * 0.33, (colW - 60) / (exam.opts * 2.6));
  const step = Math.min(r * 2.7, (colW - 64) / exam.opts);
  const pos = [];
  exam.sections.forEach(([a, b], si) => {
    const x1 = W - m - si * colW; // الحافة اليمنى للقسم
    for (let q = a; q <= b; q++) {
      const y = top + rowH * (q - a + 1.5);
      pos[q - 1] = Array.from({ length: exam.opts }, (_, k) => [x1 - 58 - k * step - r, y]);
    }
  });
  return { id: 'default-' + exam.id, name: 'الورقة الافتراضية: ' + exam.name, W, H, r, pos, n: exam.n, opts: exam.opts, bg: null, exam, layout: { m, top, colW, rowH, step } };
}

// رسم الورقة الافتراضية (الخلفية بلا تظليل)
function drawDefault(ctx, T) {
  const { W, H, exam } = T, { m, top, colW, rowH } = T.layout;
  ctx.fillStyle = '#fff'; ctx.fillRect(0, 0, W, H);
  ctx.direction = 'rtl'; ctx.textBaseline = 'middle'; ctx.fillStyle = '#13233F';
  ctx.font = `700 40px ${FONT}`; ctx.textAlign = 'center'; ctx.fillText('ورقة الإجابة', W / 2, 78);
  ctx.font = `600 24px ${FONT}`; ctx.fillText(exam.name, W / 2, 126);
  ctx.textAlign = 'right'; ctx.font = `600 24px ${FONT}`;
  const field = (label, x, y, w) => { ctx.fillText(label, x, y); ctx.strokeStyle = '#8a94a6'; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.moveTo(x - ctx.measureText(label).width - 12, y + 16); ctx.lineTo(x - w, y + 16); ctx.stroke(); };
  field('اسم الطالب:', W - m, 196, 640); field('الرقم:', W - m - 700, 196, 420);
  field('المدرسة:', W - m, 250, 640); field('التاريخ:', W - m - 700, 250, 420);
  ctx.strokeStyle = '#0D3B7A'; ctx.lineWidth = 2; ctx.strokeRect(m, top - 20, W - 2 * m, H - top - 60);
  exam.sections.forEach(([a, b], si) => {
    const x1 = W - m - si * colW, x0 = x1 - colW;
    if (si) { ctx.strokeStyle = '#c7cfdc'; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.moveTo(x1, top - 20); ctx.lineTo(x1, H - 80); ctx.stroke(); }
    ctx.fillStyle = '#0D3B7A'; ctx.font = `700 21px ${FONT}`; ctx.textAlign = 'center';
    ctx.fillText(`القسم ${arNum(si + 1)} (${arNum(a)}–${arNum(b)})`, (x0 + x1) / 2, top + rowH * 0.15);
    ctx.font = `700 17px ${FONT}`; ctx.fillStyle = '#5b6475';
    T.pos[a - 1].forEach(([x], k) => ctx.fillText(AR[k], x, top + rowH * 0.85));
    for (let q = a; q <= b; q++) {
      const y = T.pos[q - 1][0][1];
      if ((q - a) % 2) { ctx.fillStyle = '#f3f6fb'; ctx.fillRect(x0 + 4, y - rowH / 2, colW - 8, rowH); }
      ctx.fillStyle = '#13233F'; ctx.font = `700 19px ${FONT}`; ctx.textAlign = 'right'; ctx.fillText(arNum(q), x1 - 12, y);
      T.pos[q - 1].forEach(([x, yy], k) => {
        ctx.beginPath(); ctx.arc(x, yy, T.r, 0, 2 * Math.PI); ctx.strokeStyle = '#4b5567'; ctx.lineWidth = 1.6; ctx.stroke();
        ctx.fillStyle = '#9aa3b2'; ctx.font = `600 ${Math.round(T.r * 1.05)}px ${FONT}`; ctx.textAlign = 'center'; ctx.fillText(AR[k], x, yy + 1);
      });
    }
  });
  ctx.fillStyle = '#5b6475'; ctx.font = `500 18px ${FONT}`; ctx.textAlign = 'center';
  ctx.fillText('ظلّل الدائرة تظليلًا كاملًا بالقلم الرصاص، وامسح الخطأ جيدًا.', W / 2, H - 46);
}

const imgCache = new Map();
async function imageOf(src) {
  if (imgCache.has(src)) return imgCache.get(src);
  const p = new Promise((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = () => rej(new Error('IMG')); i.src = src; });
  imgCache.set(src, p); return p;
}
async function fontsReady() { try { await document.fonts.load(`700 20px 'Cairo Variable'`); await document.fonts.ready; } catch { } }

// خلفية القالب (صورة)، بلا تظليل
export async function backgroundOf(T) {
  if (T.bg) return T.bg;
  if (!T._bg) {
    await fontsReady();
    const c = document.createElement('canvas'); c.width = T.W; c.height = T.H;
    drawDefault(c.getContext('2d'), T);
    T._bg = c.toDataURL('image/png');
  }
  return T._bg;
}

/* الورقة مرسومة: ans إجابات (‎-1 فارغ)؛ marks (اختياري) لكل سؤال {stu, key} لورقة التصحيح:
   الصحيح بإطار أخضر، وإجابة الطالب الخاطئة بإطار أحمر، والصحيحة التي لم يخترها بإطار أزرق */
export const MARK = { ok: '#1E8449', bad: '#C0392B', key: '#1F5AA6' };
export async function renderSheet(T, ans, { key = null, name = '' } = {}) {
  const c = document.createElement('canvas'); c.width = T.W; c.height = T.H;
  const x = c.getContext('2d');
  x.drawImage(await imageOf(await backgroundOf(T)), 0, 0, T.W, T.H);
  if (name && !T.bg) { await fontsReady(); x.direction = 'rtl'; x.textAlign = 'right'; x.textBaseline = 'middle'; x.fillStyle = FILL; x.font = `700 26px ${FONT}`; x.fillText(name, T.W - 54 - 150, 192); }
  for (const f of fills(T, ans)) { x.beginPath(); x.ellipse(f.x, f.y, f.rx, f.ry, 0, 0, 2 * Math.PI); x.fillStyle = FILL; x.fill(); }
  if (key) for (const fr of frames(T, ans, key)) { x.beginPath(); x.arc(fr.x, fr.y, fr.r, 0, 2 * Math.PI); x.strokeStyle = MARK[fr.kind]; x.lineWidth = Math.max(3, T.r * 0.28); x.stroke(); }
  return c;
}
// الدوائر المظللة: قطرها نحو ٨٥٪ من قطر الدائرة الأصلية
export function fills(T, ans) {
  const out = [];
  ans.forEach((a, i) => { const p = T.pos[i]?.[a]; if (a >= 0 && p) out.push({ q: i + 1, a, x: p[0], y: p[1], rx: T.r * 0.85, ry: T.r * 0.85 }); });
  return out;
}
export function frames(T, ans, key) {
  const out = [], rr = T.r * 1.32;
  key.forEach((k, i) => {
    if (k == null || k < 0 || !T.pos[i]) return;
    const a = ans[i];
    if (a === k) out.push({ q: i + 1, a, kind: 'ok', x: T.pos[i][a][0], y: T.pos[i][a][1], r: rr });
    else { if (a >= 0 && T.pos[i][a]) out.push({ q: i + 1, a, kind: 'bad', x: T.pos[i][a][0], y: T.pos[i][a][1], r: rr }); out.push({ q: i + 1, a: k, kind: 'key', x: T.pos[i][k][0], y: T.pos[i][k][1], r: rr }); }
  });
  return out;
}

export const blobOf = (c, type = 'image/png', q) => new Promise(res => c.toBlob(res, type, q));

// PDF بصفحة واحدة بحجم الورقة (عرض A4، والارتفاع بنسبة القالب)
export async function sheetPdf(canvases) {
  const { PDFDocument } = await libs.pdfLib();
  const doc = await PDFDocument.create();
  for (const c of canvases) {
    const png = await doc.embedJpg(new Uint8Array(await (await blobOf(c, 'image/jpeg', 0.92)).arrayBuffer()));
    const w = 595.28, hh = w * c.height / c.width, page = doc.addPage([w, hh]);
    page.drawImage(png, { x: 0, y: 0, width: w, height: hh });
  }
  return new Blob([await doc.save()], { type: 'application/pdf' });
}

/* PowerPoint: صورة القالب خلفية الشريحة، وكل دائرة مظللة شكل بيضاوي مستقل باسم «س٣٥ - ب»، وإطارات التصحيح
   أشكال أيضًا. sheets: [{ ans, key?, name? }] شريحة لكل ورقة */
export async function sheetPptx(T, sheets, title = 'ورقة التظليل') {
  const P = await libs.pptx(), pptx = new P();
  const wIn = 8.27, hIn = wIn * T.H / T.W, k = wIn / T.W;
  pptx.defineLayout({ name: 'SHEET', width: wIn, height: hIn }); pptx.layout = 'SHEET';
  pptx.rtlMode = true; pptx.title = title;
  const bg = await backgroundOf(T);
  for (const s of sheets) {
    const sl = pptx.addSlide();
    sl.background = { data: bg };
    if (s.name && !T.bg) sl.addText(s.name, { x: (T.W - 54 - 150 - 620) * k, y: (192 - 22) * k, w: 620 * k, h: 44 * k, fontFace: 'Simplified Arabic', bold: true, fontSize: 14, color: FILL.slice(1), align: 'right', rtlMode: true, objectName: 'اسم الطالب' });
    for (const f of fills(T, s.ans)) sl.addShape(pptx.ShapeType.ellipse, { x: (f.x - f.rx) * k, y: (f.y - f.ry) * k, w: 2 * f.rx * k, h: 2 * f.ry * k, fill: { color: FILL.slice(1) }, line: { color: FILL.slice(1), width: 0 }, objectName: `س${arNum(f.q)} - ${AR[f.a]}` });
    if (s.key) for (const fr of frames(T, s.ans, s.key)) sl.addShape(pptx.ShapeType.ellipse, { x: (fr.x - fr.r) * k, y: (fr.y - fr.r) * k, w: 2 * fr.r * k, h: 2 * fr.r * k, fill: { type: 'none' }, line: { color: MARK[fr.kind].slice(1), width: 2.2 }, objectName: `إطار س${arNum(fr.q)} - ${AR[fr.a]}` });
  }
  return pptx.write({ outputType: 'blob' });
}

/* قالب من ملف: تُكتشف دوائره بمحرك القراءة نفسه (دوائر متساوية الحجم تُجمع في أعمدة وصفوف)، ثم يؤكده المستخدم.
   canvas: صفحة القالب الفارغة. يرجع القالب بمواضع الدوائر بإحداثيات الصورة */
export async function templateFromCanvas(canvas, exam, name) {
  await loadScript('/assets/js/omr/engine.js');
  const c = canvas, d = c.getContext('2d').getImageData(0, 0, c.width, c.height);
  const res = window.OMR.gradeSheet(d.data, c.width, c.height, exam.opts, true, null);
  const s = c.width / res.img.w, pos = [];
  for (const q of res.questions) pos[q.q - 1] = q.pos.map(p => [p[0] * s, p[1] * s]);
  const n = res.questions.length;
  // صورة الخلفية بحجم معقول
  const k = Math.min(1, 1600 / c.width), bc = document.createElement('canvas'); bc.width = Math.round(c.width * k); bc.height = Math.round(c.height * k);
  bc.getContext('2d').drawImage(c, 0, 0, bc.width, bc.height);
  return {
    id: 'tpl-' + Date.now().toString(36), name: name || 'قالب مرفوع', W: bc.width, H: bc.height, r: res.r * s * k,
    pos: pos.map(o => o && o.map(([x, y]) => [x * k, y * k])), n, opts: exam.opts, bg: bc.toDataURL('image/jpeg', 0.9),
    exam: { ...exam, n }, detected: { rows: res.rows, groups: res.groups },
  };
}

// القوالب المحفوظة على هذا الجهاز (IndexedDB)
const DB = 'itq-grader', ST = 'templates';
function db() { return new Promise((res, rej) => { const r = indexedDB.open(DB, 1); r.onupgradeneeded = () => { const d = r.result; if (!d.objectStoreNames.contains(ST)) d.createObjectStore(ST, { keyPath: 'id' }); if (!d.objectStoreNames.contains('banks')) d.createObjectStore('banks', { keyPath: 'id' }); }; r.onsuccess = () => res(r.result); r.onerror = () => rej(r.error); }); }
export async function saveTemplate(T) { const d = await db(); const { _bg, ...t } = T; await new Promise((res, rej) => { const tx = d.transaction(ST, 'readwrite'); tx.objectStore(ST).put(t); tx.oncomplete = res; tx.onerror = () => rej(tx.error); }); }
export async function listTemplates() { try { const d = await db(); return await new Promise((res, rej) => { const q = d.transaction(ST).objectStore(ST).getAll(); q.onsuccess = () => res(q.result || []); q.onerror = () => rej(q.error); }); } catch { return []; } }
export async function deleteTemplate(id) { const d = await db(); await new Promise(res => { const tx = d.transaction(ST, 'readwrite'); tx.objectStore(ST).delete(id); tx.oncomplete = res; }); }

// بنوك الاختبارات (الأسئلة والشروح والصور المقتطعة) على هذا الجهاز
export async function saveBank(b) { const d = await db(); b.updated = Date.now(); await new Promise((res, rej) => { const tx = d.transaction('banks', 'readwrite'); tx.objectStore('banks').put(b); tx.oncomplete = res; tx.onerror = () => rej(tx.error); }); }
export async function listBanks() { try { const d = await db(); return await new Promise((res, rej) => { const q = d.transaction('banks').objectStore('banks').getAll(); q.onsuccess = () => res((q.result || []).sort((a, b) => (b.updated || 0) - (a.updated || 0))); q.onerror = () => rej(q.error); }); } catch { return []; } }
export async function deleteBank(id) { const d = await db(); await new Promise(res => { const tx = d.transaction('banks', 'readwrite'); tx.objectStore('banks').delete(id); tx.oncomplete = res; }); }
