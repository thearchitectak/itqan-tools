// مولّد ملفات IES (IESNA LM-63-2002) لأنواع السبوتات الشائعة، مع معايرة الفيض الضوئي باللومن.

export const IES_PROFILES = [
  // سبوتات
  { id: 'spot10', ar: 'سبوت ضيق جدًا 10° (إبراز لوحات)', beam: 10, kind: 'gauss', lm: 350 },
  { id: 'spot15', ar: 'سبوت ضيق 15°', beam: 15, kind: 'gauss', lm: 450 },
  { id: 'spot24', ar: 'سبوت 24°', beam: 24, kind: 'gauss', lm: 600 },
  { id: 'spot36', ar: 'سبوت 36°', beam: 36, kind: 'gauss', lm: 700 },
  { id: 'spot45', ar: 'سبوت ناعم 45° بهالة', beam: 45, kind: 'halo', lm: 750 },
  { id: 'flood60', ar: 'كشاف عريض 60°', beam: 60, kind: 'gauss', lm: 900 },
  // إضاءة عامة
  { id: 'down90', ar: 'داون لايت 90°', beam: 90, kind: 'cos', lm: 1000 },
  { id: 'down120', ar: 'داون لايت عريض 120°', beam: 120, kind: 'cos', lm: 1200 },
  { id: 'batwing', ar: 'كشاف مكتبي بتوزيع جناحي (Batwing)', beam: 70, kind: 'batwing', lm: 3200 },
  { id: 'linear', ar: 'خطي معلّق (عريض طوليًا وضيق عرضيًا)', beam: 90, kind: 'linear', lm: 2400 },
  { id: 'diffuse', ar: 'كرة معلّقة منتشرة (شبه متساوية)', beam: 360, kind: 'diffuse', lm: 1100 },
  { id: 'updown', ar: 'معلّق مباشر وغير مباشر (70/30)', beam: 80, kind: 'updown', lm: 2600 },
  // جدران وأسقف
  { id: 'washer', ar: 'غاسل جدران (غير متماثل)', beam: 50, kind: 'washer', lm: 800 },
  { id: 'grazer', ar: 'مُلامِس للجدار (Wall grazer) ضيق', beam: 12, kind: 'grazer', lm: 700 },
  { id: 'cove', ar: 'إضاءة كرانيش مخفية (Cove)', beam: 60, kind: 'cove', lm: 900 },
  { id: 'uplight', ar: 'إضاءة لأعلى (أبلايت) 30°', beam: 30, kind: 'up', lm: 500 },
  { id: 'uplight60', ar: 'أبلايت عريض 60° (أشجار وواجهات)', beam: 60, kind: 'up', lm: 900 },
  // خارجي
  { id: 'bollard', ar: 'عمود حديقة (Bollard) جانبي منخفض', beam: 40, kind: 'bollard', lm: 600 },
  { id: 'street', ar: 'إنارة شوارع (توزيع ممتد غير متماثل)', beam: 120, kind: 'street', lm: 8000 },
];

const rad = (d) => d * Math.PI / 180;
function shape(p, th, ph) { // الشدة النسبية عند الزاوية الرأسية th (0 = للأسفل) والأفقية ph
  const half = p.beam / 2;
  if (p.kind === 'gauss') return Math.exp(-Math.LN2 * (th / half) ** 2) + (th < 85 ? 0.004 * Math.cos(rad(th)) : 0);
  if (p.kind === 'cos') { const n = Math.log(0.5) / Math.log(Math.cos(rad(half))); return th < 90 ? Math.cos(rad(th)) ** n : 0; }
  if (p.kind === 'up') { const t = 180 - th; return Math.exp(-Math.LN2 * (t / half) ** 2); }
  if (p.kind === 'halo') { const c = Math.exp(-Math.LN2 * (th / half) ** 2); return th < 90 ? c + 0.18 * Math.exp(-(((th - half * 1.6) / (half * 0.8)) ** 2)) : 0; }
  if (p.kind === 'batwing') { const a = Math.exp(-(((th - 35) / 22) ** 2)), c = 0.55 * Math.cos(rad(th)); return th < 88 ? Math.max(a, c) : 0; }
  if (p.kind === 'linear') { const along = Math.cos(rad(ph)) ** 2, n = 1 + 6 * along; return th < 90 ? Math.cos(rad(th)) ** n : 0; }
  if (p.kind === 'diffuse') return 0.75 + 0.25 * Math.cos(rad(th));
  if (p.kind === 'updown') return th < 90 ? 0.85 * Math.cos(rad(th)) ** 1.5 : 0.45 * Math.abs(Math.cos(rad(th))) ** 2;
  if (p.kind === 'grazer') { const lobe = Math.exp(-Math.LN2 * ((th - 8) / 6) ** 2); const dir = 0.15 + 0.85 * Math.max(0, Math.cos(rad(ph))) ** 4; return th < 60 ? lobe * dir : 0; }
  if (p.kind === 'cove') { const t = 180 - th; const lobe = Math.exp(-(((t - 55) / 30) ** 2)); const dir = 0.2 + 0.8 * Math.max(0, Math.cos(rad(ph))) ** 2; return th > 70 ? lobe * dir : 0; }
  if (p.kind === 'bollard') { const ring = Math.exp(-(((th - 75) / 14) ** 2)); return th < 95 ? ring : 0; }
  if (p.kind === 'street') { const lob = Math.exp(-(((th - 62) / 14) ** 2)); const along = 0.35 + 0.65 * Math.abs(Math.cos(rad(ph))); const front = ph > 90 && ph < 270 ? 0.35 : 1; return th < 85 ? Math.max(0.25 * Math.cos(rad(th)), lob * along * front) : 0; }
  if (p.kind === 'washer') { // مركز الحزمة مائل 35° نحو الجدار (ph = 0)
    const lobe = Math.exp(-Math.LN2 * ((th - 35) / 28) ** 2); const dir = 0.25 + 0.75 * Math.max(0, Math.cos(rad(ph))) ** 2;
    return th < 95 ? lobe * dir : 0;
  }
  return 0;
}

export function iesFile(p, lumens, cct) {
  const V = []; for (let a = 0; a <= 180; a += 1) V.push(a);
  const Hs = ['washer', 'grazer', 'cove', 'linear', 'street'].includes(p.kind) ? Array.from({ length: 25 }, (_, i) => i * 15) : [0];
  const I = Hs.map(ph => V.map(th => shape(p, th, ph)));
  // الفيض = متوسط على الزاوية الأفقية لـ 2π∫I sinθ dθ
  let flux = 0;
  for (let k = 0; k < Hs.length; k++) { let s = 0; for (let i = 1; i < V.length; i++) { const t0 = rad(V[i - 1]), t1 = rad(V[i]); s += (I[k][i - 1] * Math.sin(t0) + I[k][i] * Math.sin(t1)) / 2 * (t1 - t0); } flux += 2 * Math.PI * s; }
  flux /= Hs.length;
  const sc = lumens / flux;
  const lines = [
    'IESNA:LM-63-2002', `[TEST] ITQAN Tools generated photometry`, '[MANUFAC] ITQAN Tools (itqan-tools.pages.dev)', `[LUMCAT] ITQ-${p.id.toUpperCase()}-${lumens}LM`,
    `[LUMINAIRE] ${p.id} beam ${p.beam} deg`, `[LAMP] LED ${lumens} lm ${cct}K`, `[_COLORTEMP] ${cct}K`, 'TILT=NONE',
    `1 ${lumens} 1 ${V.length} ${Hs.length} 1 2 0 0 0`, `1.0 1.0 ${Math.round(lumens / 90)}`,
  ];
  const wrap = (arr) => { const out = []; for (let i = 0; i < arr.length; i += 10) out.push(arr.slice(i, i + 10).join(' ')); return out; };
  lines.push(...wrap(V.map(String)), ...wrap(Hs.map(String)));
  for (const row of I) lines.push(...wrap(row.map(v => (v * sc).toFixed(1))));
  return lines.join('\r\n') + '\r\n';
}

// رسم قطبي لتوزيع الشدة (للمعاينة)
export function polarSvg(p) {
  const pts = []; for (let a = -180; a <= 180; a += 2) { const th = Math.abs(a); const r = shape(p, th, a >= 0 ? 0 : 180); pts.push([r * Math.sin(rad(a)), r * Math.cos(rad(a))]); }
  const mx = Math.max(...pts.map(([x, y]) => Math.hypot(x, y))) || 1;
  const d = pts.map(([x, y], i) => `${i ? 'L' : 'M'}${(50 + 44 * x / mx).toFixed(1)},${(50 + 44 * y / mx).toFixed(1)}`).join(' ');
  return `<svg viewBox="0 0 100 100" width="84" height="84" aria-hidden="true"><circle cx="50" cy="50" r="44" fill="none" stroke="#d0d5dd" stroke-width=".6"/><circle cx="50" cy="50" r="22" fill="none" stroke="#e4e7ec" stroke-width=".6"/><line x1="6" y1="50" x2="94" y2="50" stroke="#e4e7ec" stroke-width=".6"/><line x1="50" y1="6" x2="50" y2="94" stroke="#e4e7ec" stroke-width=".6"/><path d="${d}Z" fill="rgba(245,158,11,.25)" stroke="#d97706" stroke-width="1.2"/></svg>`;
}
