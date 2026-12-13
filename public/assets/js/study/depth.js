/* التحليل المحلي: خريطة عمق من الصورة (Depth Anything V2 داخل المتصفح، بلا خادم ولا اشتراك)، ثم الكتل وأركانها منها.
   الخريطة نسبية (أقرب = أكبر). السماء أبعدها، والأرض يزداد قربها نزولًا، والجدار القائم ثابت تقريبًا في العمود الواحد.
   فيُعزل المبنى، ويُقسم بالارتدادات (قفزة في حافتيه) وبالفجوات وقفزات العمق، ولكل كتلة حوافها القائمة: الطرفان،
   والركن الأقرب (أعلى عمق في الصف) إن ظهر وجهان. */

const MODEL = 'onnx-community/depth-anything-v2-small';
const LIB = 'https://cdn.jsdelivr.net/npm/@huggingface/transformers@3.8.1';
let pipeP = null;

// يُحمَّل النموذج مرة واحدة (25 إلى 50 ميغابايت، يحفظه المتصفح بعد أول مرة)
export async function depthPipe(onProgress) {
  if (!pipeP) pipeP = (async () => {
    const T = await import(/* @vite-ignore */ LIB);
    const gpu = typeof navigator !== 'undefined' && navigator.gpu && await navigator.gpu.requestAdapter().catch(() => null);
    const opt = { device: gpu ? 'webgpu' : 'wasm', dtype: gpu ? 'fp16' : 'q8', progress_callback: (p) => { if (onProgress && p.status === 'progress' && p.total) onProgress(p.loaded / p.total); } };
    try { return await T.pipeline('depth-estimation', MODEL, opt); }
    catch (e) { if (!gpu) throw e; return await T.pipeline('depth-estimation', MODEL, { ...opt, device: 'wasm', dtype: 'q8' }); }
  })().catch(e => { pipeP = null; throw e; });
  return pipeP;
}

// خريطة العمق لصورة: { D: Float32Array, W, H } (أطول ضلع نحو 640: يكفي للكتل، ويبقى سريعًا)
export async function estimateDepth(url, onProgress, maxSide = 640) {
  const pipe = await depthPipe(onProgress);
  // a smaller copy of the photo goes to the model
  let src = url;
  try {
    const img = await new Promise((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = rej; i.src = url; });
    const k = Math.min(1, maxSide / Math.max(img.naturalWidth, img.naturalHeight));
    if (k < 1) { const c = document.createElement('canvas'); c.width = Math.round(img.naturalWidth * k); c.height = Math.round(img.naturalHeight * k); c.getContext('2d').drawImage(img, 0, 0, c.width, c.height); src = c.toDataURL('image/jpeg', 0.92); }
  } catch { /* the model reads the original */ }
  const out = await pipe(src);
  const t = out.predicted_depth;
  const [H, W] = t.dims.slice(-2);
  const D = Float32Array.from(t.data);
  const k = Math.min(1, maxSide / Math.max(W, H));
  if (k >= 1) return { D, W, H };
  // a larger map back to the working size (box average)
  const w = Math.max(1, Math.round(W * k)), h = Math.max(1, Math.round(H * k)), o = new Float32Array(w * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const x0 = Math.floor(x / k), x1 = Math.min(W, Math.floor((x + 1) / k)), y0 = Math.floor(y / k), y1 = Math.min(H, Math.floor((y + 1) / k));
    let s = 0, n = 0; for (let yy = y0; yy < y1; yy++) for (let xx = x0; xx < x1; xx++) { s += D[yy * W + xx]; n++; }
    o[y * w + x] = n ? s / n : 0;
  }
  return { D: o, W: w, H: h };
}

function pct(a, q) { const s = Float32Array.from(a).sort(); return s[Math.min(s.length - 1, Math.max(0, Math.floor(q * (s.length - 1))))]; }
function boxBlur(D, W, H, r) {
  const t = new Float32Array(W * H), o = new Float32Array(W * H);
  for (let y = 0; y < H; y++) { let s = 0, n = 0; for (let x = -r; x < W + r; x++) { if (x + r < W && x + r >= 0) { s += D[y * W + x + r]; n++; } if (x - r - 1 >= 0) { s -= D[y * W + x - r - 1]; n--; } if (x >= 0 && x < W) t[y * W + x] = s / n; } }
  for (let x = 0; x < W; x++) { let s = 0, n = 0; for (let y = -r; y < H + r; y++) { if (y + r < H && y + r >= 0) { s += t[(y + r) * W + x]; n++; } if (y - r - 1 >= 0) { s -= t[(y - r - 1) * W + x]; n--; } if (y >= 0 && y < H) o[y * W + x] = s / n; } }
  return o;
}
function otsu(vals) {
  const B = 64, hist = new Float64Array(B); let n = 0;
  for (const v of vals) { hist[Math.max(0, Math.min(B - 1, Math.floor(v * B)))]++; n++; }
  let sum = 0; for (let i = 0; i < B; i++) sum += i * hist[i];
  let w0 = 0, s0 = 0, best = -1, bi = B / 2;
  for (let i = 0; i < B; i++) { w0 += hist[i]; if (!w0 || w0 === n) continue; s0 += i * hist[i]; const m0 = s0 / w0, m1 = (sum - s0) / (n - w0), v = w0 * (n - w0) * (m0 - m1) ** 2; if (v > best) { best = v; bi = i; } }
  return (bi + 1) / B;
}
// فتح ثم إغلاق مربعي على قناع
function morph(M, W, H, r, erode) {
  const t = new Uint8Array(W * H), o = new Uint8Array(W * H);
  const pass = (src, dst, horiz) => {
    const n1 = horiz ? W : H, n2 = horiz ? H : W;
    for (let a = 0; a < n2; a++) {
      let run = 0; const L = new Int32Array(n1);
      for (let i = 0; i < n1; i++) { const k = horiz ? a * W + i : i * W + a; const v = erode ? src[k] : !src[k]; run = v ? run + 1 : 0; L[i] = run; }
      run = 0;
      for (let i = n1 - 1; i >= 0; i--) { const k = horiz ? a * W + i : i * W + a; const v = erode ? src[k] : !src[k]; run = v ? run + 1 : 0; const full = L[i] > r && run > r; dst[k] = erode ? (full ? 1 : 0) : (full ? 0 : 1); }
    }
  };
  pass(M, t, true); pass(t, o, false);
  return o;
}
const open = (M, W, H, r) => morph(morph(M, W, H, r, true), W, H, r, false);
const close = (M, W, H, r) => morph(morph(M, W, H, r, false), W, H, r, true);
function components(M, W, H, minA) {
  const lab = new Int32Array(W * H), out = []; let id = 0;
  for (let i = 0; i < W * H; i++) {
    if (!M[i] || lab[i]) continue;
    id++; const st = [i]; lab[i] = id; const px = [];
    while (st.length) { const k = st.pop(); px.push(k); const x = k % W, y = (k / W) | 0; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue; const j = ny * W + nx; if (M[j] && !lab[j]) { lab[j] = id; st.push(j); } } }
    if (px.length >= minA) out.push({ id, px });
  }
  return { lab, comps: out };
}
// خط x = a + b*y بالمربعات الصغرى (مع إسقاط الشواذ مرة)
function fitX(pts) {
  const f = (P) => { let n = P.length, sy = 0, sx = 0, syy = 0, sxy = 0; for (const [x, y] of P) { sy += y; sx += x; syy += y * y; sxy += x * y; } const d = n * syy - sy * sy; const b = Math.abs(d) < 1e-9 ? 0 : (n * sxy - sx * sy) / d; return { a: (sx - b * sy) / n, b }; };
  if (pts.length < 2) return pts.length ? { a: pts[0][0], b: 0 } : null;
  let L = f(pts);
  const res = pts.map(([x, y]) => Math.abs(x - (L.a + L.b * y))).sort((p, q) => p - q), lim = Math.max(2, res[Math.floor(res.length * 0.8)] * 1.5);
  const keep = pts.filter(([x, y]) => Math.abs(x - (L.a + L.b * y)) <= lim);
  if (keep.length >= 2) L = f(keep);
  return L;
}
const med = (a) => { if (!a.length) return NaN; const s = [...a].sort((p, q) => p - q); return s[s.length >> 1]; };


// the row's corner: the split into two straight pieces (depth against x) with the least error, nearer at the split
// than at both ends; null when the row is one plane
function ridgeOf(D, W, y, a, b) {
  const n = b - a + 1; if (n < 12) return null;
  const S = new Float64Array(6 * (n + 1));
  for (let i = 0; i < n; i++) { const x = i, v = D[y * W + a + i], o = 6 * i, q = o + 6; S[q] = S[o] + 1; S[q + 1] = S[o + 1] + x; S[q + 2] = S[o + 2] + x * x; S[q + 3] = S[o + 3] + v; S[q + 4] = S[o + 4] + x * v; S[q + 5] = S[o + 5] + v * v; }
  const fit = (i0, i1) => { const o0 = 6 * i0, o1 = 6 * i1, m = S[o1] - S[o0], sx = S[o1 + 1] - S[o0 + 1], sxx = S[o1 + 2] - S[o0 + 2], sy = S[o1 + 3] - S[o0 + 3], sxy = S[o1 + 4] - S[o0 + 4], syy = S[o1 + 5] - S[o0 + 5]; const vx = sxx - sx * sx / m, cxy = sxy - sx * sy / m; const k = vx > 1e-9 ? cxy / vx : 0; return { e: syy - sy * sy / m - k * cxy, k }; };
  const one = fit(0, n), m3 = Math.max(4, Math.floor(n * 0.08));
  let best = Infinity, bi = -1, bk;
  for (let i = m3; i <= n - m3; i++) { const l = fit(0, i), r = fit(i, n); if (l.e + r.e < best) { best = l.e + r.e; bi = i; bk = [l.k, r.k]; } }
  if (bi < 0 || !(bk[0] > 0 && bk[1] < 0) || best > 0.6 * one.e) return null;
  return a + bi - 0.5;
}
// the near corner's top: the roof line of each face goes from its outer top corner to the vanishing point of its
// foot line, both on one horizon (level camera); the horizon where the two roof lines meet on the corner's edge
function cornerTop(E, H) {
  const [l, c, r] = E;
  const xAt = (y) => c.b[0] + (c.t[0] - c.b[0]) * (y - c.b[1]) / ((c.t[1] - c.b[1]) || 1e-9);
  const topAt = (o, yh) => {
    const dy = c.b[1] - o.b[1]; if (Math.abs(dy) < 1e-6) return null;
    const vx = o.b[0] + (c.b[0] - o.b[0]) * (yh - o.b[1]) / dy, V = [vx, yh];
    // the line from the outer top to V, met with the corner's edge
    let y = c.t[1];
    for (let it = 0; it < 30; it++) { const x = xAt(y); const k = (V[1] - o.t[1]) / ((V[0] - o.t[0]) || 1e-9); const yn = o.t[1] + k * (x - o.t[0]); if (Math.abs(yn - y) < 0.01) { y = yn; break; } y = yn; }
    return y;
  };
  const g = (yh) => { const a = topAt(l, yh), b = topAt(r, yh); return a == null || b == null ? null : a - b; };
  // the horizon is above the feet (the camera above the ground): from just over them upwards, the first crossing
  const yb = Math.min(l.b[1], c.b[1], r.b[1]) - 0.5;
  let y0 = null, y1 = null, g0, g1, prev = null, py = null;
  for (let i = 0; i <= 240; i++) {
    const yh = yb - (Math.exp(i / 24) - 1) * H * 0.02; if (yh < -8 * H) break;
    const v = g(yh); if (v == null) continue;
    if (prev != null && prev * v <= 0) { y0 = yh; g0 = v; y1 = py; g1 = prev; break; }
    prev = v; py = yh;
  }
  if (y0 == null) return null;
  for (let it = 0; it < 60; it++) { const ym = (y0 + y1) / 2, gm = g(ym); if (gm == null) return null; if (gm * g0 <= 0) { y1 = ym; g1 = gm; } else { y0 = ym; g0 = gm; } }
  const yt = topAt(l, (y0 + y1) / 2);
  if (yt == null || yt > c.b[1] - 2 || yt < Math.min(l.t[1], r.t[1]) - 0.5 * (c.b[1] - c.t[1])) return null;
  return [xAt(yt), yt];
}
/* الكتل من خريطة العمق: [{ edges: [{b:[x,y], t:[x,y]}...] من اليسار، box:[x0,y0,x1,y1], on: رقم الكتلة تحتها أو -1, area }]
   بإحداثيات الخريطة نفسها. */
export function analyzeDepth(D0, W, H, opt = {}) {
  const N = W * H;
  const Db = boxBlur(D0, W, H, 1);
  const lo = pct(Db, 0.01), hi = pct(Db, 0.99), rg = Math.max(1e-6, hi - lo);
  const D = new Float32Array(N); for (let i = 0; i < N; i++) D[i] = Math.max(0, Math.min(1, (Db[i] - lo) / rg));
  // السماء: الأبعد (عتبة Otsu في أعلى الصورة)
  const top = []; for (let y = 0; y < H * 0.45; y += 2) for (let x = 0; x < W; x += 2) top.push(D[y * W + x]);
  const tSky = Math.min(0.35, otsu(top) * 0.85);
  // الأرض: قربها يزداد نزولًا بانتظام؛ الجدار ثابت في العمود
  const gy = new Float32Array(N);
  for (let y = 2; y < H - 2; y++) for (let x = 0; x < W; x++) gy[y * W + x] = (D[(y + 2) * W + x] - D[(y - 2) * W + x]) / 4;
  const gys = boxBlur(gy, W, H, 2);
  const low = []; for (let y = Math.floor(H * 0.85); y < H - 2; y++) for (let x = 0; x < W; x += 2) if (D[y * W + x] > tSky) low.push(gys[y * W + x]);
  const gG = low.length ? pct(low, 0.6) : 0;
  const gLim = gG > 0.4 / H ? 0.35 * gG : Infinity;
  const M0 = new Uint8Array(N);
  // ground: a long run down a column of nearer and nearer (the top edge of a wall against the sky rises sharply too,
  // but for a few rows only)
  const gnd = new Uint8Array(N), runMin = Math.max(10, Math.round(H * 0.03));
  if (gLim < Infinity) for (let x = 0; x < W; x++) {
    let s = -1;
    for (let y = 0; y <= H; y++) {
      const on = y < H && gys[y * W + x] > gLim;
      if (on && s < 0) s = y;
      else if (!on && s >= 0) { if (y - s >= runMin) for (let k = s; k < y; k++) gnd[k * W + x] = 1; s = -1; }
    }
  }
  for (let i = 0; i < N; i++) M0[i] = D[i] > tSky && !gnd[i] ? 1 : 0;
  const r = Math.max(1, Math.round(Math.min(W, H) / 160));
  const M = close(open(M0, W, H, r), W, H, r);
  // the building: the largest piece; others only when big enough and whole (a piece cut by the side of the photo is
  // a neighbour, a tree or a car)
  const { comps: all } = components(M, W, H, N * 0.012);
  all.sort((a, b) => b.px.length - a.px.length);
  const atSide = (c) => c.px.some(k => { const x = k % W; return x <= 1 || x >= W - 2; });
  const comps = all.filter((c, i) => i === 0 || (c.px.length >= 0.15 * all[0].px.length && !atSide(c)));
  // كل قطعة: صفوفها، وحافتاها في كل صف، والركن الأقرب
  const pieces = [];
  for (const c of comps) {
    let y0 = H, y1 = 0;
    const xL = new Float32Array(H).fill(NaN), xR = new Float32Array(H).fill(NaN);
    const inC = new Uint8Array(N); for (const k of c.px) inC[k] = 1;
    for (const k of c.px) { const x = k % W, y = (k / W) | 0; if (y < y0) y0 = y; if (y > y1) y1 = y; if (!(xL[y] <= x)) xL[y] = x; if (!(xR[y] >= x)) xR[y] = x; }
    // الأشرطة: قفزة في إحدى الحافتين (ارتداد) تفصل كتلة عن التي تحتها
    const cuts = [y0];
    const minBand = Math.max(4, Math.round(H * 0.035));
    for (let y = y0 + 3; y <= y1 - 3; y++) {
      const wd = (xR[y + 2] - xL[y + 2]) || 1, thr = Math.max(3, 0.035 * wd);
      const jL = Math.abs(xL[y - 2] - xL[y + 2]), jR = Math.abs(xR[y - 2] - xR[y + 2]);
      // a step, not a slope: the edge stands still just above and just below it (a roof line seen climbing to the
      // near corner moves on every row)
      const still = (arr, a, b) => { let lo = Infinity, hi = -Infinity; for (let k = a; k <= b; k++) { const v = arr[k]; if (v === v) { lo = Math.min(lo, v); hi = Math.max(hi, v); } } return hi - lo <= thr; };
      const stepL = jL > thr && still(xL, Math.max(y0, y - minBand), y - 3) && still(xL, y + 3, Math.min(y1, y + minBand));
      const stepR = jR > thr && still(xR, Math.max(y0, y - minBand), y - 3) && still(xR, y + 3, Math.min(y1, y + minBand));
      if ((stepL || stepR) && y - cuts[cuts.length - 1] >= minBand && y1 - y >= minBand) {
        // أشد صف في القفزة
        let best = y, bv = 0; for (let k = y - 2; k <= y + 2; k++) { const v = Math.abs(xL[k - 1] - xL[k + 1]) + Math.abs(xR[k - 1] - xR[k + 1]); if (v > bv) { bv = v; best = k; } }
        cuts.push(best); y = best + minBand - 1;
      }
    }
    cuts.push(y1 + 1);
    // حافتا كل شريط خطّين؛ شريط تحت آخر تستمر إحدى حافتيه وتمتد الأخرى أبعد: كتلة مجاورة أوطأ (ملحق، أسطوانة بجوار
    // برج)، فيُقطع الشريط الأسفل عند امتداد حافة الأعلى، وتكمل القطعة الأخرى الكتلة العليا
    const bands = [];
    for (let b = 0; b < cuts.length - 1; b++) {
      const r0 = cuts[b], r1 = cuts[b + 1] - 1, Lp = [], Rp = [];
      // الصفوف الوسطى فقط: أعلى الكتلة وأسفلها خطوط مائلة (السقف والأرض) تحرف الحافتين
      const m0 = r0 + Math.floor((r1 - r0) * 0.2), m1 = r1 - Math.floor((r1 - r0) * 0.2);
      for (let y = m0; y <= m1; y++) if (xL[y] === xL[y]) { Lp.push([xL[y], y]); Rp.push([xR[y], y]); }
      bands.push({ r0, r1, fl: fitX(Lp), fr: fitX(Rp), force: [] });
    }
    for (let b = 1; b < bands.length; b++) {
      const u = bands[b - 1], l = bands[b]; if (!u.fl || !l.fl) continue;
      const y = l.r0, at = (f) => f.a + f.b * y, wd = at(l.fr) - at(l.fl), tol = Math.max(3, 0.03 * wd);
      const cL = Math.abs(at(u.fl) - at(l.fl)) < tol, cR = Math.abs(at(u.fr) - at(l.fr)) < tol;
      const ym = (l.r0 + l.r1) / 2;
      if (cL && !cR && at(l.fr) > at(u.fr) + tol) l.force.push(Math.round(u.fr.a + u.fr.b * ym) + 1);
      if (cR && !cL && at(l.fl) < at(u.fl) - tol) l.force.push(Math.round(u.fl.a + u.fl.b * ym));
    }
    for (const bd of bands) {
      const r0 = bd.r0, r1 = bd.r1;
      // الأعمدة: فجوة بلا قناع أو قفزة عمق تفصل كتلتين متجاورتين
      let cx0 = W, cx1 = 0; for (let y = r0; y <= r1; y++) if (xL[y] === xL[y]) { cx0 = Math.min(cx0, xL[y]); cx1 = Math.max(cx1, xR[y]); }
      const colN = new Int32Array(W), colD = new Float32Array(W);
      for (let x = cx0; x <= cx1; x++) { const v = []; for (let y = r0; y <= r1; y++) if (inC[y * W + x]) v.push(D[y * W + x]); colN[x] = v.length; colD[x] = v.length ? med(v) : NaN; }
      const minCol = Math.max(2, (r1 - r0 + 1) * 0.25), segs = []; let s = -1;
      for (let x = cx0; x <= cx1 + 1; x++) {
        const okc = x <= cx1 && colN[x] >= minCol;
        if (okc && s >= 0 && bd.force.includes(x) && x - s >= 3) { segs.push([s, x - 1]); s = x; continue; }
        const jump = okc && s >= 0 && x - 3 >= s && x + 3 <= cx1 && colD[x - 3] === colD[x - 3] && colD[x + 3] === colD[x + 3] && Math.abs(colD[x + 3] - colD[x - 3]) > 0.09 && Math.abs(colD[x + 1] - colD[x - 1]) > 0.045;
        if (okc && s < 0) s = x;
        else if ((!okc || jump) && s >= 0) { segs.push([s, x - 1]); s = jump ? x + 1 : -1; if (jump) x += 1; }
      }
      for (const [c0, c1] of segs) {
        if (c1 - c0 + 1 < Math.max(4, W * 0.025)) continue;
        pieces.push({ comp: c.id, inC, r0, r1, c0, c1 });
      }
    }
  }
  // قطعة تكمل التي تحتها (البرج فوق المنصة يمر بشريطين حين تنتهي الأسطوانة بجواره): تُدمج
  for (let ch = true; ch;) {
    ch = false;
    for (let i = 0; i < pieces.length; i++) for (let j = 0; j < pieces.length; j++) {
      const a = pieces[i], q = pieces[j]; if (!a || !q || a === q || a.comp !== q.comp) continue;
      if (Math.abs(a.r0 - q.r1 - 1) > 2) continue;
      const ov = Math.min(a.c1, q.c1) - Math.max(a.c0, q.c0), wa = a.c1 - a.c0, wq = q.c1 - q.c0;
      if (ov > 0.85 * Math.max(wa, wq) && Math.abs(a.c0 - q.c0) < 0.05 * wa + 3 && Math.abs(a.c1 - q.c1) < 0.05 * wa + 3) { a.r0 = q.r0; a.c0 = Math.min(a.c0, q.c0); a.c1 = Math.max(a.c1, q.c1); pieces[j] = null; ch = true; }
    }
  }
  const P = pieces.filter(Boolean);
  // حواف كل قطعة
  const out = [];
  for (const p of P) {
    const L = [], R = [], C = [], topY = new Map(), botY = new Map();
    const m0 = p.r0 + Math.floor((p.r1 - p.r0) * 0.15), m1 = p.r1 - Math.floor((p.r1 - p.r0) * 0.15);
    let peaks = 0, rows = 0;
    for (let y = m0; y <= m1; y++) {
      let a = -1, b = -1;
      for (let x = p.c0; x <= p.c1; x++) if (p.inC[y * W + x]) { if (a < 0) a = x; b = x; }
      if (a < 0) continue;
      L.push([a, y]); R.push([b, y]); rows++;
      // the near corner: the depth across a wall is straight (a plane), so the row is two straight pieces meeting at the
      // corner, nearer there than at both ends
      const k = ridgeOf(D, W, y, a + 2, b - 2);
      if (k) { C.push([k, y]); peaks++; }
    }
    if (L.length < 3) continue;
    const fl = fitX(L), fr = fitX(R), fc = C.length >= 3 ? fitX(C) : null;
    const yMid = (p.r0 + p.r1) / 2, wMid = (fr.a + fr.b * yMid) - (fl.a + fl.b * yMid);
    const xs = [fl]; const cMid = fc ? fc.a + fc.b * yMid : 0;
    if (fc && peaks >= 0.6 * rows && cMid - (fl.a + fl.b * yMid) > 0.1 * wMid && (fr.a + fr.b * yMid) - cMid > 0.1 * wMid) xs.push(fc);
    xs.push(fr);
    // أعلى كل حافة وأسفلها: أول صف وآخر صف للقطعة عند عمودها (داخل الحافة قليلًا)
    const edges = xs.map((f, i) => {
      const sideIn = i === 0 ? 2 : i === xs.length - 1 ? -2 : 0;
      let yt = -1, yb = -1;
      for (let y = p.r0; y <= p.r1; y++) { const x = Math.round(f.a + f.b * y + sideIn); if (x >= 0 && x < W && p.inC[y * W + x]) { if (yt < 0) yt = y; yb = y; } }
      if (yt < 0) { yt = p.r0; yb = p.r1; }
      // the cleaning rounded the corners off: back to the raw outline, by as much as it took
      { const xt = Math.round(f.a + f.b * yt + sideIn); for (let k = 0; k <= r + 1 && yt > 0 && xt >= 0 && xt < W && M0[(yt - 1) * W + xt]; k++) yt--; }
      // the near corner rises above the band (its roof lines climb to it): followed up on the same wall until the
      // depth jumps (a set-back mass behind) or the building ends
      return { t: [f.a + f.b * yt, yt], b: [f.a + f.b * yb, yb + 1] };
    });
    // the near corner's top: each face's roof line, from its outer top corner along the tops of the columns nearest
    // it (a mass set back above covers the others), met with the corner's edge
    if (edges.length === 3) {
      // a column's top, within reach of this mass only: a column that runs on into a mass above is covered (null)
      const reach = Math.max(3, Math.round((p.r1 - p.r0) * 0.6)), yLim = Math.max(0, p.r0 - reach);
      const colTop = (x) => { x = Math.round(x); let y = Math.round((p.r0 + p.r1) / 2); if (x < 0 || x >= W || !p.inC[y * W + x]) return null; while (y > yLim && p.inC[(y - 1) * W + x]) y--; return y <= yLim + 1 ? null : y; };
      const xc = (y) => xs[1].a + xs[1].b * y;
      const face = (o, sgn) => {
        const x0 = o.t[0], span = xc(o.t[1]) - x0, sl = [];
        for (let i = 3; i < Math.abs(span) * 0.5; i++) { const x = x0 + Math.sign(span) * i, t = colTop(x); if (t != null) sl.push((t - o.t[1]) / (x - x0)); }
        if (sl.length < 4) return null;
        const m = med(sl), mad = med(sl.map(v => Math.abs(v - m)));
        let y = o.t[1]; for (let it = 0; it < 20; it++) y = o.t[1] + m * (xc(y) - x0);
        return { y, mad };
      };
      const A = face(edges[0]), B = face(edges[2]);
      let yt = null;
      if (A && B) yt = Math.abs(A.y - B.y) < 0.05 * (edges[1].b[1] - A.y) ? (A.y + B.y) / 2 : (A.mad <= B.mad ? A.y : B.y);
      else if (A || B) yt = (A || B).y;
      // only a top the mass can have: over its foot, and not far above its band
      if (yt != null && yt < edges[1].b[1] - 3 && yt >= yLim) edges[1].t = [xc(yt), yt];
    }
    out.push({ edges, box: [p.c0, p.r0, p.c1, p.r1], area: (p.c1 - p.c0 + 1) * (p.r1 - p.r0 + 1), on: -1, comp: p.comp });
  }
  // ما تقف عليه كل كتلة: كتلة من القطعة نفسها تنتهي تحتها مباشرة وتشاركها الأعمدة
  out.forEach((a, i) => {
    let best = -1, bo = 0;
    out.forEach((q, j) => { if (i === j || a.comp !== q.comp) return; if (Math.abs(a.box[3] + 1 - q.box[1]) > 3) return; const ov = Math.min(a.box[2], q.box[2]) - Math.max(a.box[0], q.box[0]); if (ov > bo) { bo = ov; best = j; } });
    a.on = best;
  });
  return { parts: out, mask: M, raw: M0, D, gys, sky: tSky, ground: gG, gLim };
}
