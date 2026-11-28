import { json, err, clientIp } from '../_lib/core.js';
import { checkLicense } from '../_lib/license.js';
import { dayOf } from '../_lib/stats.js';

// نماذج مجانية مفتوحة المصدر في استوديو Viz عبر Workers AI في حساب Cloudflare الخاص بالموقع:
// FLUX.2 [klein] و FLUX.2 [dev] (تحرير بصور مرجعية حتى 4 صور). يحتاج ربط Workers AI باسم AI في إعدادات المشروع.
const MODELS = { klein: '@cf/black-forest-labs/flux-2-klein-4b', klein9: '@cf/black-forest-labs/flux-2-klein-9b', dev: '@cf/black-forest-labs/flux-2-dev' };
const okImg = (x) => x && ['image/jpeg', 'image/png', 'image/webp'].includes(x.mime) && typeof x.data === 'string' && x.data.length < 3_000_000;
const b64ToBlob = (x) => new Blob([Uint8Array.from(atob(x.data), c => c.charCodeAt(0))], { type: x.mime });

export async function onRequestGet({ env }) {
  return json({ available: !!env.AI, models: Object.keys(MODELS) });
}
export async function onRequestPost({ request, env }) {
  if (!env.AI) return err('النماذج المجانية غير مفعّلة على الموقع بعد (يلزم ربط Workers AI باسم AI في إعدادات Cloudflare).', 503);
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const model = MODELS[b?.model] || MODELS.klein;
  const prompt = String(b?.prompt || '').slice(0, 4000).trim();
  if (!prompt) return err('اكتب وصفًا أولًا.');
  const imgs = [b.image, ...(Array.isArray(b.refs) ? b.refs : [])].filter(Boolean).slice(0, 4);
  if (!imgs.every(okImg)) return err('الصور غير صالحة أو كبيرة الحجم.');
  // حد يومي لحماية الرصيد المجاني للموقع
  const lic = b.token ? await checkLicense(env, b.token, 'viz') : { ok: false };
  const key = lic.ok ? `vzf:${dayOf()}:${lic.rec.code}` : `vzfi:${dayOf()}:${clientIp(request)}`, limit = lic.ok ? 40 : 10;
  const used = Number(await env.ITQAN_KV?.get(key)) || 0;
  if (used >= limit) return json({ error: `وصلت إلى الحد اليومي للنماذج المجانية (${limit} صورة). يتجدد الساعة 3:00 فجرًا بتوقيت السعودية، أو اربط حساب Cloudflare المجاني الخاص بك من «الحسابات».`, quota: true }, 429);
  const w = Math.max(256, Math.min(1536, Math.round((+b.width || 1024) / 16) * 16)), h = Math.max(256, Math.min(1536, Math.round((+b.height || 1024) / 16) * 16));
  const form = new FormData();
  form.append('prompt', prompt); form.append('width', String(w)); form.append('height', String(h));
  if (model === MODELS.dev) form.append('steps', '20'); // أقل استهلاكًا للرصيد المشترك
  imgs.forEach((x, i) => form.append('input_image_' + i, b64ToBlob(x), 'in' + i));
  const fr = new Response(form);
  let out;
  try { out = await env.AI.run(model, { multipart: { body: fr.body, contentType: fr.headers.get('content-type') } }); }
  catch (e) {
    const m = String(e?.message || e);
    if (/neuron|allocation|4006|daily free/i.test(m)) return json({ error: 'نفد الرصيد اليومي المجاني المشترك لخادم إتقان (يستهلكه كل زوار الموقع)، ويتجدد الساعة 3:00 فجرًا بتوقيت السعودية. للاستخدام الكثير اربط حساب Cloudflare المجاني الخاص بك من «الحسابات» واحصل على رصيد يومي لك وحدك.', quota: true }, 429);
    return json({ error: 'تعذّر التوليد بالنموذج المجاني: ' + m.slice(0, 200), quota: /limit|quota|capacity|429/i.test(m) }, /limit|quota|429/i.test(m) ? 429 : 502);
  }
  const image = out?.image || out?.result?.image;
  if (!image) return err('لم يُرجع النموذج المجاني صورة.', 502);
  try { await env.ITQAN_KV?.put(key, String(used + 1), { expirationTtl: 90000 }); } catch { }
  return json({ image: { mime: 'image/png', data: image }, used: used + 1, limit });
}
