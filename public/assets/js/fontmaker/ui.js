// صانع الخطوط — الواجهة: شبكة الحروف، لوحة الرسم، قالب الطباعة وقراءة الصفحات الممسوحة، والمعاينة والتنزيل.
import { h, ico, toast, download, field, select, libs } from '../ui.js';
import { BOX, GUIDES, SETS, glyphList, buildFont, inkCount } from './core.js';

let OT = null;
const opentype = async () => OT || (OT = (await import('/vendor/opentype.module.js')).default);

/* ---------- حفظ العمل في المتصفح (IndexedDB) ---------- */
const DB = 'itqan-fontmaker', ST = 'p';
const idb = () => new Promise((res, rej) => { const r = indexedDB.open(DB, 1); r.onupgradeneeded = () => r.result.createObjectStore(ST); r.onsuccess = () => res(r.result); r.onerror = () => rej(r.error); });
async function dbGet(k) { try { const d = await idb(); return await new Promise((res) => { const r = d.transaction(ST).objectStore(ST).get(k); r.onsuccess = () => res(r.result); r.onerror = () => res(null); }); } catch { return null; } }
async function dbSet(k, v) { try { const d = await idb(); await new Promise((res) => { const t = d.transaction(ST, 'readwrite'); t.objectStore(ST).put(v, k); t.oncomplete = res; t.onerror = res; }); } catch { } }

/* ---------- تحويلات الصور ---------- */
const mk = (w, hh) => { const c = document.createElement('canvas'); c.width = w; c.height = hh; return c; };
// لوحة شفافة بالحبر الأسود ← مصفوفة حبر BOX×BOX
function canvasToInk(c) {
  const s = c.width === BOX ? c : (() => { const t = mk(BOX, BOX); const x = t.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(c, 0, 0, BOX, BOX); return t; })();
  const d = s.getContext('2d', { willReadFrequently: true }).getImageData(0, 0, BOX, BOX).data, ink = new Uint8Array(BOX * BOX);
  for (let i = 0; i < ink.length; i++) { const a = d[i * 4 + 3] / 255, l = (d[i * 4] + d[i * 4 + 1] + d[i * 4 + 2]) / 3; ink[i] = Math.round(a * (255 - l)); }
  return ink;
}
function inkToCanvas(ink, color = '#111') {
  const c = mk(BOX, BOX), x = c.getContext('2d'), im = x.createImageData(BOX, BOX);
  const [r, g, b] = [parseInt(color.slice(1, 3), 16), parseInt(color.slice(3, 5), 16), parseInt(color.slice(5, 7), 16)];
  for (let i = 0; i < ink.length; i++) { im.data[i * 4] = r; im.data[i * 4 + 1] = g; im.data[i * 4 + 2] = b; im.data[i * 4 + 3] = ink[i]; }
  x.putImageData(im, 0, 0);
  return c;
}
// أي صورة (توقيع، حرف مكتوب) ← حبر داخل المربع: الداكن حبر، تتوسط بين خط الحروف العلوي وخط القاعدة
function imageToInk(img) {
  const w0 = img.naturalWidth || img.width, h0 = img.naturalHeight || img.height;
  const t = mk(w0, h0), tx = t.getContext('2d', { willReadFrequently: true }); tx.fillStyle = '#fff'; tx.fillRect(0, 0, w0, h0); tx.drawImage(img, 0, 0);
  const d = tx.getImageData(0, 0, w0, h0).data;
  let x0 = w0, y0 = h0, x1 = -1, y1 = -1;
  const v = new Uint8Array(w0 * h0);
  for (let i = 0; i < v.length; i++) { const l = 0.299 * d[i * 4] + 0.587 * d[i * 4 + 1] + 0.114 * d[i * 4 + 2]; v[i] = l < 150 ? Math.min(255, (200 - l) * 1.6) : 0; if (v[i] > 60) { const x = i % w0, y = (i / w0) | 0; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; } }
  if (x1 < 0) return null;
  const bw = x1 - x0 + 1, bh = y1 - y0 + 1, room = GUIDES.base - GUIDES.cap, k = Math.min((BOX - 24) / bw, room / bh);
  const c = mk(BOX, BOX), cx = c.getContext('2d'), sw = bw * k, sh = bh * k;
  const src = mk(bw, bh), sx = src.getContext('2d'), im = sx.createImageData(bw, bh);
  for (let y = 0; y < bh; y++) for (let x = 0; x < bw; x++) { const a = v[(y + y0) * w0 + x + x0], p = (y * bw + x) * 4; im.data[p + 3] = a; }
  sx.putImageData(im, 0, 0);
  cx.imageSmoothingQuality = 'high'; cx.drawImage(src, (BOX - sw) / 2, GUIDES.base - sh, sw, sh);
  return canvasToInk(c);
}
const loadImage = (file) => new Promise((res, rej) => { const u = URL.createObjectURL(file), im = new Image(); im.onload = () => res(im); im.onerror = () => rej(new Error('تعذّر فتح الصورة.')); im.src = u; });
const inkToPng = (ink) => inkToCanvas(ink).toDataURL('image/png');
const pngToInk = (url) => new Promise((res) => { const im = new Image(); im.onload = () => { const c = mk(BOX, BOX); c.getContext('2d').drawImage(im, 0, 0, BOX, BOX); res(canvasToInk(c)); }; im.onerror = () => res(null); im.src = url; });

/* ---------- قالب الطباعة ---------- */
const PAGE = { w: 1240, h: 1754, cols: 6, rows: 8, gx0: 90, gy0: 200, gx1: 1150, gy1: 1650, mk: 50 };
const MARKS = [[40, 40], [1150, 40], [1150, 1664], [40, 1664]];          // الزاوية العليا اليسرى لكل علامة
const markCenter = (i) => [MARKS[i][0] + PAGE.mk / 2, MARKS[i][1] + PAGE.mk / 2];
function cellRect(i) {
  const cw = (PAGE.gx1 - PAGE.gx0) / PAGE.cols, ch = (PAGE.gy1 - PAGE.gy0) / PAGE.rows;
  const r = Math.floor(i / PAGE.cols), c = PAGE.cols - 1 - (i % PAGE.cols);                 // من اليمين إلى اليسار
  const x = PAGE.gx0 + c * cw, y = PAGE.gy0 + r * ch, s = Math.min(cw - 18, ch - 42);
  return { x, y, cw, ch, bx: x + (cw - s) / 2, by: y + 34, s };
}
const PER = PAGE.cols * PAGE.rows;
function templatePage(list, page, pages, fontName) {
  const c = mk(PAGE.w, PAGE.h), x = c.getContext('2d');
  x.fillStyle = '#fff'; x.fillRect(0, 0, PAGE.w, PAGE.h);
  x.fillStyle = '#000'; for (const [mx, my] of MARKS) x.fillRect(mx, my, PAGE.mk, PAGE.mk);
  x.direction = 'rtl'; x.textAlign = 'center'; x.fillStyle = '#111';
  x.font = 'bold 30px Tajawal, Cairo, Arial'; x.fillText(`قالب الخط «${fontName}» — صفحة ${page + 1} من ${pages}`, PAGE.w / 2, 80);
  x.font = '20px Tajawal, Cairo, Arial'; x.fillStyle = '#444';
  x.fillText('اكتب كل حرف داخل مربعه بقلم أسود عريض، وضع أسفل الحرف على الخط الأزرق. لا تكتب على العلامات السوداء في الأركان.', PAGE.w / 2, 120);
  x.fillText('امسح الصفحة ضوئيًا أو صوّرها من الأعلى في إضاءة جيدة، ثم ارفعها في صانع الخطوط.', PAGE.w / 2, 150);
  list.slice(page * PER, page * PER + PER).forEach((g, i) => {
    const r = cellRect(i), k = r.s / BOX;
    x.fillStyle = '#111'; x.font = '24px Amiri, Tajawal, Arial'; x.fillText(g.label, r.x + r.cw / 2 + 30, r.y + 24);
    x.fillStyle = '#777'; x.font = '15px Tajawal, Arial'; x.fillText(g.sub || '', r.x + r.cw / 2 - 30, r.y + 24);
    x.strokeStyle = '#c9c9c9'; x.lineWidth = 2; x.strokeRect(r.bx, r.by, r.s, r.s);
    for (const [gy, col, dash] of [[GUIDES.cap, '#e3e3e3', [4, 6]], [GUIDES.x, '#e9e9e9', [2, 6]], [GUIDES.base, '#9cc2ff', []], [GUIDES.desc, '#e3e3e3', [4, 6]]]) {
      x.strokeStyle = col; x.setLineDash(dash); x.lineWidth = gy === GUIDES.base ? 2 : 1; x.beginPath(); x.moveTo(r.bx + 3, r.by + gy * k); x.lineTo(r.bx + r.s - 3, r.by + gy * k); x.stroke();
    }
    x.setLineDash([]);
  });
  return c;
}
async function templatePdf(list, fontName) {
  const pages = Math.ceil(list.length / PER);
  const { PDFDocument } = await libs.pdfLib();
  const pdf = await PDFDocument.create();
  for (let p = 0; p < pages; p++) {
    const png = await new Promise(r => templatePage(list, p, pages, fontName).toBlob(b => b.arrayBuffer().then(r), 'image/png'));
    const img = await pdf.embedPng(png), pg = pdf.addPage([595.28, 841.89]);
    pg.drawImage(img, { x: 0, y: 0, width: 595.28, height: 841.89 });
  }
  return pdf.save();
}

/* ---------- قراءة الصفحة الممسوحة ---------- */
function solveHomography(src, dst) {
  // dst = H·src ، ثمانية مجاهيل
  const A = [], B = [];
  for (let i = 0; i < 4; i++) {
    const [x, y] = src[i], [u, v] = dst[i];
    A.push([x, y, 1, 0, 0, 0, -u * x, -u * y]); B.push(u);
    A.push([0, 0, 0, x, y, 1, -v * x, -v * y]); B.push(v);
  }
  for (let c = 0; c < 8; c++) {
    let p = c; for (let r = c + 1; r < 8; r++) if (Math.abs(A[r][c]) > Math.abs(A[p][c])) p = r;
    [A[c], A[p]] = [A[p], A[c]]; [B[c], B[p]] = [B[p], B[c]];
    for (let r = 0; r < 8; r++) if (r !== c) { const f = A[r][c] / A[c][c]; for (let k = c; k < 8; k++) A[r][k] -= f * A[c][k]; B[r] -= f * B[c]; }
  }
  const hh = B.map((b, i) => b / A[i][i]);
  return (x, y) => { const w = hh[6] * x + hh[7] * y + 1; return [(hh[0] * x + hh[1] * y + hh[2]) / w, (hh[3] * x + hh[4] * y + hh[5]) / w]; };
}
function findMarkers(gray, W, H) {
  // عتبة أوتسو، ثم أكبر مساحة داكنة مربعة قرب كل ركن
  const hist = new Array(256).fill(0); for (const v of gray) hist[v]++;
  let sum = 0; for (let i = 0; i < 256; i++) sum += i * hist[i];
  let sB = 0, wB = 0, best = 0, thr = 100;
  for (let i = 0; i < 256; i++) { wB += hist[i]; if (!wB) continue; const wF = gray.length - wB; if (!wF) break; sB += i * hist[i]; const mB = sB / wB, mF = (sum - sB) / wF, b = wB * wF * (mB - mF) ** 2; if (b > best) { best = b; thr = i; } }
  const lab = new Int32Array(W * H), comps = [];
  for (let s = 0; s < W * H; s++) {
    if (lab[s] || gray[s] > thr) continue;
    const id = comps.length + 1, st = [s]; lab[s] = id;
    let n = 0, sx = 0, sy = 0, x0 = W, y0 = H, x1 = 0, y1 = 0;
    while (st.length) {
      const p = st.pop(), x = p % W, y = (p / W) | 0; n++; sx += x; sy += y;
      if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
      for (const q of [p - 1, p + 1, p - W, p + W]) if (q >= 0 && q < W * H && !lab[q] && gray[q] <= thr && Math.abs((q % W) - x) <= 1) { lab[q] = id; st.push(q); }
    }
    comps.push({ n, cx: sx / n, cy: sy / n, w: x1 - x0 + 1, h: y1 - y0 + 1 });
  }
  const minS = W * 0.018, maxS = W * 0.09;
  const ok = comps.filter(c => c.w >= minS && c.h >= minS && c.w <= maxS && c.h <= maxS && c.w / c.h > 0.6 && c.w / c.h < 1.6 && c.n / (c.w * c.h) > 0.6);
  const corners = [[0, 0], [W, 0], [W, H], [0, H]];
  return corners.map(([X, Y]) => { let b = null, bd = 1e18; for (const c of ok) { const d = (c.cx - X) ** 2 + (c.cy - Y) ** 2; if (d < bd) { bd = d; b = c; } } return b && Math.sqrt(bd) < Math.hypot(W, H) * 0.3 ? [b.cx, b.cy] : null; });
}
// يحذف بقايا خطوط القالب: خطوط أفقية أو رأسية رفيعة تمتد على أغلب عرض المربع
function removeRuledLines(ink) {
  const N = BOX, lineRow = (y) => { let n = 0; for (let x = 0; x < N; x++) if (ink[y * N + x] > 127) n++; return n > N * 0.6; };
  const lineCol = (x) => { let n = 0; for (let y = 0; y < N; y++) if (ink[y * N + x] > 127) n++; return n > N * 0.6; };
  for (let y = 0; y < N; y++) if (lineRow(y)) {
    let a = y; while (a + 1 < N && lineRow(a + 1)) a++;
    if (a - y <= 4) for (let yy = Math.max(0, y - 1); yy <= Math.min(N - 1, a + 1); yy++) for (let x = 0; x < N; x++) {
      // نُبقي الحبر الذي يكمل خارج الخط (حرف يعبر الخط)
      const up = yy - 3 >= 0 ? ink[(y - 3 < 0 ? 0 : y - 3) * N + x] : 0, dn = a + 3 < N ? ink[(a + 3) * N + x] : 0;
      if (up < 128 && dn < 128) ink[yy * N + x] = 0;
    }
    y = a;
  }
  for (let x = 0; x < N; x++) if (lineCol(x)) {
    let a = x; while (a + 1 < N && lineCol(a + 1)) a++;
    if (a - x <= 4) for (let xx = Math.max(0, x - 1); xx <= Math.min(N - 1, a + 1); xx++) for (let y = 0; y < N; y++) {
      const l = x - 3 >= 0 ? ink[y * N + x - 3] : 0, r = a + 3 < N ? ink[y * N + a + 3] : 0;
      if (l < 128 && r < 128) ink[y * N + xx] = 0;
    }
    x = a;
  }
}
export async function readScan(img, list, page) {
  const k = Math.min(1, 1700 / Math.max(img.naturalWidth, img.naturalHeight));
  const W = Math.round(img.naturalWidth * k), H = Math.round(img.naturalHeight * k);
  const c = mk(W, H), x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(img, 0, 0, W, H);
  const d = x.getImageData(0, 0, W, H).data, gray = new Uint8Array(W * H), bright = new Uint8Array(W * H);
  for (let i = 0; i < gray.length; i++) { gray[i] = (0.299 * d[i * 4] + 0.587 * d[i * 4 + 1] + 0.114 * d[i * 4 + 2]) | 0; bright[i] = Math.max(d[i * 4], d[i * 4 + 1], d[i * 4 + 2]); }
  const m = findMarkers(gray, W, H);
  if (m.some(p => !p)) throw new Error('لم أجد العلامات السوداء الأربع في أركان الصفحة. صوّر الصفحة كاملة من الأعلى بإضاءة جيدة.');
  const map = solveHomography([0, 1, 2, 3].map(markCenter), m);
  const sample = (X, Y) => { const [u, v] = map(X, Y); const xi = Math.floor(u), yi = Math.floor(v); if (xi < 0 || yi < 0 || xi >= W - 1 || yi >= H - 1) return 255; const fx = u - xi, fy = v - yi, p = yi * W + xi; return bright[p] * (1 - fx) * (1 - fy) + bright[p + 1] * fx * (1 - fy) + bright[p + W] * (1 - fx) * fy + bright[p + W + 1] * fx * fy; };
  const out = {};
  list.slice(page * PER, page * PER + PER).forEach((g, i) => {
    const r = cellRect(i), mg = r.s * 0.035, inner = r.s - 2 * mg, vals = new Float32Array(BOX * BOX);
    for (let y = 0; y < BOX; y++) for (let x2 = 0; x2 < BOX; x2++) vals[y * BOX + x2] = sample(r.bx + mg + (x2 + 0.5) * inner / BOX, r.by + mg + (y + 0.5) * inner / BOX);
    const sorted = Array.from(vals).sort((a, b) => a - b), paper = sorted[Math.floor(sorted.length * 0.9)], dark = Math.min(sorted[Math.floor(sorted.length * 0.01)], paper * 0.5);
    const ink = new Uint8Array(BOX * BOX), span = Math.max(30, paper - dark);
    for (let j = 0; j < ink.length; j++) { const t = (paper * 0.92 - vals[j]) / (span * 0.6); ink[j] = t <= 0 ? 0 : t >= 1 ? 255 : Math.round(t * 255); }
    removeRuledLines(ink);
    if (inkCount(ink) >= 40) out[g.key] = ink;
  });
  return out;
}

/* ---------- لوحة الرسم ---------- */
function editor(list, idx, inks, onSave) {
  const S = 512, k = S / BOX;
  const ov = h('div', { class: 'fm-modal' }), box = h('div', { class: 'fm-dlg panel' });
  const guide = mk(S, S), ink = mk(S, S); guide.className = 'fm-guide'; ink.className = 'fm-ink';
  const gx = guide.getContext('2d'), ix = ink.getContext('2d');
  const size = h('input', { type: 'range', min: 4, max: 60, value: 18 });
  const ghost = h('input', { type: 'checkbox', checked: true });
  const title = h('b'), sub = h('span', { class: 'muted' });
  let erase = false, hist = [];
  const penB = h('button', { type: 'button', class: 'btn sm' }, ico('pencil', 16), 'قلم'), erB = h('button', { type: 'button', class: 'btn ghost sm' }, ico('eraser', 16), 'ممحاة');
  const setTool = (e) => { erase = e; penB.className = 'btn sm' + (e ? ' ghost' : ''); erB.className = 'btn sm' + (e ? '' : ' ghost'); };
  penB.onclick = () => setTool(false); erB.onclick = () => setTool(true);
  const drawGuides = () => {
    const g = list[idx];
    gx.clearRect(0, 0, S, S); gx.fillStyle = '#fff'; gx.fillRect(0, 0, S, S);
    if (ghost.checked) { gx.fillStyle = 'rgba(0,0,0,.07)'; gx.font = `${(GUIDES.base - GUIDES.cap) * k * 1.25}px Amiri, Tajawal, Arial`; gx.textAlign = 'center'; gx.direction = 'rtl'; gx.textBaseline = 'alphabetic'; gx.fillText(g.sample || g.label, S / 2, GUIDES.base * k); }
    for (const [gy, col, name] of [[GUIDES.cap, '#e5e7eb', 'أعلى الحروف'], [GUIDES.x, '#eef0f3', 'منتصف'], [GUIDES.base, '#60a5fa', 'خط القاعدة'], [GUIDES.desc, '#e5e7eb', 'أسفل']]) {
      gx.strokeStyle = col; gx.lineWidth = gy === GUIDES.base ? 2 : 1; gx.beginPath(); gx.moveTo(0, gy * k); gx.lineTo(S, gy * k); gx.stroke();
      gx.fillStyle = '#9ca3af'; gx.font = '12px Tajawal, Arial'; gx.textAlign = 'right'; gx.fillText(name, S - 6, gy * k - 4);
    }
  };
  const load = () => {
    const g = list[idx];
    title.textContent = g.label; sub.textContent = '  ' + (g.sub || '') + `  (${idx + 1} من ${list.length})`;
    ix.clearRect(0, 0, S, S); hist = [];
    if (inks[g.key]) ix.drawImage(inkToCanvas(inks[g.key]), 0, 0, S, S);
    drawGuides();
  };
  const save = () => { const c = canvasToInk(ink); onSave(list[idx].key, inkCount(c) >= 12 ? c : null); };
  let drawing = false, last = null;
  const pos = (e) => { const r = ink.getBoundingClientRect(); return [(e.clientX - r.left) * S / r.width, (e.clientY - r.top) * S / r.height]; };
  ink.onpointerdown = (e) => { drawing = true; ink.setPointerCapture(e.pointerId); hist.push(ix.getImageData(0, 0, S, S)); if (hist.length > 30) hist.shift(); last = pos(e); stroke(last, last, e.pressure); };
  ink.onpointermove = (e) => { if (!drawing) return; const p = pos(e); stroke(last, p, e.pressure); last = p; };
  ink.onpointerup = ink.onpointercancel = () => { drawing = false; };
  function stroke(a, b, pr) {
    ix.globalCompositeOperation = erase ? 'destination-out' : 'source-over';
    ix.strokeStyle = '#111'; ix.lineCap = ix.lineJoin = 'round';
    ix.lineWidth = +size.value * (pr && pr !== 0.5 ? 0.5 + pr : 1) * (erase ? 1.6 : 1);
    ix.beginPath(); ix.moveTo(a[0], a[1]); ix.lineTo(b[0], b[1]); ix.stroke();
    ix.globalCompositeOperation = 'source-over';
  }
  const go = (d) => { save(); idx = (idx + d + list.length) % list.length; load(); };
  const up = h('input', { type: 'file', accept: 'image/*', class: 'hidden', onchange: async (e) => { const f = e.target.files[0]; e.target.value = ''; if (!f) return; try { const i2 = imageToInk(await loadImage(f)); if (!i2) return toast('لم أجد حبرًا داكنًا في الصورة.', true); hist.push(ix.getImageData(0, 0, S, S)); ix.clearRect(0, 0, S, S); ix.drawImage(inkToCanvas(i2), 0, 0, S, S); } catch (er) { toast(er.message, true); } } });
  const close = () => { save(); ov.remove(); document.removeEventListener('keydown', key); };
  const key = (e) => { if (e.key === 'Escape') close(); else if (e.key === 'ArrowLeft' && !e.target.matches('input')) go(1); else if (e.key === 'ArrowRight' && !e.target.matches('input')) go(-1); else if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'z') { e.preventDefault(); if (hist.length) ix.putImageData(hist.pop(), 0, 0); } };
  document.addEventListener('keydown', key);
  ghost.onchange = drawGuides;
  box.append(
    h('div', { class: 'fm-dlg-h' }, h('div', {}, title, sub), h('button', { type: 'button', class: 'btn ghost sm', onclick: close }, ico('x', 16), 'إغلاق')),
    h('div', { class: 'fm-pad' }, guide, ink),
    h('div', { class: 'fm-tools' }, penB, erB, h('label', { class: 'fm-size' }, 'السُّمك ', size),
      h('button', { type: 'button', class: 'btn ghost sm', onclick: () => { if (hist.length) ix.putImageData(hist.pop(), 0, 0); } }, ico('undo-2', 16), 'تراجع'),
      h('button', { type: 'button', class: 'btn ghost sm', onclick: () => { hist.push(ix.getImageData(0, 0, S, S)); ix.clearRect(0, 0, S, S); } }, ico('trash-2', 16), 'مسح'),
      h('button', { type: 'button', class: 'btn ghost sm', onclick: () => up.click() }, ico('image', 16), 'من صورة'), up,
      h('label', { class: 'check' }, ghost, ' حرف إرشادي')),
    h('div', { class: 'fm-nav' }, h('button', { type: 'button', class: 'btn ghost', onclick: () => go(-1) }, ico('chevron-right', 18), 'السابق'),
      h('button', { type: 'button', class: 'btn', onclick: () => go(1) }, 'حفظ والتالي', ico('chevron-left', 18))));
  ov.append(box); document.body.append(ov);
  ov.onclick = (e) => { if (e.target === ov) close(); };
  load();
}

/* ---------- الصفحة ---------- */
export async function renderFontMaker(root) {
  const saved = (await dbGet('project')) || {};
  const st = { family: saved.family || 'My Handwriting', designer: saved.designer || '', sets: saved.sets || ['ar', 'arForms', 'lamAlef', 'arDigits', 'digits'], auto: saved.auto !== false, weight: saved.weight || 0, smooth: saved.smooth || 1.2, spacing: saved.spacing ?? 50 };
  const inks = {};
  for (const [k, v] of Object.entries(saved.inks || {})) { const i = await pngToInk(v); if (i) inks[k] = i; }
  let list = glyphList(st.sets), timer = 0;
  const persist = () => { clearTimeout(timer); timer = setTimeout(() => { const p = {}; for (const [k, v] of Object.entries(inks)) p[k] = inkToPng(v); dbSet('project', { ...st, inks: p }); }, 600); };

  const fam = h('input', { class: 'input', value: st.family, dir: 'ltr', oninput: (e) => { st.family = e.target.value; persist(); } });
  const des = h('input', { class: 'input', value: st.designer, dir: 'ltr', placeholder: 'Ahmed Khaled', oninput: (e) => { st.designer = e.target.value; persist(); } });
  const sets = h('div', { class: 'checks' }, ...SETS.map(s => h('label', { class: 'check' }, h('input', { type: 'checkbox', checked: st.sets.includes(s.id), onchange: (e) => { st.sets = e.target.checked ? [...st.sets, s.id] : st.sets.filter(x => x !== s.id); list = glyphList(st.sets); paint(); persist(); } }), ' ' + s.label)));
  const auto = h('input', { type: 'checkbox', checked: st.auto, onchange: (e) => { st.auto = e.target.checked; persist(); } });
  const range = (k, min, max, step, label, hint) => field(label, h('input', { type: 'range', min, max, step, value: st[k], onchange: (e) => { st[k] = +e.target.value; persist(); } }), hint);
  const grid = h('div', { class: 'fm-grid' }), stat = h('p', { class: 'muted', style: { margin: '6px 0' } });
  const paint = () => {
    grid.innerHTML = '';
    let done = 0;
    list.forEach((g, i) => {
      const has = !!inks[g.key]; if (has) done++;
      const auto2 = !has && g.base && inks[g.base] && st.auto;
      const cell = h('button', { type: 'button', class: 'fm-cell' + (has ? ' done' : auto2 ? ' auto' : ''), title: g.sub, onclick: () => editor(list, i, inks, (k, ink) => { if (ink) inks[k] = ink; else delete inks[k]; persist(); paint(); }) },
        has ? inkToCanvas(inks[g.key]) : h('span', { class: 'fm-ph' }, g.label),
        h('small', {}, g.label + (g.sub ? ' · ' + g.sub : '')));
      grid.append(cell);
    });
    const need = list.filter(g => !inks[g.key] && !(g.base && inks[g.base] && st.auto)).length;
    stat.textContent = `رُسم ${done} من ${list.length} خانة` + (need ? ` — بقي ${need} لم يُرسم (${st.auto ? 'الأشكال المتصلة غير المرسومة تُصنع تلقائيًا من الشكل المنفرد' : 'لن تدخل في الخط'})` : ' — كل الخانات جاهزة');
  };

  // القالب
  const tplBtn = h('button', { type: 'button', class: 'btn ghost' }, ico('printer', 18), 'تنزيل القالب للطباعة (PDF)');
  tplBtn.onclick = async () => { tplBtn.disabled = true; try { await document.fonts.load('24px Amiri'); download(await templatePdf(list, st.family), 'ITQAN_Font_Template.pdf', 'application/pdf'); } catch (e) { toast(e.message, true); } tplBtn.disabled = false; };
  const scanIn = h('input', { type: 'file', accept: 'image/*', multiple: true, class: 'hidden' });
  const scanBtn = h('button', { type: 'button', class: 'btn ghost' }, ico('scan-line', 18), 'رفع صفحات القالب بعد الكتابة');
  scanBtn.onclick = () => scanIn.click();
  scanIn.onchange = async () => {
    const files = [...scanIn.files]; scanIn.value = '';
    let n = 0;
    for (let p = 0; p < files.length; p++) {
      let page = p;
      if (files.length !== Math.ceil(list.length / PER)) { const a = prompt(`رقم صفحة القالب في الملف «${files[p].name}»:`, String(p + 1)); if (!a) continue; page = (+a || 1) - 1; }
      try { const r = await readScan(await loadImage(files[p]), list, page); Object.assign(inks, r); n += Object.keys(r).length; }
      catch (e) { toast(files[p].name + ': ' + e.message, true, 7000); }
    }
    if (n) { toast(`قُرئ ${n} حرف من الصفحات. راجعها وعدّل أي حرف بالنقر عليه.`, false, 6000); persist(); paint(); }
  };

  // البناء والمعاينة
  const prevTxt = h('textarea', { class: 'input fm-prev', rows: 3, dir: 'auto' }, 'بسم الله الرحمن الرحيم\nإتقان — أدوات المهندس 2026');
  const sizeSel = select([['28', 'صغير'], ['48', 'متوسط'], ['80', 'كبير']], '48');
  sizeSel.onchange = () => { prevTxt.style.fontSize = sizeSel.value + 'px'; };
  const prevNote = h('p', { class: 'muted', style: { margin: '6px 0 0' } });
  const buildBtn = h('button', { type: 'button', class: 'btn' }, ico('wand-sparkles', 18), 'إنشاء الخط وتجربته');
  const dlBtn = h('button', { type: 'button', class: 'btn', disabled: true }, ico('download', 18), 'تنزيل ملف الخط (.otf)');
  let lastBuf = null;
  buildBtn.onclick = async () => {
    if (!Object.keys(inks).length) return toast('ارسم بعض الحروف أولًا.', true);
    buildBtn.disabled = true; prevNote.textContent = 'جارٍ تحويل الحروف إلى منحنيات…';
    await new Promise(r => setTimeout(r, 30));
    try {
      const ot = await opentype();
      const { font, count, missing } = buildFont(ot, list, inks, { family: st.family, designer: st.designer, weight: st.weight, smooth: st.smooth, spacing: st.spacing, autoForms: st.auto });
      lastBuf = font.toArrayBuffer();
      const ff = new FontFace('ITQANPreview' + Date.now(), lastBuf); await ff.load(); document.fonts.add(ff);
      prevTxt.style.fontFamily = `"${ff.family}", serif`; prevTxt.style.fontSize = sizeSel.value + 'px';
      prevNote.textContent = `الخط جاهز: ${count} حرفًا وشكلًا.` + (missing.length ? ` خانات غير موجودة في الخط: ${missing.length}.` : '') + ' اكتب في المربع لتجربته.';
      dlBtn.disabled = false;
    } catch (e) { console.error(e); prevNote.textContent = ''; toast('تعذّر إنشاء الخط: ' + e.message, true); }
    buildBtn.disabled = false;
  };
  dlBtn.onclick = () => { if (lastBuf) download(lastBuf, (st.family.replace(/[^\w -]/g, '').trim() || 'ITQAN') + '.otf', 'font/otf'); };

  // نسخة احتياطية من المشروع
  const exp = h('button', { type: 'button', class: 'btn ghost sm', onclick: () => { const p = {}; for (const [k, v] of Object.entries(inks)) p[k] = inkToPng(v); download(JSON.stringify({ itqanFont: 1, ...st, inks: p }), (st.family || 'font') + '.itqanfont.json', 'application/json'); } }, ico('save', 16), 'حفظ نسخة من المشروع');
  const impIn = h('input', { type: 'file', accept: '.json', class: 'hidden', onchange: async (e) => {
    const f = e.target.files[0]; e.target.value = ''; if (!f) return;
    try { const d = JSON.parse(await f.text()); if (!d.itqanFont) throw new Error('الملف ليس مشروع خط من إتقان.'); Object.assign(st, { family: d.family, designer: d.designer, sets: d.sets, auto: d.auto, weight: d.weight, smooth: d.smooth, spacing: d.spacing }); for (const k of Object.keys(inks)) delete inks[k]; for (const [k, v] of Object.entries(d.inks || {})) { const i = await pngToInk(v); if (i) inks[k] = i; } fam.value = st.family; list = glyphList(st.sets); persist(); paint(); toast('فُتح المشروع.'); }
    catch (er) { toast(er.message, true); }
  } });
  const imp = h('button', { type: 'button', class: 'btn ghost sm', onclick: () => impIn.click() }, ico('folder-open', 16), 'فتح مشروع');
  const clr = h('button', { type: 'button', class: 'btn ghost sm', onclick: () => { if (!confirm('حذف كل الحروف المرسومة؟')) return; for (const k of Object.keys(inks)) delete inks[k]; persist(); paint(); } }, ico('trash-2', 16), 'بدء خط جديد');

  root.append(
    h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, ico('settings', 20), ' بيانات الخط'),
      h('div', { class: 'ps-opts' }, field('اسم الخط (بالإنجليزية)', fam, 'يظهر بهذا الاسم في قائمة الخطوط'), field('المصمم', des)),
      h('h4', {}, 'الحروف المطلوبة'), sets,
      h('label', { class: 'check', style: { marginTop: '8px' } }, auto, ' صنع أشكال الاتصال غير المرسومة تلقائيًا من الشكل المنفرد (أسرع، لكن الأفضل رسمها بيدك)'),
      h('div', { class: 'ps-opts' }, range('weight', -3, 3, 1, 'سُمك الخط', 'أرفع ← → أعرض'), range('smooth', 0.5, 3, 0.1, 'نعومة المنحنيات', 'تفاصيل أكثر ← → أنعم'), range('spacing', 0, 150, 5, 'المسافة بين الحروف'))),
    h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, ico('pencil', 20), ' الحروف'),
      h('p', { class: 'muted', style: { margin: '0 0 8px' } }, 'انقر أي حرف لرسمه بالفأرة أو القلم أو اللمس، أو رفع صورته. أو اطبع القالب واكتب عليه بيدك ثم ارفع صوره، فتُقرأ الحروف تلقائيًا. عملك يُحفظ في متصفحك.'),
      h('div', { class: 'ps-actions' }, tplBtn, scanBtn, scanIn, exp, imp, impIn, clr), stat, grid),
    h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, ico('type', 20), ' التجربة والتنزيل'),
      h('div', { class: 'ps-actions' }, buildBtn, dlBtn, field('حجم المعاينة', sizeSel)), prevNote, prevTxt,
      h('p', { class: 'compat-line', style: { marginTop: '8px' } }, h('b', {}, 'يعمل على: '), 'ويندوز وماك، وبرامج أدوبي (Photoshop و Illustrator و InDesign) وأوفيس والمتصفحات — مع اتصال الحروف العربية ولام ألف.'),
      h('p', { class: 'muted', style: { margin: '6px 0 0', fontSize: '13px' } }, 'للتثبيت على ويندوز: انقر ملف الخط بزر الفأرة الأيمن ← Install. وعلى ماك: انقره مرتين ← Install Font.')));
  paint();
}
