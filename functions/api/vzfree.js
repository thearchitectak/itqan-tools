import { json, err, getConfig } from '../_lib/core.js';
import { checkLicense, LIC_PREFIX, codeState } from '../_lib/license.js';

// نماذج مجانية مفتوحة المصدر في استوديو Viz عبر Workers AI في حساب Cloudflare الخاص بالموقع:
// FLUX.2 [klein] و FLUX.2 [dev] (تحرير بصور مرجعية حتى 4 صور). يحتاج ربط Workers AI باسم AI في إعدادات المشروع.
const MODELS = { klein: '@cf/black-forest-labs/flux-2-klein-4b', klein9: '@cf/black-forest-labs/flux-2-klein-9b', dev: '@cf/black-forest-labs/flux-2-dev' };
const okImg = (x) => x && ['image/jpeg', 'image/png', 'image/webp'].includes(x.mime) && typeof x.data === 'string' && x.data.length < 3_000_000;
const b64ToBlob = (x) => new Blob([Uint8Array.from(atob(x.data), c => c.charCodeAt(0))], { type: x.mime });

/* ---------- توزيع الرصيد اليومي المجاني على الأكواد ----------
   Cloudflare تعطي الحساب رصيدًا يوميًا بالـ Neurons (10,000 في الخطة المجانية) يتجدد 00:00 UTC (3:00 فجرًا بتوقيت السعودية).
   يُوزَّع على الأكواد المفعّلة التي تشمل Viz فقط: كود واحد = الرصيد كله له، وكودان = النصف لكل منهما… إلخ.
   ويمكن تحديد نسبة ثابتة لأي كود من لوحة التحكم (freeShare %)، والباقي يُقسَّم بالتساوي على البقية. */
const dayUTC = () => new Date().toISOString().slice(0, 10);
const tiles = (w, h) => Math.ceil(w / 512) * Math.ceil(h / 512);
// تقدير الاستهلاك حسب جدول أسعار Workers AI
function estimate(model, w = 1024, h = 640, nIn = 1) {
  if (model === MODELS.klein9) return 1363.64 + Math.max(0, w * h / 1048576 - 1) * 181.82 + nIn * 181.82;
  if (model === MODELS.dev) return 20 * (18.75 * nIn + 37.5 * tiles(w, h));
  return 5.37 * 4 * nIn + 26.05 * tiles(w, h);
}
async function vizCodes(env) {
  const ck = 'vzf:codes';
  try { const c = await env.ITQAN_KV.get(ck, 'json'); if (c && Date.now() - c.t < 600e3) return c.list; } catch { }
  const list = []; let cursor;
  do {
    const r = await env.ITQAN_KV.list({ prefix: LIC_PREFIX, cursor, limit: 1000 });
    const recs = await Promise.all(r.keys.map(k => env.ITQAN_KV.get(k.name, 'json')));
    for (const rec of recs) if (rec && codeState(rec) === 'active' && ((rec.tools || []).includes('*') || (rec.tools || []).includes('viz'))) list.push({ code: rec.code, share: Math.max(0, Math.min(100, Number(rec.freeShare) || 0)) });
    cursor = r.list_complete ? null : r.cursor;
  } while (cursor);
  try { await env.ITQAN_KV.put(ck, JSON.stringify({ t: Date.now(), list }), { expirationTtl: 3600 }); } catch { }
  return list;
}
async function budgetOf(env) { try { const c = await getConfig(env); return Math.max(0, Number(c?.viz?.freeNeurons) || 10000); } catch { return 10000; } }
async function shareOf(env, code) {
  const B = await budgetOf(env), list = [...await vizCodes(env)];
  if (!list.some(x => x.code === code)) list.push({ code, share: 0 });
  const me = list.find(x => x.code === code), fixed = list.reduce((a, x) => a + x.share, 0), rest = list.filter(x => !x.share).length;
  const share = me.share ? B * me.share / 100 : rest ? B * Math.max(0, 100 - fixed) / 100 / rest : 0;
  return { budget: B, share: Math.floor(share), codes: list.length };
}
const usedOf = async (env, k) => Number(await env.ITQAN_KV?.get(k)) || 0;

export async function onRequestGet({ request, env }) {
  const out = { available: !!env.AI, models: Object.keys(MODELS) };
  const token = new URL(request.url).searchParams.get('token');
  if (token && env.ITQAN_KV) {
    const lic = await checkLicense(env, token, 'viz');
    if (lic.ok) {
      const s = await shareOf(env, lic.rec.code), used = await usedOf(env, `vzfn:${dayUTC()}:${lic.rec.code}`), all = await usedOf(env, `vzfn:${dayUTC()}:all`);
      const left = Math.max(0, Math.min(s.share - used, s.budget - all));
      out.quota = { ...s, used: Math.round(used), left: Math.round(left), images: Object.fromEntries(Object.entries(MODELS).map(([k, m]) => [k, Math.floor(left / estimate(m))])) };
    }
  }
  return json(out, 200, { 'cache-control': 'no-store' });
}
export async function onRequestPost({ request, env }) {
  if (!env.AI) return err('النماذج المجانية غير مفعّلة على الموقع بعد (يلزم ربط Workers AI باسم AI في إعدادات Cloudflare).', 503);
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const model = MODELS[b?.model] || MODELS.klein;
  const prompt = String(b?.prompt || '').slice(0, 4000).trim();
  if (!prompt) return err('اكتب وصفًا أولًا.');
  const imgs = [b.image, ...(Array.isArray(b.refs) ? b.refs : [])].filter(Boolean).slice(0, 4);
  if (!imgs.every(okImg)) return err('الصور غير صالحة أو كبيرة الحجم.');
  const w = Math.max(256, Math.min(1536, Math.round((+b.width || 1024) / 16) * 16)), h = Math.max(256, Math.min(1536, Math.round((+b.height || 1024) / 16) * 16));
  // الرصيد المجاني للموقع مخصص لأصحاب الأكواد، ويوزَّع بينهم (انظر shareOf)
  const lic = b.token ? await checkLicense(env, b.token, 'viz') : { ok: false };
  if (!lic.ok) return json({ error: 'النماذج المجانية على خادم إتقان متاحة لأصحاب كود الاشتراك. فعّل كودك، أو اربط حساب Cloudflare المجاني الخاص بك من «الحسابات».', quota: true }, 403);
  const cost = estimate(model, w, h, Math.max(1, imgs.length));
  const myKey = `vzfn:${dayUTC()}:${lic.rec.code}`, allKey = `vzfn:${dayUTC()}:all`;
  const s = await shareOf(env, lic.rec.code), used = await usedOf(env, myKey), all = await usedOf(env, allKey);
  const left = Math.min(s.share - used, s.budget - all);
  if (left < cost) {
    const alt = Object.entries(MODELS).filter(([, m]) => estimate(m, w, h, 1) <= left).map(([k]) => ({ klein: 'Klein', klein9: 'Klein 9B', dev: 'Dev' })[k]);
    return json({ error: `لا يكفي رصيدك المجاني المتبقي اليوم لهذا النموذج${alt.length ? ` — ما زال يكفي ${alt.join(' أو ')}` : ''}. يتجدد الرصيد الساعة 3:00 فجرًا بتوقيت السعودية${s.codes > 1 ? ` (الرصيد مقسوم على ${s.codes} أكواد مفعّلة)` : ''}.`, quota: true }, 429);
  }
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
  try { await Promise.all([env.ITQAN_KV.put(myKey, String(used + cost), { expirationTtl: 172800 }), env.ITQAN_KV.put(allKey, String(all + cost), { expirationTtl: 172800 })]); } catch { }
  return json({ image: { mime: 'image/png', data: image }, used: Math.round(used + cost), share: s.share });
}
