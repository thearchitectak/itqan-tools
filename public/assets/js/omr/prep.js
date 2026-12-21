// تجهيز صور أوراق الطلاب قبل إرسالها إلى الذكاء الاصطناعي: اكتشاف حواف الورقة، وتصحيح المنظور والميلان
// (تحويل منظوري)، وتحسين التباين. كله في المتصفح، ولا يغيّر شيئًا إن لم تُكتشف الورقة بثقة.

const lum = (d, i) => 0.299 * d[i] + 0.587 * d[i + 1] + 0.114 * d[i + 2];

function small(src, maxSide) {
  const w = src.width, h = src.height, k = Math.min(1, maxSide / Math.max(w, h));
  const c = document.createElement('canvas'); c.width = Math.max(1, Math.round(w * k)); c.height = Math.max(1, Math.round(h * k));
  c.getContext('2d').drawImage(src, 0, 0, c.width, c.height);
  return { c, k };
}
function otsu(g) {
  const hist = new Array(256).fill(0); for (const v of g) hist[v | 0]++;
  let sum = 0; for (let i = 0; i < 256; i++) sum += i * hist[i];
  let sB = 0, wB = 0, best = 0, th = 128; const tot = g.length;
  for (let t = 0; t < 256; t++) {
    wB += hist[t]; if (!wB) continue; const wF = tot - wB; if (!wF) break;
    sB += t * hist[t]; const mB = sB / wB, mF = (sum - sB) / wF, v = wB * wF * (mB - mF) ** 2;
    if (v > best) { best = v; th = t; }
  }
  return th;
}

// أركان الورقة في الصورة: [tl, tr, br, bl] بإحداثيات الصورة الأصلية، أو null
export function findPaper(src) {
  const { c, k } = small(src, 700), w = c.width, h = c.height;
  const d = c.getContext('2d').getImageData(0, 0, w, h).data;
  const g = new Float32Array(w * h); for (let i = 0; i < w * h; i++) g[i] = lum(d, i * 4);
  const th = otsu(g), m = new Uint8Array(w * h); for (let i = 0; i < w * h; i++) m[i] = g[i] > th ? 1 : 0;
  // أكبر منطقة فاتحة متصلة
  const lab = new Int32Array(w * h), stack = new Int32Array(w * h); let best = 0, bestN = 0, id = 0;
  for (let s = 0; s < w * h; s++) {
    if (!m[s] || lab[s]) continue;
    id++; let sp = 0, n = 0; stack[sp++] = s; lab[s] = id;
    while (sp) {
      const p = stack[--sp]; n++; const x = p % w, y = (p / w) | 0;
      if (x > 0 && m[p - 1] && !lab[p - 1]) { lab[p - 1] = id; stack[sp++] = p - 1; }
      if (x < w - 1 && m[p + 1] && !lab[p + 1]) { lab[p + 1] = id; stack[sp++] = p + 1; }
      if (y > 0 && m[p - w] && !lab[p - w]) { lab[p - w] = id; stack[sp++] = p - w; }
      if (y < h - 1 && m[p + w] && !lab[p + w]) { lab[p + w] = id; stack[sp++] = p + w; }
    }
    if (n > bestN) { bestN = n; best = id; }
  }
  if (bestN < w * h * 0.2) return null;
  // الورقة تملأ الصورة تقريبًا: لا حاجة لتصحيح المنظور
  let tl = null, tr = null, br = null, bl = null, a = Infinity, b = -Infinity, cc = -Infinity, dd = Infinity, touch = 0;
  for (let p = 0; p < w * h; p++) {
    if (lab[p] !== best) continue;
    const x = p % w, y = (p / w) | 0;
    if (x === 0 || y === 0 || x === w - 1 || y === h - 1) touch++;
    const s1 = x + y, s2 = x - y;
    if (s1 < a) { a = s1; tl = [x, y]; } if (s1 > b) { b = s1; br = [x, y]; }
    if (s2 > cc) { cc = s2; tr = [x, y]; } if (s2 < dd) { dd = s2; bl = [x, y]; }
  }
  if (touch > 2 * (w + h) * 0.5) return null;
  const q = [tl, tr, br, bl];
  const area = Math.abs(q.reduce((s, p, i) => { const n = q[(i + 1) % 4]; return s + p[0] * n[1] - n[0] * p[1]; }, 0)) / 2;
  if (area < w * h * 0.2) return null;
  return q.map(([x, y]) => [x / k, y / k]);
}

// مصفوفة التحويل المنظوري من مستطيل الوجهة (0..W, 0..H) إلى الرباعي في الصورة
function homography(W, H, q) {
  const src = [[0, 0], [W, 0], [W, H], [0, H]], A = [], B = [];
  for (let i = 0; i < 4; i++) {
    const [x, y] = src[i], [u, v] = q[i];
    A.push([x, y, 1, 0, 0, 0, -u * x, -u * y]); B.push(u);
    A.push([0, 0, 0, x, y, 1, -v * x, -v * y]); B.push(v);
  }
  // حل 8×8 بطريقة جاوس
  for (let c = 0; c < 8; c++) {
    let p = c; for (let r = c + 1; r < 8; r++) if (Math.abs(A[r][c]) > Math.abs(A[p][c])) p = r;
    [A[c], A[p]] = [A[p], A[c]]; [B[c], B[p]] = [B[p], B[c]];
    for (let r = 0; r < 8; r++) { if (r === c) continue; const f = A[r][c] / A[c][c]; for (let k = c; k < 8; k++) A[r][k] -= f * A[c][k]; B[r] -= f * B[c]; }
  }
  return B.map((v, i) => v / A[i][i]).concat(1);
}

export function warp(src, q, maxSide = 2000) {
  const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);
  let W = Math.max(dist(q[0], q[1]), dist(q[3], q[2])), H = Math.max(dist(q[0], q[3]), dist(q[1], q[2]));
  // الأوراق غالبًا A4: إذا كانت النسبة المقيسة قريبة منها (المنظور يغيّرها) تُعتمد نسبة A4
  const r = W / H;
  if (r > 0.6 && r < 0.9) H = W * Math.SQRT2; else if (r > 1.1 && r < 1.65) W = H * Math.SQRT2;
  const k = Math.min(1, maxSide / Math.max(W, H)); W = Math.round(W * k); H = Math.round(H * k);
  const S = document.createElement('canvas'); S.width = src.width; S.height = src.height;
  const sx = S.getContext('2d'); sx.drawImage(src, 0, 0); const sd = sx.getImageData(0, 0, S.width, S.height).data, sw = S.width, sh = S.height;
  const m = homography(W, H, q), out = document.createElement('canvas'); out.width = W; out.height = H;
  const ox = out.getContext('2d'), od = ox.createImageData(W, H), o = od.data;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const z = m[6] * x + m[7] * y + 1, u = (m[0] * x + m[1] * y + m[2]) / z, v = (m[3] * x + m[4] * y + m[5]) / z;
    const x0 = Math.floor(u), y0 = Math.floor(v), fx = u - x0, fy = v - y0, j = (y * W + x) * 4;
    if (x0 < 0 || y0 < 0 || x0 >= sw - 1 || y0 >= sh - 1) { o[j] = o[j + 1] = o[j + 2] = 255; o[j + 3] = 255; continue; }
    const i00 = (y0 * sw + x0) * 4, i10 = i00 + 4, i01 = i00 + sw * 4, i11 = i01 + 4;
    for (let c = 0; c < 3; c++) o[j + c] = (sd[i00 + c] * (1 - fx) + sd[i10 + c] * fx) * (1 - fy) + (sd[i01 + c] * (1 - fx) + sd[i11 + c] * fx) * fy;
    o[j + 3] = 255;
  }
  ox.putImageData(od, 0, 0);
  return out;
}

// تحسين التباين: مدّ الإضاءة بين الشريحتين 1٪ و99٪
export function contrast(c) {
  const x = c.getContext('2d'), im = x.getImageData(0, 0, c.width, c.height), d = im.data, hist = new Array(256).fill(0);
  for (let i = 0; i < d.length; i += 16) hist[lum(d, i) | 0]++;
  const tot = hist.reduce((a, b) => a + b, 0); let acc = 0, lo = 0, hi = 255;
  for (let i = 0; i < 256; i++) { acc += hist[i]; if (acc > tot * 0.01) { lo = i; break; } }
  acc = 0; for (let i = 255; i >= 0; i--) { acc += hist[i]; if (acc > tot * 0.01) { hi = i; break; } }
  if (hi - lo < 30) return c;
  const s = 255 / (hi - lo);
  for (let i = 0; i < d.length; i += 4) for (let k = 0; k < 3; k++) d[i + k] = Math.max(0, Math.min(255, (d[i + k] - lo) * s));
  x.putImageData(im, 0, 0);
  return c;
}

// كل الخطوات: يرجع { canvas, warped }
export function preparePage(src, { maxSide = 2000 } = {}) {
  let out = null, warped = false;
  try { const q = findPaper(src); if (q) { out = warp(src, q, maxSide); warped = true; } } catch { }
  if (!out) { const { c } = small(src, maxSide); out = c; }
  contrast(out);
  return { canvas: out, warped };
}
