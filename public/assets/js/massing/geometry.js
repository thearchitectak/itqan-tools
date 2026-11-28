// مولّد الكتلة المعمارية: يبني المبنى من المعاملات (الشكل والطوابق والواجهات والكاسرات والسقف والمدخل) كهندسة three.js مدمجة حسب الخامة.
// الإحداثيات بالمتر: x يمين، y أعلى، z نحو الأمام (الواجهة الأمامية تواجه +z).

/* ---------------- أدوات عامة ---------------- */
export function rng(seed) { let s = (seed >>> 0) || 1; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }
const area = (pts) => { let a = 0; for (let i = 0; i < pts.length; i++) { const [x1, z1] = pts[i], [x2, z2] = pts[(i + 1) % pts.length]; a += x1 * z2 - x2 * z1; } return a / 2; };
export const polyArea = (fp) => Math.abs(area(fp.outer)) - (fp.holes || []).reduce((s, h) => s + Math.abs(area(h)), 0);
function inPoly(pts, x, z) { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, zi] = pts[i], [xj, zj] = pts[j]; if (((zi > z) !== (zj > z)) && (x < (xj - xi) * (z - zi) / (zj - zi) + xi)) c = !c; } return c; }
const inFoot = (fp, x, z) => inPoly(fp.outer, x, z) && !(fp.holes || []).some(h => inPoly(h, x, z));
const xf = (pts, s, rot, cx = 0, cz = 0) => { const c = Math.cos(rot), sn = Math.sin(rot); return pts.map(([x, z]) => { x = (x - cx) * s; z = (z - cz) * s; return [x * c - z * sn + cx, x * sn + z * c + cz]; }); };

/* ---------------- المسقط (البصمة) ---------------- */
// يعيد { outer: [[x,z]...], holes: [[...]] } متمركزًا حول الأصل
export function footprint(P, W = P.width, D = P.depth) {
  const w = W / 2, d = D / 2, a = Math.min(P.wing, W * 0.45, D * 0.45);
  switch (P.shape) {
    case 'L': return { outer: [[-w, d], [w, d], [w, d - a], [-w + a, d - a], [-w + a, -d], [-w, -d]] };
    case 'U': return { outer: [[-w, d], [w, d], [w, -d], [w - a, -d], [w - a, d - a], [-w + a, d - a], [-w + a, -d], [-w, -d]] };
    case 'T': { const s = Math.min(a, W) / 2; return { outer: [[-s, d], [s, d], [s, -d + a], [w, -d + a], [w, -d], [-w, -d], [-w, -d + a], [-s, -d + a]] }; }
    case 'H': { const b = a / 2; return { outer: [[-w, d], [-w + a, d], [-w + a, b], [w - a, b], [w - a, d], [w, d], [w, -d], [w - a, -d], [w - a, -b], [-w + a, -b], [-w + a, -d], [-w, -d]] }; }
    case 'O': return { outer: [[-w, d], [w, d], [w, -d], [-w, -d]], holes: [[[-w + a, d - a], [-w + a, -d + a], [w - a, -d + a], [w - a, d - a]]] };
    case 'circle': { const n = Math.max(12, P.segments | 0), out = []; for (let i = 0; i < n; i++) { const t = i / n * Math.PI * 2; out.push([Math.sin(t) * w, Math.cos(t) * d]); } return { outer: out }; }
    case 'tri': return { outer: [[0, -d], [w, d], [-w, d]] };
    default: return { outer: [[-w, d], [w, d], [w, -d], [-w, -d]] };
  }
}
// مسقط كل طابق (البوديوم والبرج، والتراجعات، والتدرج، والالتواء)
export function floorPlans(P) {
  const n = Math.max(1, P.floors | 0), plans = [];
  const base = footprint(P);
  for (let i = 0; i < n; i++) {
    let fp = base;
    if (P.podium > 0 && i >= P.podium) {
      const tw = P.width * P.towerW / 100, td = P.depth * P.towerD / 100;
      fp = footprint({ ...P, shape: P.towerShape || 'rect' }, tw, td);
      const off = (P.depth - td) / 2 * (P.towerPos / 100);
      fp = { outer: fp.outer.map(([x, z]) => [x, z - off]), holes: fp.holes?.map(h => h.map(([x, z]) => [x, z - off])) };
    }
    // التراجع المتدرج للواجهة الأمامية (مدرجات)
    if (P.stepEvery > 0 && P.stepDepth > 0) {
      const k = Math.floor(i / P.stepEvery);
      if (k > 0) { const dz = k * P.stepDepth; const zmin = Math.min(...fp.outer.map(p => p[1])); fp = { outer: fp.outer.map(([x, z]) => [x, Math.max(zmin + 1, z - (z > zmin + 0.01 ? dz : 0))]), holes: fp.holes }; }
    }
    const t = n > 1 ? i / (n - 1) : 0, s = 1 - (1 - P.taper / 100) * t, rot = (P.twist * Math.PI / 180) * t;
    if (s !== 1 || rot) fp = { outer: xf(fp.outer, s, rot), holes: fp.holes?.map(h => xf(h, s, rot)) };
    // الطابق الأخير المرتد (بنتهاوس)
    if (P.penthouse && i === n - 1 && n > 1) fp = { outer: xf(fp.outer, P.penthouseScale / 100, 0), holes: fp.holes?.map(h => xf(h, P.penthouseScale / 100, 0)) };
    plans.push(fp);
  }
  return plans;
}
export const levelOf = (P, i) => (i === 0 ? 0 : P.groundH + (i - 1) * P.floorH) + P.plinth;
export const heightOf = (P, i) => (i === 0 ? P.groundH : P.floorH);

/* ---------------- البناء ---------------- */
// يُرجع Map: اسم الخامة ← [BufferGeometry...] ثم يُدمج في الواجهة
export function buildBuilding(T, P) {
  const B = new Map(), add = (mat, g) => { if (!B.has(mat)) B.set(mat, []); B.get(mat).push(g.index ? g.toNonIndexed() : g); };
  const R = rng(P.seed || 7), up = new T.Vector3(0, 1, 0), M = new T.Matrix4();
  // صندوق موجّه على حافة: t على طول الحافة، y ارتفاع، off إزاحة عمودية على الواجهة (موجب = للخارج)
  const ebox = (mat, E, t0, t1, y0, y1, off0, off1) => {
    const len = t1 - t0, hh = y1 - y0, th = off1 - off0; if (len <= 0.001 || hh <= 0.001 || th <= 0.0005) return;
    const g = new T.BoxGeometry(len, hh, th);
    const c = E.a.clone().addScaledVector(E.u, (t0 + t1) / 2).addScaledVector(E.n, (off0 + off1) / 2); c.y = (y0 + y1) / 2;
    M.makeBasis(E.u, up, E.n).setPosition(c); g.applyMatrix4(M); add(mat, g);
  };
  const cyl = (mat, x, z, y0, y1, r) => { const g = new T.CylinderGeometry(r, r, y1 - y0, 16); g.translate(x, (y0 + y1) / 2, z); add(mat, g); };
  const slabGeo = (fp, y, th, mat) => {
    const sh = new T.Shape(fp.outer.map(([x, z]) => new T.Vector2(x, -z)));
    for (const hl of fp.holes || []) sh.holes.push(new T.Path(hl.map(([x, z]) => new T.Vector2(x, -z))));
    const g = new T.ExtrudeGeometry(sh, { depth: th, bevelEnabled: false, curveSegments: 1 }); g.rotateX(-Math.PI / 2); g.translate(0, y, 0); add(mat, g);
  };
  // حواف المسقط مع اتجاه الخارج لكل حافة
  const edgesOf = (fp) => {
    const out = [];
    for (const ring of [fp.outer, ...(fp.holes || [])]) for (let i = 0; i < ring.length; i++) {
      const [x1, z1] = ring[i], [x2, z2] = ring[(i + 1) % ring.length], L = Math.hypot(x2 - x1, z2 - z1); if (L < 0.05) continue;
      const u = new T.Vector3((x2 - x1) / L, 0, (z2 - z1) / L); let n = new T.Vector3(u.z, 0, -u.x);
      const mx = (x1 + x2) / 2, mz = (z1 + z2) / 2; if (inFoot(fp, mx + n.x * 0.05, mz + n.z * 0.05)) n.negate();
      // نعكس الحافة إن لزم حتى يكون (u, أعلى, n) نظامًا يمينيًا
      let a = new T.Vector3(x1, 0, z1); if (new T.Vector3().crossVectors(u, up).dot(n) < 0) { a = new T.Vector3(x2, 0, z2); u.negate(); }
      const side = n.z > 0.7 ? 'front' : n.z < -0.7 ? 'back' : n.x > 0.7 ? 'right' : n.x < -0.7 ? 'left' : 'other';
      out.push({ a, u, n, L, side, hole: ring !== fp.outer });
    }
    return out;
  };
  const sideOn = (sel, E) => sel === 'all' || (sel === 'front' && E.side === 'front') || (sel === 'fb' && (E.side === 'front' || E.side === 'back')) || (sel === 'sides' && (E.side === 'left' || E.side === 'right')) || (sel === 'nofront' && E.side !== 'front');

  const plans = floorPlans(P), n = plans.length, wt = P.wallT, slabT = P.slabT;
  // القاعدة (البلنث)
  if (P.plinth > 0) slabGeo(plans[0], 0, P.plinth, 'plinth');
  // المدخل: على أطول حافة أمامية في الطابق الأرضي
  const gEdges = edgesOf(plans[0]);
  const frontE = gEdges.filter(e => !e.hole).sort((a, b) => (b.n.z - a.n.z) * 100 + (b.L - a.L))[0];
  const entT = frontE ? [frontE.L * P.entPos / 100 - P.entW / 2, frontE.L * P.entPos / 100 + P.entW / 2] : [0, 0];
  const inEnt = (E, f, t0, t1) => P.entType !== 'none' && E === frontE && (f === 0 || (f === 1 && P.entType === 'double')) && t1 > entT[0] && t0 < entT[1];

  for (let f = 0; f < n; f++) {
    const fp = plans[f], y = levelOf(P, f), fh = heightOf(P, f), yTop = y + fh;
    const edges = f === 0 ? gEdges : edgesOf(fp);
    const isG = f === 0, gType = isG ? P.groundType : null;
    // البلاطة السفلية للطابق
    slabGeo(fp, y, slabT, isG ? 'plinth' : 'slab');
    for (const E of edges) {
      if (f === 1 && P.entType === 'double' && E === frontE) {} // تُعالج داخل حلقة الفتحات
      // بروز حافة البلاطة (أحزمة أفقية)
      if (P.bandOut > 0 && !isG) ebox('band', E, -P.bandOut * 0, E.L, y, y + slabT + 0.05, 0, P.bandOut);
      const type = isG ? (gType === 'same' ? P.facade : gType) : P.facade;
      const bays = Math.max(1, Math.round(E.L / P.bay)), bw = E.L / bays;
      const y0 = y + slabT, y1 = yTop;
      const sill = Math.min(P.sill, fh - 0.8), head = Math.min(fh - 0.25, sill + P.winH);
      // واجهة ستارية زجاجية أو محل تجاري
      const glassBay = (t0, t1, yy0, yy1, recess = P.reveal) => {
        ebox('glass', E, t0, t1, yy0, yy1, -recess - 0.02, -recess);
        ebox('mullion', E, t0 - 0.03, t0 + 0.03, yy0, yy1, -recess - 0.03, -recess + 0.09);
      };
      if (E.L < Math.min(1.2, P.bay * 0.4) || type === 'solid') { ebox('wall', E, 0, E.L, y0, y1, -wt, 0); continue; }
      if (type === 'pilotis') { for (let b = 0; b <= bays; b++) { const p = E.a.clone().addScaledVector(E.u, b * bw).addScaledVector(E.n, -0.5); cyl('wall', p.x, p.z, y0, y1, 0.22); } ebox('glass', E, 0, E.L, y0, y1, -3.02, -3); continue; }
      if (type === 'curtain' || type === 'shop') {
        for (let b = 0; b < bays; b++) { const t0 = b * bw, t1 = t0 + bw; if (inEnt(E, f, t0, t1)) continue; glassBay(t0, t1, y0, y1, type === 'shop' ? 0.3 : 0.08); if (type === 'curtain' && P.transom) ebox('mullion', E, t0, t1, y0 + 1.05, y0 + 1.11, -0.12, 0); }
        ebox('mullion', E, E.L - 0.03, E.L + 0.03, y0, y1, -0.12, 0);
        if (type === 'curtain') ebox('spandrel', E, 0, E.L, y - 0.02, y0 + 0.05, -0.12, 0.01);
        entrance(E, f, y0, y1); continue;
      }
      if (type === 'arcade') { // رواق: أعمدة في الخارج والزجاج للداخل
        for (let b = 0; b <= bays; b++) ebox('wall', E, b * bw - 0.25, b * bw + 0.25, y0, y1, -wt, 0);
        ebox('wall', E, 0, E.L, y1 - 0.6, y1, -wt, 0);
        for (let b = 0; b < bays; b++) { if (inEnt(E, f, b * bw, b * bw + bw)) continue; glassBay(b * bw + 0.25, b * bw + bw - 0.25, y0, y1 - 0.6, 2.5); }
        ebox('slab', E, 0, E.L, y1 - 0.6, y1 - 0.45, -2.5, -wt);
        entrance(E, f, y0, y1); continue;
      }
      if (type === 'ribbon') { // شريط زجاجي مستمر
        ebox('wall', E, 0, E.L, y0, y0 + sill, -wt, 0); ebox('wall', E, 0, E.L, y0 + head, y1, -wt, 0);
        for (let b = 0; b < bays; b++) { const t0 = b * bw, t1 = t0 + bw; if (inEnt(E, f, t0, t1)) { ebox('wall', E, t0, t1, y0 + sill, y0 + head, -wt, 0); continue; } glassBay(t0, t1, y0 + sill, y0 + head); }
        shading(E, f, 0, E.L, y0 + sill, y0 + head, bays, bw);
        entrance(E, f, y0, y1); continue;
      }
      // نوافذ منفصلة (punched) أو شقوق رأسية أو عشوائية أو متناوبة
      for (let b = 0; b < bays; b++) {
        const t0 = b * bw, t1 = t0 + bw;
        if (inEnt(E, f, t0, t1)) continue;
        let ww = bw * P.winW / 100, wh0 = y0 + sill, wh1 = y0 + head, c = (t0 + t1) / 2;
        if (type === 'slit') { ww = Math.min(bw * 0.8, P.slitW); wh0 = y0 + 0.1; wh1 = y1 - 0.3; }
        if (type === 'random') { ww = bw * (0.3 + R() * 0.5); c = t0 + ww / 2 + 0.2 + R() * Math.max(0, bw - ww - 0.4); }
        const skip = (type === 'checker' && (b + f) % 2 === 1) || (type === 'random' && R() < 0.15);
        if (skip) { ebox('wall', E, t0, t1, y0, y1, -wt, 0); continue; }
        const a0 = Math.max(t0, c - ww / 2), a1 = Math.min(t1, c + ww / 2);
        ebox('wall', E, t0, t1, y0, wh0, -wt, 0); ebox('wall', E, t0, t1, wh1, y1, -wt, 0);
        ebox('wall', E, t0, a0, wh0, wh1, -wt, 0); ebox('wall', E, a1, t1, wh0, wh1, -wt, 0);
        ebox('glass', E, a0, a1, wh0, wh1, -P.reveal - 0.02, -P.reveal);
        if (P.frames > 0) { const fd = P.frames, ft = 0.12; ebox('frame', E, a0 - ft, a1 + ft, wh1, wh1 + ft, 0, fd); ebox('frame', E, a0 - ft, a1 + ft, wh0 - ft, wh0, 0, fd); ebox('frame', E, a0 - ft, a0, wh0, wh1, 0, fd); ebox('frame', E, a1, a1 + ft, wh0, wh1, 0, fd); }
        shading(E, f, a0, a1, wh0, wh1, 1, a1 - a0);
        if (P.mashSides !== 'none' && sideOn(P.mashSides, E) && !isG && R() * 100 < P.mashCover) ebox('mashrabiya', E, a0 - 0.05, a1 + 0.05, wh0 - 0.05, wh1 + 0.05, 0.12, 0.16);
      }
      entrance(E, f, y0, y1);
    }
    // الشرفات
    if (!isG && P.balcony !== 'none') for (const E of edges) {
      if (E.hole || !sideOn(P.balSides, E) || E.L < 2) continue;
      if (P.balcony === 'alternate' && f % 2) continue;
      const bays = Math.max(1, Math.round(E.L / P.bay)), bw = E.L / bays, d = P.balDepth;
      const spans = P.balcony === 'continuous' ? [[0, E.L]] : Array.from({ length: bays }, (_, b) => [b * bw + 0.3, b * bw + bw - 0.3]).filter((_, b) => P.balcony !== 'checker' || (b + f) % 2 === 0);
      for (const [t0, t1] of spans) {
        ebox('slab', E, t0, t1, y, y + slabT, 0, d);
        const rm = P.rail === 'glass' ? 'glass' : P.rail === 'metal' ? 'metal' : 'wall', rt = P.rail === 'metal' ? 0.04 : 0.1;
        if (P.rail === 'metal') { for (let t = t0; t <= t1 + 0.01; t += 0.15) ebox('metal', E, t, t + 0.025, y + slabT, y + slabT + 1.1, d - 0.05, d - 0.025); ebox('metal', E, t0, t1, y + slabT + 1.05, y + slabT + 1.1, d - 0.07, d); }
        else ebox(rm, E, t0, t1, y + slabT, y + slabT + 1.1, d - rt, d);
        if (P.balcony !== 'continuous') { ebox(rm, E, t0, t0 + rt, y + slabT, y + slabT + 1.1, 0, d); ebox(rm, E, t1 - rt, t1, y + slabT, y + slabT + 1.1, 0, d); }
      }
    }
    // زعانف رأسية
    if (P.fins > 0 && !isG) for (const E of edges) {
      if (!sideOn(P.finSides, E)) continue;
      const bays = Math.max(1, Math.round(E.L / P.bay)), bw = E.L / bays, every = Math.max(1, P.finEvery | 0);
      for (let b = 0; b <= bays * every; b++) { const t = b * bw / every; ebox('fin', E, t - 0.08, t + 0.08, y, yTop, 0, P.fins); }
    }
  }

  // الكاسرات (أفقية ومظلات) لكل نافذة
  function shading(E, f, a0, a1, w0, w1) {
    if (f === 0 || !sideOn(P.shadeSides, E)) return;
    if (P.overhang > 0) ebox('metal', E, a0 - 0.2, a1 + 0.2, w1 + 0.05, w1 + 0.15, 0, P.overhang);
    if (P.louvers > 0) { const k = P.louvers | 0; for (let i = 1; i <= k; i++) { const yy = w0 + (w1 - w0) * i / (k + 1); ebox('metal', E, a0, a1, yy - 0.025, yy + 0.025, 0.05, 0.05 + P.louverDepth); } }
    if (P.vlouvers > 0) { const k = P.vlouvers | 0; for (let i = 0; i <= k; i++) { const tt = a0 + (a1 - a0) * i / k; ebox('metal', E, tt - 0.025, tt + 0.025, w0, w1, 0.05, 0.05 + P.louverDepth); } }
  }
  // المدخل في الطابق الأرضي
  function entrance(E, f, y0, y1) {
    if (E !== frontE || P.entType === 'none' || f > 1) return;
    const [t0, t1] = [Math.max(0, entT[0]), Math.min(E.L, entT[1])]; if (t1 - t0 < 0.5) return;
    if (f === 1) { if (P.entType === 'double') { ebox('glass', E, t0, t1, y0, y1, -0.1, -0.08); ebox('mullion', E, t0, t1, y0 - 0.15, y0 + 0.05, -0.12, 0); } return; }
    const dh = Math.min(y1 - y0, P.entType === 'double' ? 99 : 3.0);
    if (P.entType === 'recessed') {
      const rd = P.entRecess; ebox('glass', E, t0, t1, y0, y0 + dh, -rd - 0.02, -rd);
      ebox('wall', E, t0 - 0.01, t0 + 0.2, y0, y1, -rd, 0); ebox('wall', E, t1 - 0.2, t1 + 0.01, y0, y1, -rd, 0); ebox('wall', E, t0, t1, y0 + dh, y1, -wt, 0);
      ebox('slab', E, t0, t1, y0 + dh - 0.05, y0 + dh, -rd, 0);
    } else {
      ebox('glass', E, t0, t1, y0, y0 + dh, -0.1, -0.08);
      ebox('mullion', E, (t0 + t1) / 2 - 0.04, (t0 + t1) / 2 + 0.04, y0, y0 + dh, -0.12, 0);
      if (dh < y1 - y0) ebox('wall', E, t0, t1, y0 + dh, y1, -wt, 0);
    }
    const cd = P.entCanopy;
    if (cd > 0 && P.entType !== 'recessed') {
      const ch = P.entType === 'double' ? levelOf(P, Math.min(2, n)) - 0.4 : y0 + 3.3;
      ebox('canopy', E, t0 - 0.8, t1 + 0.8, ch, ch + 0.3, 0, cd);
      if (P.entType === 'portico') for (const t of [t0 - 0.5, t1 + 0.5]) { const p = E.a.clone().addScaledVector(E.u, t).addScaledVector(E.n, cd - 0.4); cyl('wall', p.x, p.z, P.plinth, ch, 0.25); }
    }
    // درجات أمام المدخل حسب ارتفاع القاعدة
    if (P.plinth > 0.1) { const k = Math.max(1, Math.round(P.plinth / 0.15)), r = P.plinth / k; for (let i = 0; i < k; i++) ebox('plinth', E, t0 - 0.5, t1 + 0.5, 0, P.plinth - i * r, i * 0.32, (i + 1) * 0.32 + 0.001); }
  }

  /* ----- السقف ----- */
  const top = plans[n - 1], yR = levelOf(P, n - 1) + heightOf(P, n - 1);
  slabGeo(top, yR, slabT, 'roof');
  const rEdges = edgesOf(top), yr = yR + slabT;
  // التراجعات بين الطوابق: أسطح مكشوفة لكل طابق أكبر من الذي فوقه
  for (let f = 0; f < n - 1; f++) if (polyArea(plans[f]) - polyArea(plans[f + 1]) > 1) { const yy = levelOf(P, f + 1); if (P.parapet > 0) for (const E of edgesOf(plans[f])) ebox('wall', E, 0, E.L, yy + slabT, yy + slabT + 1.1, -0.2, 0); }
  if (P.roof === 'gable' || P.roof === 'hip' || P.roof === 'shed') {
    const xs = top.outer.map(p => p[0]), zs = top.outer.map(p => p[1]);
    const x0 = Math.min(...xs) - P.eave, x1 = Math.max(...xs) + P.eave, z0 = Math.min(...zs) - P.eave, z1 = Math.max(...zs) + P.eave;
    const along = (x1 - x0) >= (z1 - z0), span = along ? z1 - z0 : x1 - x0, rh = span / 2 * Math.tan(P.pitch * Math.PI / 180);
    const g = new T.BufferGeometry(), V = [];
    const tri = (a, b, c) => V.push(...a, ...b, ...c), Q = (a, b, c, d) => { tri(a, b, c); tri(a, c, d); };
    const lo = yr, hi = yr + (P.roof === 'shed' ? rh * 2 : rh);
    if (P.roof === 'shed') { Q([x0, lo, z1], [x1, lo, z1], [x1, hi, z0], [x0, hi, z0]); tri([x0, lo, z1], [x0, hi, z0], [x0, lo, z0]); tri([x1, lo, z1], [x1, lo, z0], [x1, hi, z0]); Q([x0, lo, z0], [x0, hi, z0], [x1, hi, z0], [x1, lo, z0]); }
    else if (along) {
      const zm = (z0 + z1) / 2, inset = P.roof === 'hip' ? Math.min((z1 - z0) / 2, (x1 - x0) / 2 - 0.1) : 0;
      Q([x0, lo, z1], [x1, lo, z1], [x1 - inset, hi, zm], [x0 + inset, hi, zm]); Q([x1, lo, z0], [x0, lo, z0], [x0 + inset, hi, zm], [x1 - inset, hi, zm]);
      tri([x0, lo, z0], [x0, lo, z1], [x0 + inset, hi, zm]); tri([x1, lo, z1], [x1, lo, z0], [x1 - inset, hi, zm]);
    } else {
      const xm = (x0 + x1) / 2, inset = P.roof === 'hip' ? Math.min((x1 - x0) / 2, (z1 - z0) / 2 - 0.1) : 0;
      Q([x1, lo, z1], [x1, lo, z0], [xm, hi, z0 + inset], [xm, hi, z1 - inset]); Q([x0, lo, z0], [x0, lo, z1], [xm, hi, z1 - inset], [xm, hi, z0 + inset]);
      tri([x0, lo, z1], [x1, lo, z1], [xm, hi, z1 - inset]); tri([x1, lo, z0], [x0, lo, z0], [xm, hi, z0 + inset]);
    }
    g.setAttribute('position', new T.Float32BufferAttribute(V, 3)); g.computeVertexNormals(); g.setAttribute('uv', new T.Float32BufferAttribute(new Float32Array(V.length / 3 * 2), 2));
    add('roofTile', g);
  } else {
    if (P.parapet > 0) for (const E of rEdges) ebox('wall', E, 0, E.L, yr, yr + P.parapet, -0.22, 0);
    if (P.roof === 'green') slabGeo({ outer: xf(top.outer, 0.96, 0), holes: top.holes }, yr, 0.08, 'green');
    if (P.roof === 'terrace' || P.roof === 'pergola') {
      const xs = top.outer.map(p => p[0]), zs = top.outer.map(p => p[1]), x0 = Math.min(...xs) + 1, x1 = Math.max(...xs) - 1, z0 = Math.min(...zs) + 1, zm = (Math.min(...zs) + Math.max(...zs)) / 2;
      const yp = yr + 2.8;
      for (let x = x0; x <= x1 + 0.01; x += Math.max(0.6, (x1 - x0) / Math.max(1, Math.round((x1 - x0) / 0.8)))) { const g = new T.BoxGeometry(0.1, 0.3, zm - z0); g.translate(x, yp, (z0 + zm) / 2); add('pergola', g); }
      for (const [x, z] of [[x0, z0], [x1, z0], [x0, zm], [x1, zm]]) cyl('pergola', x, z, yr, yp, 0.1);
    }
    // غرفة الدرج والخدمات على السطح
    if (P.core && n >= 3) { const xs = top.outer.map(p => p[0]), zs = top.outer.map(p => p[1]), cx = (Math.min(...xs) + Math.max(...xs)) / 2, cz = (Math.min(...zs) + Math.max(...zs)) / 2; const cw = Math.min(5, (Math.max(...xs) - Math.min(...xs)) * 0.3), cdp = Math.min(6, (Math.max(...zs) - Math.min(...zs)) * 0.35); if (inFoot(top, cx, cz)) { const g = new T.BoxGeometry(cw, 3, cdp); g.translate(cx, yr + 1.5, cz); add('wall', g); } }
  }
  return { buckets: B, plans, height: yr + (P.roof === 'flat' || P.roof === 'green' ? P.parapet : 0), frontE };
}

/* ---------------- الموقع: الأرض والأشجار والأشخاص ---------------- */
export function buildSite(T, P, plans) {
  const B = new Map(), add = (mat, g) => { if (!B.has(mat)) B.set(mat, []); B.get(mat).push(g.index ? g.toNonIndexed() : g); };
  const R = rng((P.seed || 7) + 99);
  const pw = Math.max(P.plotW, P.width + 2), pd = Math.max(P.plotD, P.depth + 2);
  const plot = new T.BoxGeometry(pw, 0.05, pd); plot.translate(0, -0.02, P.plotOffset); add('plot', plot);
  // خطوط الارتدادات
  const sb = (x0, z0, x1, z1) => { const g = new T.BoxGeometry(Math.max(0.08, Math.abs(x1 - x0)), 0.02, Math.max(0.08, Math.abs(z1 - z0))); g.translate((x0 + x1) / 2, 0.02, (z0 + z1) / 2); add('setback', g); };
  const zf = P.plotOffset + pd / 2 - P.setFront, zb = P.plotOffset - pd / 2 + P.setBack, xl = -pw / 2 + P.setSide, xr = pw / 2 - P.setSide;
  sb(xl, zf, xr, zf); sb(xl, zb, xr, zb); sb(xl, zb, xl, zf); sb(xr, zb, xr, zf);
  if (P.trees > 0) for (let i = 0; i < P.trees; i++) {
    const side = i % 4, t = R();
    let x = side < 2 ? -pw / 2 + t * pw : (side === 2 ? -pw / 2 - 2 : pw / 2 + 2), z = side < 2 ? (side === 0 ? P.plotOffset + pd / 2 + 2.5 : P.plotOffset - pd / 2 - 2.5) : P.plotOffset - pd / 2 + t * pd;
    const hgt = 4 + R() * 4, r = 1.2 + R() * 1.4;
    const tr = new T.CylinderGeometry(0.15, 0.2, hgt * 0.45, 8); tr.translate(x, hgt * 0.22, z); add('trunk', tr);
    const cr = R() > 0.5 ? new T.SphereGeometry(r, 10, 8) : new T.ConeGeometry(r, hgt * 0.75, 10); cr.translate(x, hgt * 0.62, z); add('tree', cr);
  }
  if (P.people) for (let i = 0; i < 6; i++) {
    const x = (R() - 0.5) * Math.min(P.width, 14), z = P.depth / 2 + 2 + R() * 6, hh = 1.6 + R() * 0.2;
    const b = new T.CapsuleGeometry(0.2, hh - 0.6, 4, 8); b.translate(x, hh / 2 - 0.05, z); add('people', b);
    const hd = new T.SphereGeometry(0.13, 10, 8); hd.translate(x, hh + 0.05, z); add('people', hd);
  }
  return B;
}
