// وسيط لمزوّدي الذكاء الاصطناعي في استوديو Viz عندما يمنع المتصفح الاتصال المباشر (CORS).
// يمرّر الطلب كما هو إلى عناوين محددة فقط، ومفتاح المستخدم يمر في الطلب نفسه ولا يُحفظ أو يُسجَّل.
const ALLOW = ['image.pollinations.ai', 'gen.pollinations.ai', 'queue.fal.run', 'fal.run', 'rest.alpha.fal.ai', 'rest.fal.ai', 'api.meshy.ai', 'api.openai.com', 'openrouter.ai', 'generativelanguage.googleapis.com', 'api.cloudflare.com'];
const PASS = ['authorization', 'content-type', 'x-goog-api-key', 'x-fal-object-lifecycle-preference', 'http-referer', 'x-title'];

async function handle({ request }) {
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors() });
  const u = new URL(request.url).searchParams.get('u');
  let t; try { t = new URL(u); } catch { return new Response('رابط غير صالح', { status: 400 }); }
  if (t.protocol !== 'https:' || !ALLOW.includes(t.hostname)) return new Response('المصدر غير مسموح', { status: 403 });
  const h = new Headers();
  for (const k of PASS) { const v = request.headers.get(k); if (v) h.set(k, v); }
  const init = { method: request.method, headers: h, redirect: 'follow' };
  if (!['GET', 'HEAD'].includes(request.method)) init.body = request.body;
  let r;
  try { r = await fetch(t.toString(), init); } catch { return new Response(JSON.stringify({ error: 'تعذّر الوصول إلى المزوّد.' }), { status: 502, headers: { 'content-type': 'application/json', ...cors() } }); }
  const out = new Headers(cors());
  for (const k of ['content-type', 'content-length', 'retry-after']) { const v = r.headers.get(k); if (v) out.set(k, v); }
  out.set('cache-control', 'no-store');
  return new Response(r.body, { status: r.status, headers: out });
}
const cors = () => ({ 'access-control-allow-origin': '*', 'access-control-allow-headers': PASS.join(','), 'access-control-allow-methods': 'GET,POST,PUT,OPTIONS' });
export const onRequest = handle;
