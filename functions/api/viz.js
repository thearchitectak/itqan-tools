import { json, err, getConfig, clientIp } from '../_lib/core.js';
import { aiError } from '../_lib/ai.js';
import { markDown } from '../_lib/status.js';
import { checkLicense } from '../_lib/license.js';
import { dayOf } from '../_lib/stats.js';
import { BUILTIN_TOOLS } from '../../public/assets/js/defaults.js';

// استوديو الإظهار بالذكاء الاصطناعي (Viz): تحرير صور الريندر عبر نماذج صور Gemini.
// التعليمات الأساسية ثابتة على الخادم لكل وضع، ويضيف المستخدم وصفه. الصور لا تُحفظ.
const MAX_B64 = 6_500_000;
const RATIOS = ['1:1', '3:2', '2:3', '3:4', '4:3', '4:5', '5:4', '9:16', '16:9', '21:9'];

const KEEP = 'Keep the exact same camera angle, perspective, framing, composition, architecture, geometry, layout and every object in the same position. Do not add, remove, move or resize any object. Do not add text, logos or watermarks.';
const ATMOS = {
  day: 'a bright clear midday with soft natural sunlight and a blue sky',
  morning: 'early morning with soft warm low sunlight and long gentle shadows',
  sunset: 'golden-hour sunset with warm orange sunlight, long shadows and a colorful sky',
  bluehour: 'blue hour dusk with a deep blue sky, interior and exterior artificial lights turned on and glowing warmly',
  night: 'night time with all artificial lights on (warm interior lights, facade and landscape lighting), dark sky',
  overcast: 'an overcast day with soft diffuse shadowless light and a grey cloudy sky',
  rain: 'a rainy day with wet reflective surfaces, puddles, rain drops and moody grey sky',
  snow: 'winter with fresh snow on the ground and surfaces, cold soft light',
  fog: 'misty foggy atmosphere with soft depth haze',
};
function buildPrompt(b) {
  // الاستوديو الجديد يرسل البرومبت كاملًا جاهزًا (مع الشروط الأساسية ومستوى الإبداع)
  if (b.raw) {
    const p = String(b.prompt || '').slice(0, 6000).trim() || 'Make this architectural image photorealistic.';
    const m = b.mask ? '\nThe image after the first one is a black-and-white mask: change ONLY the white region and keep everything else pixel-identical. Return the full image without the mask.' : '';
    const r = b.refs?.length || b.ref ? '\nThe remaining images are references: use them only for the style, materials, mood or elements they show, as the instructions say.' : '';
    return p + m + r;
  }
  const user = String(b.prompt || '').slice(0, 1500).trim();
  const extra = user ? `\nAdditional instructions from the user (follow them unless they conflict with the rules above): ${user}` : '';
  const refNote = b.ref ? '\nThe last image is a reference: use it ONLY as a reference for the materials, colors, mood or style it shows, not for its layout or content.' : '';
  switch (b.mode) {
    case 'realism': return `This is a 3D architectural visualization render. Transform it into a professional, photorealistic architectural photograph, as if shot by a high-end architectural photographer with a full-frame camera.
Improve realism: physically accurate global illumination and soft shadows, realistic reflections and glossiness, rich material micro-detail and texture, subtle natural imperfections and wear, realistic vegetation and fabrics, natural color grading, slight depth and atmosphere.
Keep all materials, their types and colors as they are. ${KEEP}${extra}${refNote}`;
    case 'sketch': return `This image is an architectural sketch, line drawing, clay render or untextured white model. Render it as a finished, photorealistic architectural visualization.
Follow its lines, proportions, openings and composition exactly; treat it as the precise design. Choose realistic, elegant, contemporary materials and lighting appropriate to the space unless the user specifies them. ${KEEP}${extra}${refNote}`;
    case 'atmos': return `This is an architectural image. Change ONLY the time of day, weather and lighting atmosphere to: ${ATMOS[b.atmos] || ATMOS.day}. Adjust sky, sunlight, shadows, artificial lights and reflections accordingly and realistically. ${KEEP}${extra}${refNote}`;
    case 'edit': return `The first image is an architectural image. The second image is a black-and-white mask of the same size: the WHITE area marks the only region to change; the black area must stay exactly as it is.
Apply this change only inside the white region, blending it seamlessly with the surrounding lighting, perspective and shadows: ${user || 'improve this area'}.
Everything outside the white region must remain pixel-identical. Return the full image (not only the edited part), without the mask.${refNote}`;
    case 'upscale': return `Recreate this exact image at a higher resolution with sharper, cleaner, more detailed textures and edges, removing noise, blur and compression artifacts. Do not change the content, colors, lighting or composition at all. ${KEEP}`;
    default: return `This is an architectural image. Edit it as follows: ${user || 'make it more photorealistic'}. ${KEEP}${refNote}`;
  }
}
const okImg = (x) => x && ['image/jpeg', 'image/png', 'image/webp'].includes(x.mime) && typeof x.data === 'string' && x.data.length && x.data.length <= MAX_B64;

export async function onRequestPost({ request, env }) {
  const cfg = await getConfig(env), V = cfg.viz || {};
  if (cfg.aiTools?.enabled === false) return err('الذكاء الاصطناعي في الأدوات متوقف حاليًا.', 403);
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  if (!(b?.raw && b.mode === 'create' && !b.image) && !okImg(b?.image)) return err('الصورة غير صالحة أو حجمها كبير جدًا.');
  if (b.mask && !okImg(b.mask)) return err('قناع التحديد غير صالح.');
  if (b.ref && !okImg(b.ref)) return err('الصورة المرجعية غير صالحة أو حجمها كبير جدًا.');
  if (b.refs != null && (!Array.isArray(b.refs) || b.refs.length > 3 || !b.refs.every(okImg))) return err('الصور المرجعية غير صالحة (ثلاث صور على الأكثر).');
  if (b.mode === 'edit' && !b.mask) return err('حدّد الجزء المراد تعديله أولًا.');

  const engines = (V.engines || []).filter(e => e.enabled !== false && e.model);
  const eng = engines.find(e => e.id === b.engine) || engines.find(e => e.id === V.defaultEngine) || engines[0];
  if (!eng) return err('لا يوجد محرك متاح حاليًا.', 503);
  const ORDER = ['1K', '2K', '4K'], size = ORDER.includes(b.size) ? b.size : '1K';
  if (ORDER.indexOf(size) > ORDER.indexOf(V.maxSize || '4K')) return err(`أعلى دقة متاحة حاليًا ${V.maxSize}.`);
  const cost = Math.max(1, Number(eng.cost) || 1) + (Number(V.sizeCost?.[size]) || 0);

  // الصلاحية والحد اليومي
  const t = BUILTIN_TOOLS.find(x => x.id === 'viz'), paid = !!(cfg.tools?.viz?.paid ?? t?.paid);
  let key, limit;
  if (paid) {
    const lic = await checkLicense(env, b.token, 'viz');
    if (!lic.ok) return json({ error: lic.error, license: true }, 403);
    key = `vizc:${dayOf()}:${lic.rec.code}`; limit = Number(lic.rec.dailyLimit) || Number(V.dailyPerCode) || 0;
  } else { key = `vizi:${dayOf()}:${clientIp(request)}`; limit = Number(V.freeDailyPerIp) || 0; }
  let used = 0;
  if (env.ITQAN_KV && limit > 0) {
    used = Number(await env.ITQAN_KV.get(key)) || 0;
    if (used + cost > limit) return json({ error: `وصلت إلى حد الاستخدام اليومي (${limit <= 10 && limit >= 3 ? limit + ' وحدات' : limit === 1 ? 'وحدة واحدة' : limit === 2 ? 'وحدتان' : limit + ' وحدة'}). يتجدد الحد غدًا، أو تواصل معنا لزيادته.`, limit: true, used }, 429);
  }

  let out;
  try {
    if (env.AI_MOCK === '1') out = b.image ? { mime: b.image.mime, data: b.image.data } : { mime: 'image/png', data: 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==' };
    else {
      if (!env.GEMINI_API_KEY) throw Object.assign(new Error('nokey'), { code: 'nokey' });
      const parts = b.image ? [{ inline_data: { mime_type: b.image.mime, data: b.image.data } }] : [];
      if (b.mask) parts.push({ inline_data: { mime_type: b.mask.mime, data: b.mask.data } });
      if (b.ref) parts.push({ inline_data: { mime_type: b.ref.mime, data: b.ref.data } });
      for (const x of b.refs || []) parts.push({ inline_data: { mime_type: x.mime, data: x.data } });
      parts.push({ text: buildPrompt(b) });
      const imageConfig = { imageSize: size }; if (RATIOS.includes(b.aspect)) imageConfig.aspectRatio = b.aspect;
      const call = (gc) => fetch(`https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(eng.model)}:generateContent`, {
        method: 'POST', headers: { 'content-type': 'application/json', 'x-goog-api-key': env.GEMINI_API_KEY },
        body: JSON.stringify({ contents: [{ role: 'user', parts }], generationConfig: gc }),
      });
      let r = await call({ responseModalities: ['IMAGE'], imageConfig });
      if (r.status === 400) r = await call({ responseModalities: ['IMAGE'] }); // نماذج لا تدعم إعدادات الدقة/النسبة
      const d = await r.json().catch(() => ({}));
      if (!r.ok) throw aiError('gemini', r.status, d?.error?.message);
      const part = (d.candidates?.[0]?.content?.parts || []).find(p => p.inlineData || p.inline_data);
      const inl = part && (part.inlineData || part.inline_data);
      if (!inl?.data) {
        const why = d.candidates?.[0]?.finishReason || d.promptFeedback?.blockReason || '';
        return err(why && /SAFETY|PROHIBITED|BLOCK/i.test(why) ? 'رفض المحرك هذا الطلب لأسباب تتعلق بسياسة المحتوى. عدّل الوصف أو الصورة وحاول مجددًا.' : 'لم يُرجع المحرك صورة. حاول مرة أخرى أو غيّر الوصف.', 502);
      }
      out = { mime: inl.mimeType || inl.mime_type || 'image/png', data: inl.data };
    }
  } catch (e) {
    if (['credit', 'quota', 'auth', 'nokey'].includes(e.code)) { await markDown(env, 'gemini', e.code); return json({ error: 'المحرك غير متاح حاليًا: ' + (e.code === 'quota' ? 'انتهت الحصة المتاحة، وقد يحتاج نموذج الصور إلى تفعيل الدفع في حساب Google.' : e.code === 'nokey' ? 'لم يُضبط مفتاح Gemini على الخادم.' : 'تحقّق من مفتاح Gemini أو رصيده.'), unavailable: true }, 503); }
    return err('تعذّر التوليد: ' + (e.message || 'خطأ غير معروف'), 502);
  }
  if (env.ITQAN_KV && limit > 0) { try { await env.ITQAN_KV.put(key, String(used + cost), { expirationTtl: 90000 }); } catch { } }
  return json({ image: out, used: used + cost, limit, cost, engine: eng.id });
}

// حالة الاستخدام اليومي للكود (للعرض في الأداة)
export async function onRequestGet({ request, env }) {
  const cfg = await getConfig(env), V = cfg.viz || {};
  const token = new URL(request.url).searchParams.get('token') || '';
  const engines = (V.engines || []).filter(e => e.enabled !== false && e.model).map(e => ({ id: e.id, label: e.label, cost: e.cost }));
  let used = 0, limit = 0;
  const t = BUILTIN_TOOLS.find(x => x.id === 'viz'), paid = !!(cfg.tools?.viz?.paid ?? t?.paid);
  if (paid && token) { const lic = await checkLicense(env, token, 'viz'); if (lic.ok) { limit = Number(lic.rec.dailyLimit) || Number(V.dailyPerCode) || 0; used = Number(await env.ITQAN_KV?.get(`vizc:${dayOf()}:${lic.rec.code}`)) || 0; } }
  else if (!paid) { limit = Number(V.freeDailyPerIp) || 0; used = Number(await env.ITQAN_KV?.get(`vizi:${dayOf()}:${clientIp(request)}`)) || 0; }
  return json({ engines, defaultEngine: V.defaultEngine, maxSize: V.maxSize || '4K', sizeCost: V.sizeCost || {}, used, limit });
}
