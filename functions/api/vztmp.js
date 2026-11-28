import { json, err, clientIp } from '../_lib/core.js';
import { dayOf } from '../_lib/stats.js';

// استضافة مؤقتة لصورة المصدر (15 دقيقة) حتى تقرأها النماذج المجانية التي تحتاج رابطًا عامًا (مثل Pollinations).
export async function onRequestPost({ request, env }) {
  if (!env.ITQAN_KV) return err('غير متاح.', 503);
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  if (!['image/jpeg', 'image/png', 'image/webp'].includes(b?.mime) || typeof b.data !== 'string' || b.data.length > 4_000_000) return err('صورة غير صالحة.');
  const rk = `vzt:${dayOf()}:${clientIp(request)}`, n = Number(await env.ITQAN_KV.get(rk)) || 0;
  if (n > 150) return err('تجاوزت الحد اليومي.', 429);
  await env.ITQAN_KV.put(rk, String(n + 1), { expirationTtl: 90000 });
  const id = crypto.randomUUID().replace(/-/g, '');
  await env.ITQAN_KV.put('vzimg:' + id, JSON.stringify({ m: b.mime, d: b.data }), { expirationTtl: 900 });
  return json({ url: `${new URL(request.url).origin}/api/vztmp?id=${id}` });
}
export async function onRequestGet({ request, env }) {
  const id = new URL(request.url).searchParams.get('id') || '';
  if (!/^[a-f0-9]{32}$/.test(id)) return new Response('Not found', { status: 404 });
  const v = await env.ITQAN_KV?.get('vzimg:' + id, 'json');
  if (!v) return new Response('Expired', { status: 404 });
  return new Response(Uint8Array.from(atob(v.d), c => c.charCodeAt(0)), { headers: { 'content-type': v.m, 'cache-control': 'public, max-age=900', 'access-control-allow-origin': '*' } });
}
