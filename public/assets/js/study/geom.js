// دراسة المبنى من الصور — الحسابات: نقاط التلاشي، والكاميرا من الصورة نفسها، والقياس الحقيقي للكتل، ودمج الزوايا، والإسقاط للمطابقة.
// الإحداثيات: الصورة بالبكسل (x يمين، y أسفل). العالم بالمتر: x على طول الواجهة الأمامية (يمين)، y نحو العمق (بعيدًا عن الواجهة)، z لأعلى.
// كل حافة رأسية تُعلَّم بنقطتين: أسفلها b وأعلاها t. والأوجه بين الحواف المتتالية تحمل أسماءها: front | right | back | left.

export const V = {
  add: (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]],
  sub: (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]],
  mul: (a, k) => [a[0] * k, a[1] * k, a[2] * k],
  dot: (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
  cross: (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]],
  len: (a) => Math.hypot(a[0], a[1], a[2]),
  norm: (a) => { const l = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0] / l, a[1] / l, a[2] / l]; },
};

// أصغر متجه ذاتي لمصفوفة متماثلة 3×3 (جاكوبي)
function smallestEig(M) {
  const a = M.map(r => r.slice()), v = [[1, 0, 0], [0, 1, 0], [0, 0, 1]];
  for (let it = 0; it < 60; it++) {
    let p = 0, q = 1, mx = Math.abs(a[0][1]);
    if (Math.abs(a[0][2]) > mx) { p = 0; q = 2; mx = Math.abs(a[0][2]); }
    if (Math.abs(a[1][2]) > mx) { p = 1; q = 2; mx = Math.abs(a[1][2]); }
    if (mx < 1e-15) break;
    const th = (a[q][q] - a[p][p]) / (2 * a[p][q]), t = Math.sign(th || 1) / (Math.abs(th) + Math.sqrt(th * th + 1)), c = 1 / Math.sqrt(t * t + 1), s = t * c;
    for (let k = 0; k < 3; k++) { const akp = a[k][p], akq = a[k][q]; a[k][p] = c * akp - s * akq; a[k][q] = s * akp + c * akq; }
    for (let k = 0; k < 3; k++) { const apk = a[p][k], aqk = a[q][k]; a[p][k] = c * apk - s * aqk; a[q][k] = s * apk + c * aqk; }
    for (let k = 0; k < 3; k++) { const vkp = v[k][p], vkq = v[k][q]; v[k][p] = c * vkp - s * vkq; v[k][q] = s * vkp + c * vkq; }
  }
  let i = 0; for (let k = 1; k < 3; k++) if (a[k][k] < a[i][i]) i = k;
  return [v[0][i], v[1][i], v[2][i]];
}

// نقطة التلاشي لمجموعة خطوط (كل خط نقطتان)، بالإحداثيات المتجانسة؛ w قريب من الصفر = في اللانهاية (اتجاه)
export function vanish(segs, scale = 1000) {
  if (segs.length < 2) return null;
  const M = [[0, 0, 0], [0, 0, 0], [0, 0, 0]];
  for (const [a, b] of segs) {
    let l = V.cross([a[0] / scale, a[1] / scale, 1], [b[0] / scale, b[1] / scale, 1]);
    const n = Math.hypot(l[0], l[1]); if (n < 1e-12) continue; l = V.mul(l, 1 / n);
    for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) M[i][j] += l[i] * l[j];
  }
  const v = smallestEig(M);
  return [v[0] * scale, v[1] * scale, v[2]];
}
const finite = (v, W) => v && Math.abs(v[2]) > 1e-9 && Math.hypot(v[0] / v[2], v[1] / v[2]) < W * 40;
const vpDir = (v, K) => finite(v, K.W) ? V.norm([(v[0] / v[2] - K.px) / K.f, (v[1] / v[2] - K.py) / K.f, 1]) : V.norm([v[0], v[1], 0]);
const rayOf = (u, K) => [(u[0] - K.px) / K.f, (u[1] - K.py) / K.f, 1];



/* حافة كتلة وُضعت فوق حافة كتلة أخرى تمامًا (أسفلها وأعلاها نقطتا الكتلة الأخرى): الحد بينهما مشترك في الصورة، لكن
   القدم والأعلى للكتلة الأخرى. للكتلة غير الرئيسية يبقى موضع الحافة، ويؤخذ أسفلها وأعلاها من امتداد خطَّي أسفلها
   وأعلاها هي (من حافتيها الأخريين)، وإلا قيست كتلة أرضها وسقفها من جارتها. */
export function unshareEdges(marks, ph, mainId) {
  const tol = 0.008 * Math.max(ph.w, ph.h), same = (a, b) => a && b && Math.abs(a[0] - b[0]) < tol && Math.abs(a[1] - b[1]) < tol;
  const ext = (p0, p1, x) => (p1[0] === p0[0] ? p1[1] : p0[1] + (p1[1] - p0[1]) * (x - p0[0]) / (p1[0] - p0[0]));
  for (const A of marks) {
    if (A.part === mainId || !A.edges || A.edges.length < 3) continue;
    for (const B of marks) {
      if (B === A || !B.edges) continue;
      A.edges.forEach((e, i) => {
        if (!B.edges.some(E => same(e.b, E.b) && same(e.t, E.t))) return;
        const o = A.edges.filter((_, j) => j !== i); if (o.length < 2) return;
        const [p, q] = i === 0 ? [o[0], o[1]] : [o[o.length - 2], o[o.length - 1]];
        if (!p.b || !q.b || !p.t || !q.t) return;
        const x = e.b[0];
        A.edges[i] = { b: [x, ext(p.b, q.b, x)], t: [e.t[0], ext(p.t, q.t, e.t[0])], shared: true };
      });
    }
  }
  return marks;
}

/* وجهان متجاوران في علامة واحدة لكنهما مستوى واحد (واجهة طويلة على شارع تبتعد عن الكاميرا فيُظن جزؤها البعيد
   وجهًا جانبيًا، أو جزء أقصر من الواجهة نفسها): أقدام الحواف الثلاث على الأرض على خط واحد في الصورة، والمنظور لا يغيّر
   استقامة النقاط، فهي على خط واحد في الواقع أيضًا. يُدمجان في وجه واحد وتُحذف الحافة بينهما، وإلا قيس «عمق» الكتلة من
   جزء من واجهتها (عمق شبه صفري ومكان بعيد). ركن حقيقي يكسر خط الأقدام بوضوح. */
export function mergeCoplanar(mk, ph, maxDeg = 4) {
  if (!mk.faces || mk.faces.length < 2 || !mk.edges || mk.edges.length < 3 || mk.occB) return mk;
  const ang = (p, q) => Math.atan2(q[1] - p[1], q[0] - p[0]) * 180 / Math.PI;
  for (let i = 0; i + 1 < mk.faces.length; i++) {
    const e0 = mk.edges[i], e1 = mk.edges[i + 1], e2 = mk.edges[i + 2];
    if (!e0?.b || !e1?.b || !e2?.b) continue;
    let d = Math.abs(ang(e0.b, e1.b) - ang(e1.b, e2.b)); if (d > 180) d = 360 - d;
    if (d < maxDeg) {
      mk.edges = mk.edges.slice(0, i + 1).concat(mk.edges.slice(i + 2));
      mk.faces = mk.faces.slice(0, i + 1).concat(mk.faces.slice(i + 2));
      mk.merged = (mk.merged || 0) + 1; i--;
    }
  }
  return mk;
}

const CORNERS = { front: ['FL', 'FR'], right: ['FR', 'BR'], back: ['BR', 'BL'], left: ['BL', 'FL'] };
// أسماء أركان الحواف من أسماء الأوجه بينها
export function cornerNames(faces, nEdges) {
  const out = new Array(nEdges).fill(null);
  faces.forEach((f, i) => { const c = CORNERS[f]; if (!c) return; out[i] = out[i] || c[0]; out[i + 1] = out[i + 1] || c[1]; });
  return out;
}

/* الكاميرا من علامات صورة واحدة.
   photo = { w, h, focal?, marks: [{ part, kind, edges: [{b, t}], faces: [...], base? }] }
   الكتلة الرئيسية (main) تقف على الأرض وتحدد الكاميرا. */
export function solveCamera(photo, mainId) {
  const W = Math.max(photo.w, photo.h), K = { px: photo.w / 2, py: photo.h / 2, f: photo.focal || 1.1 * W, W };
  const vert = [], hx = [], hy = [];
  for (const m of photo.marks) {
    if (!['block', 'cylinder', 'tower'].includes(m.kind || 'block')) continue;
    for (const e of m.edges) if (e.b && e.t) vert.push([e.b, e.t]);
    if (m.part !== mainId && m.aligned === false) continue;
    (m.faces || []).forEach((f, i) => {
      const e0 = m.edges[i], e1 = m.edges[i + 1]; if (!e0 || !e1) return;
      const L = (f === 'front' || f === 'back') ? hx : (f === 'left' || f === 'right') ? hy : null; if (!L) return;
      // a mass standing on another: its foot is hidden behind the roof edge under it (m.occB), so its foot line is not a
      // line of the building
      if (e0.b && e1.b && !m.occB) L.push([e0.b, e1.b]);
      if (e0.t && e1.t) L.push([e0.t, e1.t]);
    });
  }
  const vz = vanish(vert), vx = hx.length >= 2 ? vanish(hx) : null, vy = hy.length >= 2 ? vanish(hy) : null;
  let how = 'افتراضي';
  if (!photo.focal) {
    const tryF = (a, b) => { if (!finite(a, W) || !finite(b, W)) return null; const A = [a[0] / a[2] - K.px, a[1] / a[2] - K.py], B = [b[0] / b[2] - K.px, b[1] / b[2] - K.py], f2 = -(A[0] * B[0] + A[1] * B[1]); const f = f2 > 0 ? Math.sqrt(f2) : null; return f && f > 0.35 * W && f < 6 * W ? f : null; };
    const f = tryF(vx, vy) || tryF(vx, vz) || tryF(vy, vz);
    if (f) { K.f = f; how = 'من المنظور'; }
  } else how = 'مُدخل';
  if (!vz) return { ok: false, why: 'حدّد حافتين رأسيتين على الأقل' };
  let dz = vpDir(vz, K);
  if (dz[1] > 0) dz = V.mul(dz, -1);           // لأعلى في الصورة
  let dx = vx ? vpDir(vx, K) : null, dy = vy ? vpDir(vy, K) : null;
  if (!dx && !dy) dx = V.norm(V.cross([0, 0, 1], dz)).map(x => -x), how += '، والواجهة مواجهة';
  if (dx) { dx = V.norm(V.sub(dx, V.mul(dz, V.dot(dx, dz)))); if (dx[0] < 0) dx = V.mul(dx, -1); dy = V.cross(dz, dx); }
  else { dy = V.norm(V.sub(dy, V.mul(dz, V.dot(dy, dz)))); if (dy[2] < 0) dy = V.mul(dy, -1); dx = V.cross(dy, dz); }
  // y نحو العمق: بعيدًا عن الكاميرا
  if (dy[2] < 0) { dy = V.mul(dy, -1); dx = V.mul(dx, -1); }
  return { ok: true, K, dx, dy, dz, how };
}

// نقطة على مستوى أفقي ارتفاعه z (بوحدة ارتفاع الكاميرا = 1)
function onPlane(u, cam, z = 0) {
  const r = rayOf(u, cam.K), d = V.dot(cam.dz, r);
  if (Math.abs(d) < 1e-9) return null;
  const lam = (z - 1) / d;
  return lam > 0 ? V.mul(r, lam) : null;
}
// ارتفاع أعلى الحافة فوق نقطتها السفلى
function heightAbove(Xb, ut, cam) {
  const r = rayOf(ut, cam.K), a = cam.dz;
  // Xb + t a = mu r  → أقل مربعات في (t, mu)
  const aa = V.dot(a, a), rr = V.dot(r, r), ar = V.dot(a, r), ax = V.dot(a, Xb), rx = V.dot(r, Xb);
  const det = -aa * rr + ar * ar; if (Math.abs(det) < 1e-12) return null;
  return (ax * rr - rx * ar) / det;
}
const toW = (X, cam) => [V.dot(cam.dx, X), V.dot(cam.dy, X), V.dot(cam.dz, X) + 1];
export function project(Pw, cam) {
  const X = V.add(V.add(V.mul(cam.dx, Pw[0]), V.mul(cam.dy, Pw[1])), V.mul(cam.dz, Pw[2] - 1));
  if (X[2] <= 1e-6) return null;
  return [cam.K.px + cam.K.f * X[0] / X[2], cam.K.py + cam.K.f * X[1] / X[2]];
}

/* قياس كل كتلة في صورة واحدة بوحدة ارتفاع الكاميرا:
   أركانها الأرضية المسماة وارتفاعها، أو مركز ونصف قطر للأسطوانة والقبة */
export function measurePhoto(photo, cam, baseOf) {
  const out = {};
  for (const m of photo.marks) {
    const z0 = baseOf ? baseOf(m.part) : 0;          // بالوحدة نفسها
    if (z0 == null) continue;
    const kind = m.kind || 'block';
    if (kind === 'dome' || kind === 'cone') {
      // ثلاث نقاط: طرف القاعدة الأيسر والأيمن والقمة
      const [L, R, T] = m.pts || [];
      if (!L || !R || !T) continue;
      const a = onPlane(L, cam, z0), b = onPlane(R, cam, z0); if (!a || !b) continue;
      const A = toW(a, cam), B = toW(b, cam), C = [(A[0] + B[0]) / 2, (A[1] + B[1]) / 2, z0];
      const Cc = V.sub(V.add(V.mul(cam.dx, C[0]), V.mul(cam.dy, C[1])), V.mul(cam.dz, 1 - z0));
      const t = heightAbove(Cc, T, cam);
      out[m.part] = { kind, center: [C[0], C[1]], r: Math.hypot(A[0] - B[0], A[1] - B[1]) / 2, h: t, z0 };
      continue;
    }
    const names = kind === 'cylinder' ? null : cornerNames(m.faces || [], m.edges.length);
    const ed = [];
    m.edges.forEach((e, i) => {
      if (!e.b) return;
      const Xb = onPlane(e.b, cam, z0); if (!Xb) return;
      const t = e.t ? heightAbove(Xb, e.t, cam) : null;
      ed.push({ name: names ? names[i] : null, p: toW(Xb, cam), h: t });
    });
    out[m.part] = { kind, edges: ed, z0 };
  }
  return out;
}

// أبعاد كتلة متعامدة من أركانها المسماة (على محاور المبنى)
export function boxFrom(meas) {
  const c = {}; for (const e of meas.edges) if (e.name) c[e.name] = e;
  const d2 = (a, b) => Math.hypot(a.p[0] - b.p[0], a.p[1] - b.p[1]);
  const W = [], D = [], H = [];
  if (c.FL && c.FR) W.push(d2(c.FL, c.FR)); if (c.BL && c.BR) W.push(d2(c.BL, c.BR));
  if (c.FR && c.BR) D.push(d2(c.FR, c.BR)); if (c.FL && c.BL) D.push(d2(c.FL, c.BL));
  for (const e of meas.edges) if (e.h != null && e.h > 0) H.push(e.h);
  const avg = (a) => a.length ? a.reduce((s, x) => s + x, 0) / a.length : null;
  return { w: avg(W), d: avg(D), h: avg(H), c };
}
// مركز الكتلة من أي ركن ظاهر بعد معرفة العرض والعمق
export function centerFrom(c, w, d) {
  const S = { FL: [1, 1], FR: [-1, 1], BR: [-1, -1], BL: [1, -1] }, acc = [];
  for (const k in S) if (c[k]) acc.push([c[k].p[0] + S[k][0] * w / 2, c[k].p[1] + S[k][1] * d / 2]);
  if (!acc.length) return null;
  return [acc.reduce((s, x) => s + x[0], 0) / acc.length, acc.reduce((s, x) => s + x[1], 0) / acc.length];
}

/* ======== دمج الصور: كل الكتل بالمتر في إطار الكتلة الرئيسية ========
   study = { parts: [{ id, kind, main, on, est: { w, d, h, r, z0 } }], photos: [...], known: [{ part, what: 'w'|'d'|'h', value }] }
   يعيد { parts: [{ id, kind, w, d, h, r, cx, cy, z0, src: { w: 'قيس'|'تقدير', ... } }], photos: [{ cam, s, flip, c0, err }], notes } */
const med = (a) => { const b = a.filter(x => x != null && isFinite(x)).sort((x, y) => x - y); if (!b.length) return null; const m = b.length >> 1; return b.length % 2 ? b[m] : (b[m - 1] + b[m]) / 2; };


// كتلة تقف على أخرى تبقى فوقها: مركزها داخل مسقط الكتلة التحتية (مطروحًا منه نصف عرضها أو نصف قطرها)
function seatOn(parts, study) {
  const byId = Object.fromEntries(study.parts.map(p => [p.id, p]));
  for (const p of parts) {
    const sp = byId[p.id]; if (!sp?.on) continue;
    const par = parts.find(q => q.id === sp.on); if (!par || !(par.w > 0)) continue;
    const hx = Math.max(0, par.w / 2 - (p.r || (p.w || 0) / 2)), hy = Math.max(0, (par.d || 0) / 2 - (p.r || (p.d || 0) / 2));
    const cx = Math.min(par.cx + hx, Math.max(par.cx - hx, p.cx || 0)), cy = Math.min(par.cy + hy, Math.max(par.cy - hy, p.cy || 0));
    if (cx !== p.cx || cy !== p.cy) { p.cx = cx; p.cy = cy; if (p.src) p.src.pos = 'مضبوط على ما تحته'; }
  }
}

export function fuse(study) {
  const parts = study.parts, byId = Object.fromEntries(parts.map(p => [p.id, p]));
  const main = parts.find(p => p.main) || parts[0];
  const order = []; const seen = new Set();
  const visit = (p) => { if (!p || seen.has(p.id)) return; seen.add(p.id); if (p.on) visit(byId[p.on]); order.push(p); };
  visit(main); parts.forEach(visit);
  const notes = [];
  const P = [];
  // ١) كل صورة: الكاميرا، ثم القياس بالترتيب (الكتلة على أخرى تبدأ من أعلاها)
  for (const ph of study.photos) {
    if (!ph.marks?.length) continue;
    const cam = solveCamera(ph, main.id);
    if (!cam.ok) { notes.push({ photo: ph.id, msg: cam.why }); continue; }
    const meas = {}, hU = {};
    for (const p of order) {
      const mk = ph.marks.filter(m => m.part === p.id); if (!mk.length) continue;
      let z0 = 0;
      if (p.on) { if (hU[p.on] == null) continue; z0 = hU[p.on] + (meas[p.on]?.z0 || 0); }
      else if (p.z0 && p.id !== main.id) continue;   // مرتفعة ولا نعرف ما تحتها في هذه الصورة
      else if (p.id !== main.id) {
        // كتلة بجوار كتلة قيست، تشترك معها في حافة رأسية في الصورة: تقف حيث تقف تلك الحافة. قدمها على تلك الحافة
        // يعطي منسوب بدايتها (كتلة مرفوعة فوق دور زجاجي أو بروز علوي)، بدل افتراض أنها على الأرض فتُقاس بعيدة جدًا
        const zs = [], tol = 0.012 * Math.max(ph.w, ph.h);
        for (const m0 of mk) for (const e of m0.edges || []) {
          if (!e.b) continue;
          for (const q of order) {
            if (q === p || !meas[q.id] || q.kind === 'dome' || q.kind === 'cone') continue;
            for (const mq of ph.marks.filter(x => x.part === q.id)) for (const E of mq.edges || []) {
              if (!E.b || Math.abs(E.b[0] - e.b[0]) > tol) continue;
              const zq = meas[q.id].z0 || 0, XbE = onPlane(E.b, cam, zq); if (!XbE) continue;
              const dzv = heightAbove(XbE, e.b, cam); if (dzv != null && isFinite(dzv)) zs.push(zq + dzv);
            }
          }
        }
        if (zs.length) { const zm = med(zs); if (zm > 0.05) z0 = zm; }
      }
      const m = measurePhoto({ ...ph, marks: mk }, cam, () => z0)[p.id];
      if (!m) continue;
      meas[p.id] = m;
      if (m.edges) { const b = boxFrom(m); meas[p.id].box = b; hU[p.id] = b.h; } else hU[p.id] = m.h;
    }
    if (!meas[main.id]?.box) { notes.push({ photo: ph.id, msg: 'لم تُحدَّد الكتلة الرئيسية في هذه الصورة' }); continue; }
    // اتجاه المحاور حسب أسماء الأركان (صورة من الخلف تقلب المحورين)
    const c = meas[main.id].box.c; let flip = 1;
    const chk = (a, b, ax, sg) => { if (c[a] && c[b]) flip = Math.sign((c[b].p[ax] - c[a].p[ax]) * sg) || 1; };
    chk('BR', 'BL', 0, -1); chk('FR', 'BR', 1, 1); chk('BL', 'FL', 1, -1); chk('FL', 'FR', 0, 1);
    if (flip < 0) for (const id in meas) { const m = meas[id]; if (m.edges) m.edges.forEach(e => { e.p = [-e.p[0], -e.p[1], e.p[2]]; }); if (m.center) m.center = [-m.center[0], -m.center[1]]; }
    // المقياس من المقاسات المعروفة الموجودة في هذه الصورة
    const sc = [];
    for (const k of study.known || []) {
      const m = meas[k.part]; if (!m || !(k.value > 0)) continue;
      const v = m.box ? m.box[k.what] : (k.what === 'h' ? m.h : k.what === 'w' || k.what === 'd' ? m.r * 2 : null);
      if (v > 0) sc.push(k.value / v);
    }
    P.push({ ph, cam, meas, flip, s: sc.length ? med(sc) : null });
  }
  if (!P.length) return { parts: [], photos: [], notes: notes.concat({ msg: 'لا توجد صورة قابلة للقياس بعد' }) };
  // لا صورة عُرف بعدها البؤري (من الكاميرا أو من نقطتي تلاشٍ): العروض والأعماق على طول المنظور تقريبية، والارتفاع وحده لا يصححها
  if (P.every(x => !String(x.cam.how || '').startsWith('من') && !x.ph.focal) && !(study.known || []).some(k => k.what === 'w' || k.what === 'd'))
    notes.push({ msg: 'العروض تقريبية: الصور لا تُظهر ركنًا يعطي البعد البؤري للكاميرا. أدخل عرض واجهة واحدة معروفًا، أو أضف صورة لركن يظهر فيه وجهان، أو صورة أصلية من الكاميرا (فيها بياناتها).', need: 'known' });
  // ٢) صور بلا مقاس معروف: مقياسها من ارتفاع الكتلة الرئيسية المدمج
  const Hm = med(P.filter(x => x.s).map(x => x.meas[main.id].box.h * x.s));
  let scaled = P.some(x => x.s);
  const estH = main.est?.h;
  for (const x of P) if (!x.s) {
    const hu = x.meas[main.id].box.h;
    if (Hm) x.s = Hm / hu;
    else if (estH && hu) { x.s = estH / hu; x.estScale = true; }
    // nothing known at all: the camera at eye height (1.6 m, the unit of the camera's frame is its height)
    else { x.s = 1.6; x.estScale = true; x.eye = true; }
  }
  if (!scaled) notes.push({ msg: estH ? 'لا يوجد مقاس معروف: المقاسات من الارتفاع المقدّر للكتلة الرئيسية، أدخل مقاسًا واحدًا لتصبح حقيقية' : 'لا يوجد مقاس معروف: المقاسات تقديرية على أن الصورة التُقطت من ارتفاع العين (1.6 م)، أدخل مقاسًا واحدًا لتصبح حقيقية', need: 'known' });
  // ٣) الأبعاد المدمجة
  const res = {};
  for (const p of order) {
    const W = [], D = [], H = [], R = [];
    for (const x of P) {
      const m = x.meas[p.id]; if (!m || !x.s) continue;
      if (m.box) { if (m.box.w) W.push(m.box.w * x.s); if (m.box.d) D.push(m.box.d * x.s); if (m.box.h) H.push(m.box.h * x.s); }
      if (m.kind === 'cylinder' && m.edges?.length >= 2) { const a = m.edges[0].p, b = m.edges[m.edges.length - 1].p; R.push(Math.hypot(a[0] - b[0], a[1] - b[1]) / 2 * x.s); }
      if (m.r) R.push(m.r * x.s); if (m.h != null && !m.box) H.push(m.h * x.s);
    }
    const e = p.est || {}, src = {};
    const pick = (arr, est, k) => { const v = med(arr); src[k] = v != null ? 'قيس' : (est != null ? 'تقدير' : 'ناقص'); return v ?? est ?? null; };
    res[p.id] = { id: p.id, kind: p.kind || 'block', w: pick(W, e.w, 'w'), d: pick(D, e.d, 'd'), h: pick(H, e.h, 'h'), r: pick(R, e.r, 'r'), src, nPh: P.filter(x => x.meas[p.id]).length };
    // قياس غير معقول (بُعد أكبر من ثلاثة أضعاف تقديره أو أصغر من ثلثه، أو كتلة أرقّ من 4٪ من ارتفاعها): الغالب
    // أن أسماء أوجهها أو أركانها في الصورة خاطئة، فيُستخدم التقدير ويُطلب مراجعتها بدل إخراج كتلة مستحيلة
    { const rr = res[p.id]; let bad = false;
      for (const k of ['w', 'd', 'h']) {
        const v = rr[k], ev = e[k]; if (src[k] !== 'قيس' || !(v > 0)) continue;
        const thin = k !== 'h' && rr.h > 0 && v < 0.04 * rr.h;
        if ((ev > 0 && (v / ev > 3 || v / ev < 1 / 3)) || thin) { rr[k] = ev > 0 ? ev : rr[k]; src[k] = 'تقدير'; bad = true; }
      }
      if (bad) { rr.implausible = true; notes.push({ part: p.id, msg: 'قياس «' + (p.name || p.id) + '» من الصور غير معقول، فاستُخدم التقدير: راجع أسماء أوجهها وأركانها في «تحديد الأركان».', need: 'marks' }); } }
  }
  // ٤) المواقع بالنسبة لمركز الكتلة الرئيسية
  const mr = res[main.id];
  for (const x of P) {
    const mb = x.meas[main.id].box;
    x.c0 = centerFrom(mb.c, (mr.w || 0) / x.s, (mr.d || 0) / x.s);
  }
  for (const p of order) {
    const r = res[p.id], X = [], Y = [];
    for (const x of P) {
      const m = x.meas[p.id]; if (!m || !x.s || !x.c0) continue;
      let c = null;
      if (m.box) c = (p.kind === 'cylinder') ? null : centerFrom(m.box.c, (r.w || 0) / x.s, (r.d || 0) / x.s);
      if (!c && m.edges?.length) { const a = m.edges[0].p, b = m.edges[m.edges.length - 1].p; c = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]; }
      if (!c && m.center) c = m.center;
      if (c) { X.push((c[0] - x.c0[0]) * x.s); Y.push((c[1] - x.c0[1]) * x.s); }
    }
    r.cx = p.id === main.id ? 0 : med(X) ?? p.est?.cx ?? null;
    r.cy = p.id === main.id ? 0 : med(Y) ?? p.est?.cy ?? null;
    r.src.pos = p.id === main.id || X.length ? 'قيس' : (p.est?.cx != null ? 'تقدير' : 'ناقص');
    // موقع بعيد جدًا عن الكتلة الرئيسية، أو لكتلة قياسها غير معقول: الموقع من التقدير بالنسبة للكتلة الرئيسية
    { const ext = Math.max(mr.w || 0, mr.d || 0, mr.h || 0, 1), ec = p.est || {}, me = main.est || {};
      if (p.id !== main.id && (r.implausible || Math.hypot(r.cx || 0, r.cy || 0) > 3 * ext) && ec.cx != null) {
        r.cx = ec.cx - (me.cx || 0); r.cy = (ec.cy || 0) - (me.cy || 0); r.src.pos = 'تقدير';
      } }
    // a ground mass whose foot was found on a neighbour's edge starts where it was measured
    const Z0 = P.filter(x => x.meas[p.id] && x.s && x.meas[p.id].z0 > 0).map(x => x.meas[p.id].z0 * x.s);
    r.z0 = p.on && res[p.on] ? (res[p.on].z0 || 0) + (res[p.on].h || 0) : (Z0.length ? med(Z0) : (p.est?.z0 || 0));
  }
  // ٥) دقة المطابقة: إسقاط النموذج المدمج على كل صورة ومقارنته بالعلامات
  let errS = 0, errN = 0;
  for (const x of P) {
    const toPh = (q) => { const u = [q[0] / x.s + x.c0[0], q[1] / x.s + x.c0[1], q[2] / x.s]; return project(x.flip < 0 ? [-u[0], -u[1], u[2]] : u, x.cam); };
    let e = 0, n = 0, ext = 0;
    for (const mk of x.ph.marks) {
      const r = res[mk.part]; if (!r || r.w == null || !mk.edges) continue;
      const names = mk.kind === 'cylinder' ? null : (mk.faces ? cornerNamesSafe(mk) : null);
      const S = { FL: [-1, -1], FR: [1, -1], BR: [1, 1], BL: [-1, 1] };
      mk.edges.forEach((ed, i) => {
        const nm = names?.[i]; if (!nm || !S[nm]) return;
        const gx = r.cx + S[nm][0] * r.w / 2, gy = r.cy + S[nm][1] * (r.d || 0) / 2;
        for (const [pt, z] of [[ed.b, r.z0 || 0], [ed.t, (r.z0 || 0) + (r.h || 0)]]) {
          if (!pt) continue; const q = toPh([gx, gy, z]); if (!q) continue;
          e += Math.hypot(q[0] - pt[0], q[1] - pt[1]); n++;
        }
      });
      const b = mk.edges.flatMap(ed => [ed.b, ed.t]).filter(Boolean);
      if (b.length) { const xs = b.map(p => p[0]), ys = b.map(p => p[1]); ext = Math.max(ext, Math.max(...xs) - Math.min(...xs), Math.max(...ys) - Math.min(...ys)); }
    }
    x.err = n ? e / n : null; x.ext = ext;
    if (n && ext) { errS += (e / n) / ext; errN++; }
  }
  const acc = errN ? Math.max(0, Math.min(100, 100 * (1 - 4 * errS / errN))) : null;
  const outParts = order.map(p => res[p.id]); seatOn(outParts, study);
  return { parts: outParts, photos: P, notes, accuracy: acc, mainId: main.id };
}
function cornerNamesSafe(mk) { return cornerNames(mk.faces || [], mk.edges.length); }

/* ======== التحسين الشامل (Bundle adjustment): كل الكاميرات وكل الكتل معًا بأقل خطأ إسقاط ======== */
function rotVec(R, w) {
  // R = [dx, dy, dz] (محاور العالم في إحداثيات الكاميرا)؛ تدوير صغير w حول محاور الكاميرا
  const th = Math.hypot(w[0], w[1], w[2]); if (th < 1e-12) return R;
  const k = V.mul(w, 1 / th), c = Math.cos(th), s = Math.sin(th);
  const rot = (v) => V.add(V.add(V.mul(v, c), V.mul(V.cross(k, v), s)), V.mul(k, V.dot(k, v) * (1 - c)));
  return R.map(rot);
}
export function refine(study, F, iters = 25) {
  if (!F?.photos?.length || !F.parts?.length) return F;
  const blocks = F.parts.filter(p => p.kind === 'block' || p.kind === 'tower');
  const bi = Object.fromEntries(blocks.map((p, i) => [p.id, i]));
  const byId = Object.fromEntries(study.parts.map(p => [p.id, p]));
  // المعاملات: لكل كتلة w d h cx cy، ولكل صورة f wx wy wz Cx Cy Cz
  const x0 = [];
  for (const p of blocks) x0.push(p.w || 1, p.d || 1, p.h || 1, p.cx || 0, p.cy || 0);
  const nB = x0.length;
  const camBase = [];
  for (const ph of F.photos) {
    const fl = ph.flip < 0 ? -1 : 1;
    camBase.push({ R: [ph.cam.dx, ph.cam.dy, ph.cam.dz].map(v => v.slice()), fl, K: ph.cam.K });
    x0.push(ph.cam.K.f, 0, 0, 0, -ph.c0[0] * ph.s, -ph.c0[1] * ph.s, ph.s);
  }
  const obs = [];
  const S = { FL: [-1, -1], FR: [1, -1], BR: [1, 1], BL: [-1, 1] };
  F.photos.forEach((ph, pi) => {
    for (const mk of ph.ph.marks) {
      if (bi[mk.part] == null || !mk.edges) continue;
      const names = cornerNames(mk.faces || [], mk.edges.length);
      mk.edges.forEach((ed, i) => { if (S[names[i]]) { if (ed.b) obs.push({ pi, b: bi[mk.part], c: names[i], top: 0, u: ed.b }); if (ed.t) obs.push({ pi, b: bi[mk.part], c: names[i], top: 1, u: ed.t }); } });
    }
  });
  if (obs.length < 8) return F;
  const mainI = bi[F.mainId];
  // ارتفاع قاعدة الكتلة من الكتل التي تحتها (حلقة خاطئة في «تقف على» لا تُدخل في دوران بلا نهاية)
  // a mass on the ground starts at its measured base (a mass raised over a glazed ground floor keeps its height)
  const base0 = Object.fromEntries(F.parts.map(p => [p.id, byId[p.id]?.on ? 0 : (p.z0 || 0)]));
  const zOf = (x, id, dep = 0) => { const p = byId[id]; if (dep > 12 || !p?.on || bi[p.on] == null) return base0[id] || 0; return zOf(x, p.on, dep + 1) + x[bi[p.on] * 5 + 2]; };
  const ids = blocks.map(p => p.id);
  const resid = (x) => {
    const r = [];
    const cams = F.photos.map((ph, pi) => { const o = nB + pi * 7; return { R: rotVec(camBase[pi].R, [x[o + 1], x[o + 2], x[o + 3]]), f: x[o], C: [x[o + 4], x[o + 5], x[o + 6]], fl: camBase[pi].fl, K: camBase[pi].K }; });
    for (const ob of obs) {
      const o = ob.b * 5, cx = ob.b === mainI ? 0 : x[o + 3], cy = ob.b === mainI ? 0 : x[o + 4];
      const z = zOf(x, ids[ob.b]) + (ob.top ? x[o + 2] : 0);
      const q = [cx + S[ob.c][0] * x[o] / 2, cy + S[ob.c][1] * x[o + 1] / 2, z];
      const cm = cams[ob.pi], qq = [q[0] * cm.fl, q[1] * cm.fl, q[2]];
      const d = V.sub(qq, [cm.C[0] * cm.fl, cm.C[1] * cm.fl, cm.C[2]]);
      const X = V.add(V.add(V.mul(cm.R[0], d[0]), V.mul(cm.R[1], d[1])), V.mul(cm.R[2], d[2]));
      if (X[2] < 1e-3) { r.push(500, 500); continue; }
      r.push(cm.K.px + cm.f * X[0] / X[2] - ob.u[0], cm.K.py + cm.f * X[1] / X[2] - ob.u[1]);
    }
    // الأبعاد موجبة دائمًا (نقاط متناقضة لا تقلب الكتلة)
    for (let i = 0; i < blocks.length; i++) for (let j = 0; j < 3; j++) { const v = x[i * 5 + j]; if (v < 0.5) r.push((0.5 - v) * 1000); }
    // بُعد لم تُظهره الصور (عمق كتلة لا يُرى إلا وجهها) يبقى قريبًا من تقديره، فلا ينكمش إلى الصفر لأن النقاط لا تحدده
    blocks.forEach((p, i) => ['w', 'd', 'h'].forEach((k, j) => { if (p.src?.[k] === 'تقدير' && p[k] > 0) r.push((x[i * 5 + j] - p[k]) * 20); }));
    // المقاسات المعروفة تثبّت المقياس
    for (const k of study.known || []) { const i = bi[k.part], j = { w: 0, d: 1, h: 2 }[k.what]; if (i != null && j != null && k.value > 0) r.push((x[i * 5 + j] - k.value) * 200); }
    // صورة بلا مقاس معروف لا تغيّر مقياسها كثيرًا عن البداية
    if (!(study.known || []).length) { const i = mainI; r.push((x[i * 5 + 2] - (F.parts.find(p => p.id === F.mainId).h || 1)) * 200); }
    return r;
  };
  let x = x0.slice(), r = resid(x), cost = r.reduce((s, v) => s + v * v, 0), lam = 1e-2;
  const n = x.length;
  for (let it = 0; it < iters; it++) {
    const J = [];
    for (let j = 0; j < n; j++) { const h = Math.max(1e-6, Math.abs(x[j]) * 1e-6); const xp = x.slice(); xp[j] += h; const rp = resid(xp); J.push(rp.map((v, i) => (v - r[i]) / h)); }
    // (JᵀJ + λ diag) Δ = -Jᵀ r
    const A = Array.from({ length: n }, () => new Float64Array(n)), g = new Float64Array(n);
    for (let a = 0; a < n; a++) { for (let b = a; b < n; b++) { let s = 0; const Ja = J[a], Jb = J[b]; for (let i = 0; i < r.length; i++) s += Ja[i] * Jb[i]; A[a][b] = A[b][a] = s; } let s = 0; for (let i = 0; i < r.length; i++) s += J[a][i] * r[i]; g[a] = -s; }
    let improved = false;
    for (let tries = 0; tries < 8 && !improved; tries++) {
      const M = A.map((row, i) => { const c = Float64Array.from(row); c[i] += lam * (row[i] || 1); return c; });
      const dx = solveLin(M, g.slice()); if (!dx) { lam *= 10; continue; }
      const xn = x.map((v, i) => v + dx[i]), rn = resid(xn), cn = rn.reduce((s, v) => s + v * v, 0);
      if (cn < cost) { x = xn; r = rn; improved = cost - cn > 1e-9 * cost; cost = cn; lam = Math.max(1e-7, lam / 5); improved = true; } else lam *= 10;
    }
    if (!improved) break;
  }
  // النتيجة، إلا إن خرجت غير معقولة (نقاط متناقضة): تبقى قيم الدمج الأولى
  const ext0 = Math.max(...blocks.map(p => Math.max(p.w || 0, p.d || 0, p.h || 0)), 1);
  const bad = blocks.some((p, i) => [0, 1, 2].some(j => !(x[i * 5 + j] > 0.3) || x[i * 5 + j] > ext0 * 4) || Math.abs(x[i * 5 + 3]) > ext0 * 3 || Math.abs(x[i * 5 + 4]) > ext0 * 3);
  if (bad) { F.refined = false; F.notes.push({ msg: 'نقاط بعض الكتل متناقضة فلم يكتمل التحسين الشامل: راجع النقاط المظللة بالأحمر في «تحديد الأركان».' }); return F; }
  blocks.forEach((p, i) => { p.w = x[i * 5]; p.d = x[i * 5 + 1]; p.h = x[i * 5 + 2]; if (p.id !== F.mainId) { p.cx = x[i * 5 + 3]; p.cy = x[i * 5 + 4]; } });
  for (let pass = 0; pass < 4; pass++) for (const p of F.parts) { const sp = byId[p.id]; if (sp?.on && sp.on !== p.id) { const par = F.parts.find(q => q.id === sp.on); if (par) p.z0 = (par.z0 || 0) + (par.h || 0); } }
  seatOn(F.parts, study);
  const rr = resid(x).slice(0, obs.length * 2);
  F.rmsPx = Math.sqrt(rr.reduce((s, v) => s + v * v, 0) / Math.max(1, rr.length / 2));
  F.refined = true;
  // الدقة: متوسط الخطأ نسبةً إلى حجم المبنى في كل صورة
  let a = 0, c = 0;
  F.photos.forEach((ph, pi) => { const idx = obs.map((o, k) => o.pi === pi ? k : -1).filter(k => k >= 0); if (!idx.length || !ph.ext) return; const e = idx.reduce((s, k) => s + Math.hypot(rr[2 * k], rr[2 * k + 1]), 0) / idx.length; ph.err = e; a += e / ph.ext; c++; });
  if (c) F.accuracy = Math.max(0, Math.min(100, 100 * (1 - 4 * a / c)));
  F.camX = F.photos.map((ph, pi) => { const o = nB + pi * 7; return { R: rotVec(camBase[pi].R, [x[o + 1], x[o + 2], x[o + 3]]), f: x[o], C: [x[o + 4], x[o + 5], x[o + 6]], fl: camBase[pi].fl, K: camBase[pi].K }; });
  return F;
}
function solveLin(A, b) {
  const n = b.length;
  for (let i = 0; i < n; i++) {
    let p = i; for (let k = i + 1; k < n; k++) if (Math.abs(A[k][i]) > Math.abs(A[p][i])) p = k;
    if (Math.abs(A[p][i]) < 1e-14) return null;
    [A[i], A[p]] = [A[p], A[i]]; [b[i], b[p]] = [b[p], b[i]];
    for (let k = i + 1; k < n; k++) { const f = A[k][i] / A[i][i]; if (!f) continue; for (let j = i; j < n; j++) A[k][j] -= f * A[i][j]; b[k] -= f * b[i]; }
  }
  const x = new Array(n).fill(0);
  for (let i = n - 1; i >= 0; i--) { let s = b[i]; for (let j = i + 1; j < n; j++) s -= A[i][j] * x[j]; x[i] = s / A[i][i]; }
  return x;
}
// إسقاط نقطة من النموذج (بالمتر) على صورة بعد التحسين
export function projectModel(F, pi, q) {
  const cm = F.camX?.[pi];
  if (!cm) { const ph = F.photos[pi]; const u = [q[0] / ph.s + ph.c0[0], q[1] / ph.s + ph.c0[1], q[2] / ph.s]; return project(ph.flip < 0 ? [-u[0], -u[1], u[2]] : u, ph.cam); }
  const qq = [q[0] * cm.fl, q[1] * cm.fl, q[2]], d = V.sub(qq, [cm.C[0] * cm.fl, cm.C[1] * cm.fl, cm.C[2]]);
  const X = V.add(V.add(V.mul(cm.R[0], d[0]), V.mul(cm.R[1], d[1])), V.mul(cm.R[2], d[2]));
  return X[2] > 1e-3 ? [cm.K.px + cm.f * X[0] / X[2], cm.K.py + cm.f * X[1] / X[2]] : null;
}
