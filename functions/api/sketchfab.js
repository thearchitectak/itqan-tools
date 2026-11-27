import { json, err } from '../_lib/core.js';

// وسيط Sketchfab: البحث وبيانات الموديل وطلب رابط التنزيل تمر عبر خادم الموقع حتى لا يمنعها المتصفح.
// مفتاح المستخدم (أو رمز OAuth) يُمرَّر فقط إلى Sketchfab ولا يُحفظ.
const API = 'https://api.sketchfab.com/v3';
const SEARCH_KEYS = ['type', 'q', 'downloadable', 'count', 'cursor', 'categories', 'staffpicked', 'sort_by', 'license', 'tags', 'min_face_count', 'max_face_count', 'archives_flavours'];
const UA = { 'user-agent': 'ITQAN-Tools/1.0 (+https://itqan-tools.pages.dev)', accept: 'application/json' };

async function pass(r) {
  const body = await r.text();
  return new Response(body, { status: r.status, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': r.ok ? 'public, max-age=600' : 'no-store' } });
}

export async function onRequestGet({ request }) {
  const u = new URL(request.url);
  const uid = u.searchParams.get('model');
  try {
    if (uid) {
      if (!/^[a-f0-9]{16,40}$/i.test(uid)) return err('معرّف غير صالح.');
      return pass(await fetch(`${API}/models/${uid}`, { headers: UA, cf: { cacheTtl: 3600, cacheEverything: true } }));
    }
    const p = new URLSearchParams({ type: 'models' });
    for (const k of SEARCH_KEYS) { const v = u.searchParams.get(k); if (v != null && v !== '') p.set(k, v.slice(0, 200)); }
    p.set('type', 'models');
    if (+p.get('count') > 24 || !p.get('count')) p.set('count', '24');
    return pass(await fetch(`${API}/search?${p}`, { headers: UA, cf: { cacheTtl: 600, cacheEverything: true } }));
  } catch { return err('تعذّر الاتصال بمكتبة Sketchfab.', 502); }
}

// طلب رابط تنزيل مؤقت (يتطلب حساب المستخدم في Sketchfab)
export async function onRequestPost({ request }) {
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const uid = String(b?.uid || ''), auth = String(b?.auth || '');
  if (!/^[a-f0-9]{16,40}$/i.test(uid)) return err('معرّف غير صالح.');
  if (!/^(Token|Bearer) [\w.-]{10,200}$/.test(auth)) return err('سجّل الدخول إلى Sketchfab أولًا.', 401);
  try { return pass(await fetch(`${API}/models/${uid}/download`, { headers: { ...UA, authorization: auth } })); }
  catch { return err('تعذّر الاتصال بمكتبة Sketchfab.', 502); }
}
