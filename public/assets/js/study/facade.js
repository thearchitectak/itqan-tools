// قراءة الواجهات: تقويم كل وجه مقيس إلى واجهة مستوية بالمتر، واكتشاف مناطق الكسوة المختلفة، وعدّ الأدوار والفتحات.
import { projectModel } from './geom.js';

// إطار كل وجه في إحداثيات النموذج: نقطة البداية (الركن الأيسر لمن ينظر من الخارج) واتجاه السير وطوله
export function faceFrame(r, face) {
  const { cx, cy, w, d } = r, D = d || w;
  switch (face) {
    case 'front': return { A: [cx - w / 2, cy - D / 2], t: [1, 0], L: w };
    case 'right': return { A: [cx + w / 2, cy - D / 2], t: [0, 1], L: D };
    case 'back': return { A: [cx + w / 2, cy + D / 2], t: [-1, 0], L: w };
    case 'left': return { A: [cx - w / 2, cy + D / 2], t: [0, -1], L: D };
  }
  return null;
}

// الوجه مقوّمًا من صورة واحدة: كل بكسل في الواجهة المستوية يُؤخذ من مكانه في الصورة
export function rectify(F, pi, img, r, face, maxPx = 1300) {
  const fr = faceFrame(r, face); if (!fr) return null;
  // as many pixels per metre as the face has in the photo (whatever the scale: a relative study is tiny in metres)
  const H = r.h || 3, z0 = r.z0 || 0;
  const P = (u, v) => projectModel(F, pi, [fr.A[0] + fr.t[0] * u, fr.A[1] + fr.t[1] * u, z0 + v]);
  const a = P(0, 0), b = P(fr.L, 0), c = P(0, H), d = P(fr.L, H);
  const ln = (p, q) => p && q ? Math.hypot(p[0] - q[0], p[1] - q[1]) * img.k : 0;
  const native = Math.max(ln(a, b), ln(c, d)) / fr.L || 0, nativeV = Math.max(ln(a, c), ln(b, d)) / H || 0;
  const ppm = Math.min(maxPx / Math.max(fr.L, H), Math.max(native, nativeV) || 14);
  const W = Math.max(8, Math.round(fr.L * ppm)), Hh = Math.max(8, Math.round(H * ppm));
  const src = img.data, sw = img.width, sh = img.height;
  const out = new ImageData(W, Hh);
  let inside = 0;
  for (let j = 0; j < Hh; j++) {
    const v = (Hh - j - 0.5) / ppm;
    for (let i = 0; i < W; i++) {
      const u = (i + 0.5) / ppm;
      const q = projectModel(F, pi, [fr.A[0] + fr.t[0] * u, fr.A[1] + fr.t[1] * u, z0 + v]);
      const o = 4 * (j * W + i);
      if (!q) { out.data[o + 3] = 0; continue; }
      const x = q[0] * img.k, y = q[1] * img.k;
      if (x < 0 || y < 0 || x >= sw - 1 || y >= sh - 1) { out.data[o + 3] = 0; continue; }
      const x0 = x | 0, y0 = y | 0, fx = x - x0, fy = y - y0, p = 4 * (y0 * sw + x0);
      for (let c = 0; c < 3; c++) {
        const a = src[p + c] * (1 - fx) + src[p + 4 + c] * fx, b = src[p + 4 * sw + c] * (1 - fx) + src[p + 4 * sw + 4 + c] * fx;
        out.data[o + c] = a * (1 - fy) + b * fy;
      }
      out.data[o + 3] = 255; inside++;
    }
  }
  return { img: out, W, H: Hh, ppm, L: fr.L, Hm: H, cover: inside / (W * Hh) };
}

// مساحة الوجه في الصورة (لاختيار أوضح صورة له)
export function faceAreaPx(F, pi, r, face) {
  const fr = faceFrame(r, face); if (!fr) return 0;
  const z0 = r.z0 || 0, z1 = z0 + (r.h || 0);
  const P = [[0, z0], [fr.L, z0], [fr.L, z1], [0, z1]].map(([u, z]) => projectModel(F, pi, [fr.A[0] + fr.t[0] * u, fr.A[1] + fr.t[1] * u, z]));
  if (P.some(p => !p)) return 0;
  let a = 0; for (let i = 0; i < 4; i++) { const p = P[i], q = P[(i + 1) % 4]; a += p[0] * q[1] - q[0] * p[1]; }
  return Math.abs(a) / 2;
}

/* اكتشاف المناطق: الواجهة شبكة خلايا (نحو نصف متر)، لون كل خلية وملمسها، ثم تقسيم إلى مجموعتين (k-means)،
   والمنطقة هي المجموعة الأفتح والأقل تفاصيل (كسوة مصمتة) ما لم تغطّ الواجهة كلها تقريبًا. bias من ‎-1 إلى 1 = الحساسية */
export function detectZones(R, bias = 0, cellM = 0.5) {
  // a face too small to be in metres (a relative study): its sizes in thirtieths of it
  const un = Math.max(R.L, R.Hm) >= 6 ? 1 : Math.max(R.L, R.Hm) / 30;
  cellM *= un;
  const cs = Math.max(2, Math.round(R.ppm * cellM)), nx = Math.floor(R.W / cs), ny = Math.floor(R.H / cs);
  if (nx < 3 || ny < 3) return { zones: [], grid: null };
  const d = R.img.data, F = [], valid = new Uint8Array(nx * ny);
  for (let gy = 0; gy < ny; gy++) for (let gx = 0; gx < nx; gx++) {
    let r = 0, g = 0, b = 0, n = 0, lum2 = 0;
    for (let y = gy * cs; y < (gy + 1) * cs; y++) for (let x = gx * cs; x < (gx + 1) * cs; x++) {
      const o = 4 * (y * R.W + x); if (!d[o + 3]) continue;
      r += d[o]; g += d[o + 1]; b += d[o + 2]; const l = 0.3 * d[o] + 0.59 * d[o + 1] + 0.11 * d[o + 2]; lum2 += l * l; n++;
    }
    const k = gy * nx + gx;
    if (n < cs * cs * 0.5) { F.push([0, 0, 0, 0, 0]); continue; }
    r /= n; g /= n; b /= n; const lum = 0.3 * r + 0.59 * g + 0.11 * b, sd = Math.sqrt(Math.max(0, lum2 / n - lum * lum));
    const mx = Math.max(r, g, b), mn = Math.min(r, g, b);
    F.push([lum, (mx - mn), r - b, sd * 1.5, 0]); valid[k] = 1;
  }
  // كل خلية تُقرأ مع جاراتها (نحو متر ونصف): فالألواح ذات الفتحات الضيقة لون واحد لا شرائح
  const Fs = F.map(() => [0, 0, 0, 0, 0]);
  for (let y = 0; y < ny; y++) for (let x = 0; x < nx; x++) {
    const k = y * nx + x; if (!valid[k]) continue;
    let n = 0; const a = [0, 0, 0, 0], l = [];
    for (let v = -1; v <= 1; v++) for (let u = -1; u <= 1; u++) { const X = x + u, Y = y + v; if (X < 0 || Y < 0 || X >= nx || Y >= ny) continue; const j = Y * nx + X; if (!valid[j]) continue; for (let c = 0; c < 4; c++) a[c] += F[j][c]; l.push(F[j][0]); n++; }
    const m = a.map(v => v / n), sdN = Math.sqrt(l.reduce((s, v) => s + (v - m[0]) ** 2, 0) / n);
    Fs[k] = [m[0], m[1], m[2], m[3] * 0.5 + sdN * 0.8, 0];
  }
  for (let k = 0; k < F.length; k++) F[k] = Fs[k];
  // k-means (2)
  const idx = []; for (let i = 0; i < F.length; i++) if (valid[i]) idx.push(i);
  if (idx.length < 6) return { zones: [], grid: null };
  idx.sort((a, b) => F[a][0] - F[b][0]);
  let C = [F[idx[Math.floor(idx.length * 0.15)]].slice(), F[idx[Math.floor(idx.length * 0.85)]].slice()];
  const lab = new Int8Array(F.length).fill(-1), dist = (a, c) => { let s = 0; for (let j = 0; j < 4; j++) s += (a[j] - c[j]) ** 2; return Math.sqrt(s); };
  for (let it = 0; it < 15; it++) {
    const acc = [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0]];
    for (const i of idx) { const c = dist(F[i], C[0]) <= dist(F[i], C[1]) ? 0 : 1; lab[i] = c; for (let j = 0; j < 4; j++) acc[c][j] += F[i][j]; acc[c][4]++; }
    for (let c = 0; c < 2; c++) if (acc[c][4]) C[c] = acc[c].slice(0, 4).map(v => v / acc[c][4]);
  }
  // أي المجموعتين كسوة؟ الأفتح والأقل تفاصيل
  const score = (c) => C[c][0] - C[c][3] * 0.8 - C[c][1] * 0.3;
  const Z = score(1) >= score(0) ? 1 : 0;
  // واجهة من لون واحد: المجموعتان متقاربتان نسبةً إلى تشتت كل منهما
  let spread = 0; for (const i of idx) spread += dist(F[i], C[lab[i]]); spread /= idx.length;
  const all = [0, 0, 0, 0]; for (const i of idx) for (let j = 0; j < 4; j++) all[j] += F[i][j] / idx.length;
  if (dist(C[0], C[1]) < 2.2 * spread || dist(C[0], C[1]) < 35) return { zones: [], grid: null, uniform: true, color: all };
  const k0 = 1 + Math.max(-0.9, Math.min(0.9, bias));
  let cell = new Uint8Array(nx * ny);
  for (const i of idx) cell[i] = dist(F[i], C[Z]) < dist(F[i], C[1 - Z]) * k0 ? 1 : 0;
  // تنظيف: أغلبية الجوار مرتين
  for (let pass = 0; pass < 2; pass++) {
    const nc = new Uint8Array(nx * ny);
    for (let y = 0; y < ny; y++) for (let x = 0; x < nx; x++) {
      let s = 0, n = 0;
      for (let v = -1; v <= 1; v++) for (let u = -1; u <= 1; u++) { const X = x + u, Y = y + v; if (X < 0 || Y < 0 || X >= nx || Y >= ny) continue; if (!valid[Y * nx + X]) continue; s += cell[Y * nx + X]; n++; }
      nc[y * nx + x] = n && s * 2 > n ? 1 : 0;
    }
    cell = nc;
  }
  // إغلاق: الفجوات الضيقة (فتحات رأسية أو أفقية داخل الكسوة، حتى نحو مترين) لا تقسم المنطقة
  const morph = (src, r, grow) => {
    const a = new Uint8Array(nx * ny), b = new Uint8Array(nx * ny);
    for (let y = 0; y < ny; y++) for (let x = 0; x < nx; x++) { let v = grow ? 0 : 1; for (let u = -r; u <= r; u++) { const X = x + u; if (X < 0 || X >= nx) continue; const c = src[y * nx + X]; if (grow ? c : !c) { v = grow ? 1 : 0; break; } } a[y * nx + x] = v; }
    for (let y = 0; y < ny; y++) for (let x = 0; x < nx; x++) { let v = grow ? 0 : 1; for (let u = -r; u <= r; u++) { const Y = y + u; if (Y < 0 || Y >= ny) continue; const c = a[Y * nx + x]; if (grow ? c : !c) { v = grow ? 1 : 0; break; } } b[y * nx + x] = v; }
    return b;
  };
  const rc = Math.max(1, Math.round(1.6 * un / cellM));
  cell = morph(morph(cell, rc, true), rc, false);
  for (let i = 0; i < cell.length; i++) if (!valid[i]) cell[i] = 0;
  const total = idx.length; let on = 0; for (let i = 0; i < cell.length; i++) on += cell[i];
  if (on < total * 0.03 || on > total * 0.95) return { zones: [], grid: { nx, ny, cs, cell }, uniform: true, color: all };
  // القطع المتصلة، والكبيرة منها مناطق
  const seen = new Uint8Array(nx * ny), zones = [];
  for (let s0 = 0; s0 < cell.length; s0++) {
    if (!cell[s0] || seen[s0]) continue;
    const comp = []; const st = [s0]; seen[s0] = 1;
    while (st.length) { const c = st.pop(); comp.push(c); const x = c % nx, y = (c / nx) | 0; for (const [X, Y] of [[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]]) { if (X < 0 || Y < 0 || X >= nx || Y >= ny) continue; const k = Y * nx + X; if (cell[k] && !seen[k]) { seen[k] = 1; st.push(k); } } }
    if (comp.length < total * 0.03) continue;
    const poly = outline(comp, nx, ny).map(([x, y]) => [x * cs / R.ppm, R.Hm - y * cs / R.ppm]);
    const simp = simplify(poly, Math.max(0.9 * un, cellM * 2)).map(([u, v]) => [snapE(Math.max(0, Math.min(R.L, u)), R.L, cellM), snapE(Math.max(0, Math.min(R.Hm, v)), R.Hm, cellM)]);
    if (simp.length >= 3) zones.push(simp);
  }
  return { zones, grid: { nx, ny, cs, cell }, zoneColor: C[Z], otherColor: C[1 - Z], sep: dist(C[0], C[1]) / (spread || 1) };
}
// هل لون واجهة موحّدة هو لون كسوة اكتُشفت في وجه آخر؟
export function sameColor(a, b) { if (!a || !b) return false; let s = 0; for (let j = 0; j < 4; j++) s += (a[j] - b[j]) ** 2; return Math.sqrt(s) < 40; }
// ما قرب من حافة الواجهة يُلصق بها
const snapE = (x, L, c) => x < c * 1.6 ? 0 : (L - x < c * 1.6 ? L : x);
// الحد الخارجي لمجموعة خلايا (أركان الخلايا)
function outline(cells, nx, ny) {
  const S = new Set(cells), W1 = nx + 1, nxt = new Map(), inC = (x, y) => x >= 0 && y >= 0 && x < nx && y < ny && S.has(y * nx + x);
  for (const c of cells) {
    const x = c % nx, y = (c / nx) | 0;
    if (!inC(x, y - 1)) nxt.set(y * W1 + x, y * W1 + x + 1);
    if (!inC(x + 1, y)) nxt.set(y * W1 + x + 1, (y + 1) * W1 + x + 1);
    if (!inC(x, y + 1)) nxt.set((y + 1) * W1 + x + 1, (y + 1) * W1 + x);
    if (!inC(x - 1, y)) nxt.set((y + 1) * W1 + x, y * W1 + x);
  }
  const used = new Set(); let best = [];
  for (const st of nxt.keys()) { if (used.has(st)) continue; const lp = []; let c = st, k = 0; while (c != null && !used.has(c) && k++ < 1e6) { used.add(c); lp.push(c); c = nxt.get(c); } if (lp.length > best.length) best = lp; }
  return best.map(v => [v % W1, (v / W1) | 0]);
}
export function simplify(P, tol) {
  if (P.length < 4) return P;
  let far = 0, bd = 0; for (let i = 1; i < P.length; i++) { const d = Math.hypot(P[i][0] - P[0][0], P[i][1] - P[0][1]); if (d > bd) { bd = d; far = i; } }
  const keep = new Uint8Array(P.length + 1); keep[0] = keep[far] = keep[P.length] = 1;
  const Q = P.concat([P[0]]);
  const run = (a, b) => { let best = 0, bi = -1; const A = Q[a], B = Q[b], dx = B[0] - A[0], dy = B[1] - A[1], L = Math.hypot(dx, dy) || 1e-9; for (let k = a + 1; k < b; k++) { const t = Math.abs((Q[k][0] - A[0]) * dy - (Q[k][1] - A[1]) * dx) / L; if (t > best) { best = t; bi = k; } } if (bi > 0 && best > tol) { keep[bi] = 1; run(a, bi); run(bi, b); } };
  run(0, far); run(far, P.length);
  return P.filter((_, i) => keep[i]);
}

/* الأدوار والفتحات: تكرار الخطوط الأفقية (الأدوار) والرأسية (الفتحات) في الواجهة المستوية بالارتباط الذاتي */
// rel: the face's size is not in metres (a relative study): floors from 3 to 60 and bays from 2 to 40, by the pixels
export function detectRhythm(R, rel = false) {
  const { W, H, ppm } = R, d = R.img.data, lum = (x, y) => { const o = 4 * (y * W + x); return d[o + 3] ? 0.3 * d[o] + 0.59 * d[o + 1] + 0.11 * d[o + 2] : null; };
  const rows = new Float64Array(H), cols = new Float64Array(W);
  for (let y = 1; y < H; y++) for (let x = 1; x < W; x++) {
    const a = lum(x, y), b = lum(x, y - 1), c = lum(x - 1, y); if (a == null || b == null || c == null) continue;
    rows[y] += Math.abs(a - b); cols[x] += Math.abs(a - c);
  }
  const period = (sig, lo, hi) => {
    const n = sig.length; let m = 0; for (const v of sig) m += v; m /= n;
    const s = Array.from(sig, v => v - m); let e0 = 0; for (const v of s) e0 += v * v; if (!e0) return null;
    let best = 0, bl = 0;
    for (let lag = Math.max(2, Math.round(lo)); lag <= Math.min(n / 2, Math.round(hi)); lag++) { let c = 0; for (let i = 0; i + lag < n; i++) c += s[i] * s[i + lag]; c /= e0; if (c > best) { best = c; bl = lag; } }
    return bl ? { lag: bl, conf: best } : null;
  };
  const fl = rel ? period(rows, H / 60, H / 2.5) : period(rows, 2.6 * ppm, 6 * ppm), by = rel ? period(cols, W / 40, W / 2) : period(cols, 1.0 * ppm, 9 * ppm);
  return {
    floorH: fl ? fl.lag / ppm : null, floors: fl ? Math.max(1, Math.round(R.Hm / (fl.lag / ppm))) : null, floorConf: fl?.conf || 0,
    bay: by ? by.lag / ppm : null, bays: by ? Math.max(1, Math.round(R.L / (by.lag / ppm))) : null, bayConf: by?.conf || 0,
  };
}
