import { json, err, requireAdmin } from '../_lib/core.js';

// بنوك الاختبارات في حساب الموقع (للمالك فقط): حفظ البنك من جهاز وتحميله على جهاز آخر.
const MAX = 20 * 1024 * 1024;
const sameOrigin = (r) => r.headers.get('origin') === new URL(r.url).origin;
const okId = (id) => /^[A-Za-z0-9_-]{4,64}$/.test(id || '');

async function guard(request, env, write) {
  if (!env.ITQAN_KV) return err('التخزين غير مفعّل على الموقع.', 503);
  if (write && !sameOrigin(request)) return err('طلب غير مسموح.', 403);
  if (!(await requireAdmin(request, env))) return err('متاح لمالك الموقع فقط. سجّل الدخول من لوحة التحكم.', 401);
  return null;
}

export async function onRequestGet({ request, env }) {
  const bad = await guard(request, env, false); if (bad) return bad;
  const id = new URL(request.url).searchParams.get('id');
  if (id) {
    if (!okId(id)) return err('معرّف غير صالح.');
    const b = await env.ITQAN_KV.get('gbank:' + id); if (!b) return err('البنك غير موجود.', 404);
    return new Response(b, { headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } });
  }
  return json({ banks: (await env.ITQAN_KV.get('gbank-index', 'json')) || [] });
}

export async function onRequestPost({ request, env }) {
  const bad = await guard(request, env, true); if (bad) return bad;
  const text = await request.text();
  if (text.length > MAX) return err('البنك أكبر من الحد المسموح (20 ميجابايت). قلّل صور الأشكال.', 413);
  let b; try { b = JSON.parse(text); } catch { return err('بيانات غير صالحة.'); }
  if (!okId(b?.id) || typeof b.questions !== 'object') return err('بنك غير صالح.');
  await env.ITQAN_KV.put('gbank:' + b.id, text);
  const list = ((await env.ITQAN_KV.get('gbank-index', 'json')) || []).filter(x => x.id !== b.id);
  list.unshift({ id: b.id, name: String(b.name || '').slice(0, 120), n: Number(b.n) || 0, at: Date.now() });
  await env.ITQAN_KV.put('gbank-index', JSON.stringify(list.slice(0, 200)));
  return json({ ok: true });
}

export async function onRequestDelete({ request, env }) {
  const bad = await guard(request, env, true); if (bad) return bad;
  const id = new URL(request.url).searchParams.get('id'); if (!okId(id)) return err('معرّف غير صالح.');
  await env.ITQAN_KV.delete('gbank:' + id);
  const list = ((await env.ITQAN_KV.get('gbank-index', 'json')) || []).filter(x => x.id !== id);
  await env.ITQAN_KV.put('gbank-index', JSON.stringify(list));
  return new Response(null, { status: 204 });
}
