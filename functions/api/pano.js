import { json, err, requireAdmin } from '../_lib/core.js';

// مشاركة جولات البانوراما:
// - الإنشاء والإيقاف والقائمة للمالك فقط (جلسة لوحة التحكم + مطابقة Origin).
// - العرض لأي زائر يملك الرابط، بلا حساب. المعرّف عشوائي من 32 حرفًا غير قابل للتخمين.
// التخزين في ITQAN_KV: pano:m:<id> (الوصف)، pano:i:<id>:<n> (صورة JPEG)، pano:index (فهرس المالك).

const ID_RX = /^[A-Za-z0-9_-]{32}$/;
const MAX_IMG = 24 * 1024 * 1024;           // حد قيمة KV ‏25 ميبيبايت
const MAX_SCENES = 30, MAX_TOURS = 300;
const PRIVATE = { 'cache-control': 'no-store', 'x-robots-tag': 'noindex, nofollow, noarchive', 'referrer-policy': 'no-referrer' };

const newId = () => { const b = crypto.getRandomValues(new Uint8Array(24)); return btoa(String.fromCharCode(...b)).replace(/\+/g, '-').replace(/\//g, '_'); };
const sameOrigin = (request) => request.headers.get('origin') === new URL(request.url).origin;
const num = (v, a, b, d = 0) => { const n = Number(v); return Number.isFinite(n) ? Math.max(a, Math.min(b, n)) : d; };
const str = (v, n) => String(v ?? '').replace(/[\u0000-\u001f\u007f]/g, ' ').trim().slice(0, n);
const capBytes = (env) => (Number(env.PANO_MAX_MB) || 800) * 1024 * 1024;

async function getIndex(kv) { return (await kv.get('pano:index', 'json')) || []; }
const putIndex = (kv, list) => kv.put('pano:index', JSON.stringify(list));

// قراءة أبعاد JPEG من مقطع SOF دون فك الصورة
export function jpegSize(u8) {
  if (u8.length < 4 || u8[0] !== 0xFF || u8[1] !== 0xD8) return null;
  let i = 2;
  while (i + 9 < u8.length) {
    if (u8[i] !== 0xFF) { i++; continue; }
    const m = u8[i + 1];
    if (m === 0xFF) { i++; continue; }
    if (m === 0xD8 || m === 0x01 || (m >= 0xD0 && m <= 0xD7)) { i += 2; continue; }
    const len = (u8[i + 2] << 8) | u8[i + 3];
    if ((m >= 0xC0 && m <= 0xC3) || (m >= 0xC5 && m <= 0xC7) || (m >= 0xC9 && m <= 0xCB) || (m >= 0xCD && m <= 0xCF))
      return { h: (u8[i + 5] << 8) | u8[i + 6], w: (u8[i + 7] << 8) | u8[i + 8] };
    if (m === 0xD9 || m === 0xDA) return null;
    i += 2 + len;
  }
  return null;
}

function cleanScenes(list) {
  if (!Array.isArray(list) || !list.length || list.length > MAX_SCENES) return null;
  const n = list.length;
  return list.map((s, i) => ({
    name: str(s?.name, 80) || `مشهد ${i + 1}`,
    view: { yaw: num(s?.view?.yaw, -Math.PI, Math.PI), pitch: num(s?.view?.pitch, -Math.PI / 2, Math.PI / 2), fov: num(s?.view?.fov, 25, 120, 80) },
    hotspots: (Array.isArray(s?.hotspots) ? s.hotspots : []).slice(0, 60).map(hs => {
      const type = hs?.type === 'info' ? 'info' : 'go';
      const o = { type, yaw: num(hs?.yaw, -Math.PI, Math.PI), pitch: num(hs?.pitch, -Math.PI / 2, Math.PI / 2), label: str(hs?.label, 80) };
      if (type === 'go') { const to = Math.round(Number(hs?.to)); if (!(to >= 0 && to < n)) return null; o.to = to; }
      else o.text = str(hs?.text, 1500);
      return o;
    }).filter(Boolean),
  }));
}

async function owner(request, env, write) {
  if (!env.ITQAN_KV) return err('التخزين غير مفعّل على الموقع.', 503);
  if (write && !sameOrigin(request)) return err('طلب غير مسموح.', 403);
  if (!(await requireAdmin(request, env))) return err('إنشاء الروابط وإيقافها متاح لمالك الموقع فقط. سجّل الدخول من لوحة التحكم.', 401);
  return null;
}

async function removeTour(kv, id, n) {
  const jobs = [kv.delete('pano:m:' + id)];
  for (let i = 0; i < n; i++) jobs.push(kv.delete(`pano:i:${id}:${i}`));
  await Promise.all(jobs);
}

export async function onRequestGet({ request, env }) {
  const u = new URL(request.url), kv = env.ITQAN_KV;
  if (u.searchParams.has('list')) {
    const bad = await owner(request, env, false); if (bad) return bad;
    const list = (await getIndex(kv)).filter(t => t.live);
    return json({ tours: list, used: list.reduce((a, t) => a + (t.bytes || 0), 0), cap: capBytes(env) });
  }
  const id = u.searchParams.get('t') || '';
  const gone = () => new Response('غير موجود', { status: 404, headers: { ...PRIVATE, 'content-type': 'text/plain; charset=utf-8' } });
  if (!ID_RX.test(id) || !kv) return gone();
  const m = await kv.get('pano:m:' + id, 'json');
  if (!m || !m.live) return gone();
  if (!u.searchParams.has('s')) return json({ title: m.title, start: m.start, scenes: m.scenes.map(s => ({ name: s.name, view: s.view, hotspots: s.hotspots, w: s.w, h: s.h })) }, 200, PRIVATE);
  const s = Number(u.searchParams.get('s'));
  if (!Number.isInteger(s) || s < 0 || s >= m.scenes.length) return gone();
  const img = await kv.get(`pano:i:${id}:${s}`, 'arrayBuffer');
  if (!img) return gone();
  return new Response(request.method === 'HEAD' ? null : img, { headers: { ...PRIVATE, 'content-type': 'image/jpeg', 'content-length': String(img.byteLength), 'x-content-type-options': 'nosniff' } });
}
export const onRequestHead = onRequestGet;

export async function onRequestPost({ request, env }) {
  const bad = await owner(request, env, true); if (bad) return bad;
  const kv = env.ITQAN_KV;
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  if (b?.op === 'begin') {
    const scenes = cleanScenes(b.scenes); if (!scenes) return err(`الجولة يجب أن تضم من مشهد واحد إلى ${MAX_SCENES} مشهدًا.`);
    const sizes = Array.isArray(b.sizes) ? b.sizes.map(Number) : [];
    if (sizes.length !== scenes.length || sizes.some(x => !(x > 0 && x <= MAX_IMG))) return err('حجم إحدى الصور غير مقبول (الحد 24 ميجابايت للصورة).', 413);
    let list = await getIndex(kv);
    // تنظيف الرفعات غير المكتملة الأقدم من ساعتين
    const stale = list.filter(t => !t.live && Date.now() - t.created > 2 * 3600e3);
    for (const t of stale) await removeTour(kv, t.id, t.n);
    list = list.filter(t => !stale.includes(t));
    const total = sizes.reduce((a, x) => a + x, 0);
    if (list.length >= MAX_TOURS) return err('بلغت الحد الأقصى لعدد الجولات المشتركة. أوقف بعض الروابط القديمة أولًا.', 507);
    if (list.reduce((a, t) => a + (t.bytes || 0), 0) + total > capBytes(env)) return err('مساحة المشاركة ممتلئة. أوقف بعض الروابط القديمة أولًا.', 507);
    const id = newId();
    const m = { title: str(b.title, 120), created: Date.now(), live: false, start: Math.max(0, Math.min(scenes.length - 1, Math.round(Number(b.start) || 0))), scenes, sizes };
    await kv.put('pano:m:' + id, JSON.stringify(m));
    list.unshift({ id, title: m.title, created: m.created, n: scenes.length, bytes: total, live: false });
    await putIndex(kv, list);
    return json({ id }, 201);
  }
  if (b?.op === 'commit') {
    const id = String(b.t || ''); if (!ID_RX.test(id)) return err('معرّف غير صالح.');
    const m = await kv.get('pano:m:' + id, 'json'); if (!m) return err('الجولة غير موجودة.', 404);
    for (let i = 0; i < m.scenes.length; i++) if (!m.scenes[i].w) return err(`لم تكتمل رفع صورة المشهد ${i + 1}.`, 409);
    m.live = true; await kv.put('pano:m:' + id, JSON.stringify(m));
    const list = await getIndex(kv), e = list.find(t => t.id === id);
    if (e) { e.live = true; e.bytes = m.scenes.reduce((a, s) => a + (s.bytes || 0), 0); await putIndex(kv, list); }
    return json({ id });
  }
  return err('عملية غير معروفة.');
}

export async function onRequestPut({ request, env }) {
  const bad = await owner(request, env, true); if (bad) return bad;
  const kv = env.ITQAN_KV, u = new URL(request.url), id = u.searchParams.get('t') || '', s = Number(u.searchParams.get('s'));
  if (!ID_RX.test(id) || !Number.isInteger(s)) return err('معرّف غير صالح.');
  const m = await kv.get('pano:m:' + id, 'json');
  if (!m || m.live) return err('لا يمكن تعديل هذه الجولة.', 409);
  if (s < 0 || s >= m.scenes.length) return err('رقم المشهد غير صالح.');
  const len = Number(request.headers.get('content-length') || 0);
  if (len > MAX_IMG) return err('الصورة أكبر من الحد المسموح.', 413);
  const buf = new Uint8Array(await request.arrayBuffer());
  if (buf.length > MAX_IMG || buf.length > (m.sizes?.[s] || MAX_IMG) * 1.01 + 1024) return err('الصورة أكبر من الحد المسموح.', 413);
  const d = jpegSize(buf);
  if (!d || d.w !== 2 * d.h || d.w < 512 || d.w > 16384) return err('الملف ليس صورة بانوراما JPEG بنسبة 2:1.', 422);
  await kv.put(`pano:i:${id}:${s}`, buf);
  m.scenes[s].w = d.w; m.scenes[s].h = d.h; m.scenes[s].bytes = buf.length;
  await kv.put('pano:m:' + id, JSON.stringify(m));
  return json({ ok: true, w: d.w, h: d.h });
}

export async function onRequestDelete({ request, env }) {
  const bad = await owner(request, env, true); if (bad) return bad;
  const kv = env.ITQAN_KV, id = new URL(request.url).searchParams.get('t') || '';
  if (!ID_RX.test(id)) return err('معرّف غير صالح.');
  const m = await kv.get('pano:m:' + id, 'json');
  // إيقاف الرابط أولًا ثم حذف الصور
  await kv.delete('pano:m:' + id);
  await removeTour(kv, id, m?.scenes?.length || 0);
  const list = (await getIndex(kv)).filter(t => t.id !== id); await putIndex(kv, list);
  return new Response(null, { status: 204, headers: PRIVATE });
}
