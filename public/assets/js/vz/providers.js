// محرك النماذج المتعددة في استوديو Viz: الحسابات (مفاتيح المستخدم تُحفظ على جهازه فقط)، قائمة النماذج،
// واستدعاء موحّد يعيد صورًا أو فيديو أو موديلًا ثلاثي الأبعاد، مع تصنيف الأخطاء (حد الاستخدام، الحساب، المحتوى).
import { licenseToken } from '../license.js';
import { CONFIG } from '../app.js';
import { GUARD, GUARD_SHORT } from './prompts.js';

/* ---------------- المزوّدون ---------------- */
export const PROVIDERS = {
  free: { name: 'نماذج مجانية مفتوحة المصدر (FLUX.2 على خادم إتقان)', short: 'مجاني — إتقان', kinds: ['image'], key: false, free: true, hint: 'تعمل دون أي حساب، لكن رصيدها اليومي مشترك بين كل زوار الموقع فينفد سريعًا. يتجدد يوميًا الساعة 3:00 فجرًا بتوقيت السعودية. للاستخدام اليومي الكثير اربط حساب Cloudflare الخاص بك (مجاني) أدناه.' },
  cloudflare: { name: 'حسابك في Cloudflare — FLUX.2 مجانًا (موصى به)', short: 'Cloudflare (حسابك)', kinds: ['image'], key: true, free: true, fields: [['acc', 'Account ID'], ['tok', 'API Token']], url: 'https://dash.cloudflare.com/profile/api-tokens',
    hint: 'حساب Cloudflare المجاني يمنحك رصيدًا يوميًا خاصًا بك وحدك (10,000 Neuron) يتجدد كل يوم الساعة 3:00 فجرًا بتوقيت السعودية: نحو 80 صورة يوميًا بـ Klein، أو 6 بـ Klein 9B، أو صورتين بـ Dev. الخطوات: أنشئ حسابًا مجانيًا في dash.cloudflare.com ← انسخ Account ID من صفحة Workers AI ← أنشئ API Token من قالب «Workers AI» ← الصقهما هنا.' },
  pollinations: { name: 'Pollinations (مجاني بمفتاح مجاني)', short: 'Pollinations', kinds: ['image'], key: true, optionalKey: true, free: true, url: 'https://enter.pollinations.ai',
    hint: 'دون مفتاح يعمل نموذج «FLUX من النص» فقط (صورة كل 45 ثانية). سجّل مجانًا في enter.pollinations.ai وأنشئ مفتاحًا لتفتح نماذج تحرير الصور (Kontext و Klein و Wan و GPT Image) برصيد Pollen يومي مجاني يتجدد كل يوم.' },
  site: { name: 'رصيد إتقان (كود الاشتراك)', short: 'إتقان', kinds: ['image', 'text'], key: false, hint: 'يعمل بكود اشتراكك في الموقع دون أي حساب خارجي، ضمن حدك اليومي.' },
  google: { name: 'Google AI Studio (Gemini و Nano Banana)', short: 'Google', kinds: ['image', 'text'], key: true, url: 'https://aistudio.google.com/apikey', hint: 'أنشئ مفتاحًا مجانيًا من Google AI Studio والصقه هنا.' },
  openrouter: { name: 'OpenRouter (عشرات النماذج بحساب واحد)', short: 'OpenRouter', kinds: ['image', 'text'], key: true, oauth: true, url: 'https://openrouter.ai/keys', hint: 'سجّل الدخول بحسابك في OpenRouter بضغطة واحدة، والرصيد من حسابك.' },
  fal: { name: 'fal.ai (Kling و Veo و Seedance و Nano Banana و 3D)', short: 'fal', kinds: ['image', 'video', 'v2v', '3d'], key: true, url: 'https://fal.ai/dashboard/keys', hint: 'حساب واحد يفتح أفضل نماذج الصور والفيديو والـ 3D. أنشئ مفتاح API والصقه هنا.' },
  openai: { name: 'ChatGPT — OpenAI (GPT Image)', short: 'ChatGPT', kinds: ['image', 'text'], key: true, url: 'https://platform.openai.com/api-keys', hint: 'نماذج الصور نفسها التي يستخدمها ChatGPT. تحتاج مفتاح API من platform.openai.com برصيد مدفوع؛ اشتراك ChatGPT Plus وحده لا يكفي لأن OpenAI تفصل بينهما.' },
  meshy: { name: 'Meshy (موديلات 3D)', short: 'Meshy', kinds: ['3d'], key: true, url: 'https://www.meshy.ai/settings/api', hint: 'مفتاح API من حسابك في Meshy لتحويل الصور إلى موديلات 3D.' },
};

/* ---------------- النماذج ---------------- */
// fam = طريقة بناء الطلب. القائمة قابلة للتعديل من لوحة التحكم (vizStudio.models) دون تعديل الكود.
const B = { p: 'دقيق', q: 'جودة', f: 'سريع', c: 'اقتصادي', a: 'صوت', e: 'بداية ونهاية', r: 'عناصر ثابتة' };
export const DEFAULT_MODELS = [
  // الصور — مجانية
  { id: 'cf-klein', prov: 'cloudflare', kind: 'image', name: 'FLUX.2 Klein — حسابك', model: 'klein', fam: 'cf', badges: ['مجاني', B.f], refs: 3, aspect: true, cost: '≈ 80 صورة يوميًا' },
  { id: 'cf-klein9', prov: 'cloudflare', kind: 'image', name: 'FLUX.2 Klein 9B — حسابك', model: 'klein9', fam: 'cf', badges: ['مجاني', B.q], refs: 3, aspect: true, cost: '≈ 6 صور يوميًا' },
  { id: 'cf-dev', prov: 'cloudflare', kind: 'image', name: 'FLUX.2 Dev — حسابك (أدق)', model: 'dev', fam: 'cf', badges: ['مجاني', B.p], refs: 3, aspect: true, cost: '≈ صورتان يوميًا' },
  { id: 'free-klein', prov: 'free', kind: 'image', name: 'FLUX.2 Klein', model: 'klein', fam: 'cf', badges: ['مجاني', B.f], refs: 3, aspect: true, cost: 'رصيد مشترك' },
  { id: 'free-klein9', prov: 'free', kind: 'image', name: 'FLUX.2 Klein 9B', model: 'klein9', fam: 'cf', badges: ['مجاني', B.q], refs: 3, aspect: true, cost: 'رصيد مشترك' },
  { id: 'free-dev', prov: 'free', kind: 'image', name: 'FLUX.2 Dev (أبطأ وأدق)', model: 'dev', fam: 'cf', badges: ['مجاني', B.p], refs: 3, aspect: true, cost: 'رصيد مشترك — مكلف' },
  { id: 'pol-kontext', prov: 'pollinations', kind: 'image', name: 'FLUX Kontext — Pollinations', model: 'kontext', fam: 'pol', needKey: true, badges: ['مجاني', B.p], aspect: true, cost: 'بمفتاح مجاني' },
  { id: 'pol-klein', prov: 'pollinations', kind: 'image', name: 'FLUX.2 Klein — Pollinations', model: 'klein', fam: 'pol', needKey: true, badges: ['مجاني', B.f], aspect: true, cost: 'بمفتاح مجاني' },
  { id: 'pol-wan', prov: 'pollinations', kind: 'image', name: 'Wan 2.7 Image — Pollinations', model: 'wan-image', fam: 'pol', needKey: true, badges: ['مجاني', B.q], aspect: true, cost: 'بمفتاح مجاني' },
  { id: 'pol-gpt', prov: 'pollinations', kind: 'image', name: 'GPT Image Mini — Pollinations', model: 'gptimage', fam: 'pol', needKey: true, badges: ['مجاني'], aspect: true, cost: 'بمفتاح مجاني' },
  { id: 'pol-flux', prov: 'pollinations', kind: 'image', name: 'FLUX (إنشاء من النص) — Pollinations', model: 'flux', fam: 'pol', badges: ['مجاني', B.f], aspect: true, t2iOnly: true, cost: 'دون مفتاح' },
  // ChatGPT (OpenAI)
  { id: 'oa-gpt-image-2', prov: 'openai', kind: 'image', model: 'gpt-image-2', name: 'GPT Image 2 (ChatGPT)', badges: [B.q, B.p], refs: 9, mask: true, aspect: true },
  { id: 'oa-gpt-image-1.5', prov: 'openai', kind: 'image', model: 'gpt-image-1.5', name: 'GPT Image 1.5', badges: [B.q], refs: 9, mask: true, aspect: true },
  { id: 'oa-gpt-image-1-mini', prov: 'openai', kind: 'image', model: 'gpt-image-1-mini', name: 'GPT Image Mini', badges: [B.f, B.c], refs: 9, mask: true, aspect: true },
  // الصور
  { id: 'site', prov: 'site', kind: 'image', name: 'Nano Banana — رصيد إتقان', fam: 'site', badges: [B.q], res: ['1K', '2K', '4K'], aspect: true, refs: 3, mask: true },
  { id: 'fal-nbp', prov: 'fal', kind: 'image', name: 'Nano Banana Pro', ep: 'fal-ai/nano-banana-pro/edit', t2i: 'fal-ai/nano-banana-pro', fam: 'img-urls', badges: [B.p, B.q], res: ['1K', '2K', '4K'], aspect: true, refs: 13, mask: true, cost: '≈ $0.15' },
  { id: 'fal-nb2', prov: 'fal', kind: 'image', name: 'Nano Banana 2', ep: 'fal-ai/nano-banana-2/edit', t2i: 'fal-ai/nano-banana-2', fam: 'img-urls', badges: [B.q, B.f], res: ['1K', '2K', '4K'], aspect: true, refs: 13, mask: true, cost: '≈ $0.08' },
  { id: 'fal-nb', prov: 'fal', kind: 'image', name: 'Nano Banana', ep: 'fal-ai/nano-banana/edit', t2i: 'fal-ai/nano-banana', fam: 'img-urls', badges: [B.f, B.c], aspect: true, refs: 3, mask: true, cost: '≈ $0.04' },
  { id: 'fal-seedream', prov: 'fal', kind: 'image', name: 'Seedream 4', ep: 'fal-ai/bytedance/seedream/v4/edit', t2i: 'fal-ai/bytedance/seedream/v4/text-to-image', fam: 'img-urls', badges: [B.q], refs: 9, cost: '≈ $0.03' },
  { id: 'fal-kontext', prov: 'fal', kind: 'image', name: 'FLUX Kontext Pro', ep: 'fal-ai/flux-pro/kontext', t2i: 'fal-ai/flux-pro/kontext/text-to-image', fam: 'img-url', badges: [B.p], aspect: true, cost: '≈ $0.04' },
  // الفيديو: صورة ← فيديو
  { id: 'fal-kling3', prov: 'fal', kind: 'video', name: 'Kling 3.0 Turbo', ep: 'fal-ai/kling-video/v3/turbo/standard/image-to-video', fam: 'kling3', badges: [B.f, B.a], durations: [3, 5, 8, 10, 15], multishot: true, cost: '≈ $0.06' + ' لكل ثانية' },
  { id: 'fal-kling25', prov: 'fal', kind: 'video', name: 'Kling 2.5 Turbo Pro', ep: 'fal-ai/kling-video/v2.5-turbo/pro/image-to-video', fam: 'kling-i2v', badges: [B.q, B.e], durations: [5, 10], endFrame: true, cost: '≈ $0.07' + ' لكل ثانية' },
  { id: 'fal-klingo1', prov: 'fal', kind: 'video', name: 'Kling O1 (بداية ونهاية)', ep: 'fal-ai/kling-video/o1/image-to-video', fam: 'kling-o1', badges: [B.p, B.e], durations: [3, 5, 8, 10], endFrame: true, cost: '≈ $0.11' + ' لكل ثانية' },
  { id: 'fal-klingo1ref', prov: 'fal', kind: 'video', name: 'Kling O1 (عناصر ثابتة)', ep: 'fal-ai/kling-video/o1/reference-to-video', fam: 'kling-o1-ref', badges: [B.r], durations: [5, 10], elements: true, cost: '≈ $0.11' + ' لكل ثانية' },
  { id: 'fal-veo31', prov: 'fal', kind: 'video', name: 'Veo 3.1', ep: 'fal-ai/veo3.1/image-to-video', flf: 'fal-ai/veo3.1/first-last-frame-to-video', fam: 'veo', badges: [B.q, B.a, B.e], durations: [4, 6, 8], endFrame: true, vres: ['720p', '1080p'], cost: '≈ $0.40' + ' لكل ثانية' },
  { id: 'fal-veo31f', prov: 'fal', kind: 'video', name: 'Veo 3.1 Fast', ep: 'fal-ai/veo3.1/fast/image-to-video', flf: 'fal-ai/veo3.1/fast/first-last-frame-to-video', fam: 'veo', badges: [B.f, B.e], durations: [4, 6, 8], endFrame: true, vres: ['720p', '1080p'], cost: '≈ $0.15' + ' لكل ثانية' },
  { id: 'fal-veoref', prov: 'fal', kind: 'video', name: 'Veo 3.1 (عناصر ثابتة)', ep: 'fal-ai/veo3.1/reference-to-video', fam: 'veo-ref', badges: [B.r, B.q], durations: [8], vres: ['720p', '1080p'], elements: true, cost: '≈ $0.40' + ' لكل ثانية' },
  { id: 'fal-seedance', prov: 'fal', kind: 'video', name: 'Seedance Pro', ep: 'fal-ai/bytedance/seedance/v1/pro/image-to-video', fam: 'seedance', badges: [B.q, B.c, B.e], durations: [5, 10], endFrame: true, vres: ['480p', '720p', '1080p'], cost: '≈ $0.06' + ' لكل ثانية' },
  // فيديو ← فيديو
  { id: 'fal-klingo1edit', prov: 'fal', kind: 'v2v', name: 'Kling O1 Edit (يحافظ على الحركة)', ep: 'fal-ai/kling-video/o1/video-to-video/edit', fam: 'kling-v2v', badges: [B.p, B.r], elements: true, cost: '≈ $0.17' + ' لكل ثانية' },
  { id: 'fal-klingo1next', prov: 'fal', kind: 'v2v', name: 'Kling O1 (لقطة جديدة من الفيديو)', ep: 'fal-ai/kling-video/o1/video-to-video/reference', fam: 'kling-v2v', badges: [B.q], creativeOnly: true, cost: '≈ $0.17' + ' لكل ثانية' },
  { id: 'fal-lumamod', prov: 'fal', kind: 'v2v', name: 'Luma Ray 2 Modify', ep: 'fal-ai/luma-dream-machine/ray-2/modify', fam: 'luma-v2v', badges: [B.q], cost: '≈ $0.35' + ' لكل ثانية' },
  // 3D
  { id: 'fal-hy3', prov: 'fal', kind: '3d', name: 'Hunyuan3D 3', ep: 'fal-ai/hunyuan3d-v3/image-to-3d', fam: '3d-hy', badges: [B.q], cost: '≈ $0.30' },
  { id: 'fal-tripo', prov: 'fal', kind: '3d', name: 'Tripo 2.5', ep: 'tripo3d/tripo/v2.5/image-to-3d', fam: '3d-tripo', badges: [B.f], cost: '≈ $0.30' },
  { id: 'meshy', prov: 'meshy', kind: '3d', name: 'Meshy', fam: 'meshy', badges: [B.p], cost: 'حسب رصيد Meshy' },
];
// نماذج Google و OpenRouter و OpenAI تُقرأ من حساب المستخدم مباشرة (فتظهر أحدث النماذج تلقائيًا)
let dynamic = [];
export function allModels(kind) {
  const extra = Array.isArray(CONFIG.vizStudio?.models) ? CONFIG.vizStudio.models : [];
  const map = new Map(); for (const m of [...DEFAULT_MODELS, ...extra, ...dynamic]) if (m?.id) map.set(m.id, { ...map.get(m.id), ...m });
  return [...map.values()].filter(m => m.enabled !== false && (!kind || m.kind === kind));
}

/* ---------------- الحسابات (على جهاز المستخدم فقط) ---------------- */
const KK = 'itq-vz-keys';
export const keys = () => { try { return JSON.parse(localStorage.getItem(KK) || '{}'); } catch { return {}; } };
export function setKey(p, v) { const k = keys(); if (v) k[p] = v; else delete k[p]; try { localStorage.setItem(KK, JSON.stringify(k)); } catch { } dynamic = dynamic.filter(m => m.prov !== p); }
export const connected = (p) => p === 'site' || p === 'free' || (PROVIDERS[p]?.optionalKey) ? true : !!keys()[p];
export const usable = (m) => connected(m.prov) && !(m.needKey && !keys()[m.prov]);

/* ---------------- الشبكة: مباشر ثم عبر خادم الموقع ---------------- */
const viaProxy = new Set(['api.cloudflare.com']); // واجهة Cloudflare لا تسمح بالاتصال من المتصفح مباشرة
async function net(url, init = {}) {
  const host = new URL(url).hostname;
  if (!viaProxy.has(host)) {
    try { return await fetch(url, init); } catch (e) { if (e.name === 'AbortError') throw e; viaProxy.add(host); }
  }
  return fetch('/api/aiproxy?u=' + encodeURIComponent(url), init);
}
export class AIError extends Error { constructor(msg, code, prov) { super(msg); this.code = code; this.prov = prov; } }
function classify(prov, status, msg) {
  const m = String(msg || '').toLowerCase();
  if (status === 429 || /quota|rate.?limit|exhaust|insufficient|credit|balance|billing|payment|exceeded|limit reached|402/.test(m) || status === 402) return 'quota';
  if (status === 401 || status === 403 || /api key|unauthori|forbidden|invalid key|permission/.test(m)) return 'auth';
  if (/safety|policy|prohibit|blocked|nsfw|content/.test(m)) return 'safety';
  return 'other';
}
const MSG = { quota: 'توقف النموذج بسبب حد الاستخدام أو نفاد الرصيد', auth: 'المفتاح غير صالح أو لا يملك صلاحية لهذا النموذج', safety: 'رفض النموذج الطلب لأسباب تتعلق بسياسة المحتوى', other: 'تعذّر التنفيذ' };
async function fail(prov, r) {
  let d = null, t = ''; try { t = await r.text(); d = JSON.parse(t); } catch { }
  const msg = d?.error?.message || d?.detail?.[0]?.msg || (typeof d?.detail === 'string' ? d.detail : '') || d?.error || d?.message || t.slice(0, 300) || r.statusText;
  const code = classify(prov, r.status, typeof msg === 'string' ? msg : JSON.stringify(msg));
  throw new AIError(`${MSG[code]}: ${typeof msg === 'string' ? msg : JSON.stringify(msg)}`.slice(0, 400), code, prov);
}

/* ---------------- أدوات الصور ---------------- */
export const blobToDataUrl = (b) => new Promise((res, rej) => { const fr = new FileReader(); fr.onload = () => res(fr.result); fr.onerror = rej; fr.readAsDataURL(b); });
const splitData = async (b) => { const u = await blobToDataUrl(b); return { mime: b.type || 'image/png', data: u.split(',')[1] }; };
const fetchBlob = async (url) => { if (url.startsWith('data:')) return (await fetch(url)).blob(); const r = await net(url); if (!r.ok) throw new AIError('تعذّر تنزيل النتيجة من المزوّد.', 'other'); return r.blob(); };
// تصغير الصور الكبيرة قبل الإرسال (يكفي 2048 بكسل للجانب الأطول في التحرير)
export async function fitImage(blob, max = 2048, type = 'image/jpeg') {
  const bmp = await createImageBitmap(blob); const k = Math.min(1, max / Math.max(bmp.width, bmp.height));
  if (k === 1 && blob.size < 4_000_000 && /jpeg|png|webp/.test(blob.type)) return blob;
  const c = document.createElement('canvas'); c.width = Math.round(bmp.width * k); c.height = Math.round(bmp.height * k);
  c.getContext('2d').drawImage(bmp, 0, 0, c.width, c.height);
  return new Promise(res => c.toBlob(res, type, 0.92));
}

/* ---------------- fal: طابور الطلبات (يُحفظ رقم الطلب لاستكماله حتى بعد إغلاق البرنامج) ---------------- */
async function falSubmit(ep, input) {
  const r = await net('https://queue.fal.run/' + ep, { method: 'POST', headers: { authorization: 'Key ' + keys().fal, 'content-type': 'application/json' }, body: JSON.stringify(input) });
  if (!r.ok) await fail('fal', r);
  return r.json();
}
export async function falWait(job, onStatus, signal) {
  const H = { authorization: 'Key ' + keys().fal };
  for (let i = 0; i < 1200; i++) {
    if (signal?.aborted) throw new AIError('أُلغي الطلب.', 'other', 'fal');
    const r = await net(job.status_url, { headers: H });
    if (!r.ok && r.status !== 202) await fail('fal', r);
    const s = await r.json();
    onStatus?.(s.status === 'IN_QUEUE' ? `في الطابور${s.queue_position != null ? ' (' + (s.queue_position + 1) + ')' : ''}…` : 'جارٍ التوليد…');
    if (s.status === 'COMPLETED') {
      const rr = await net(job.response_url, { headers: H });
      if (!rr.ok) await fail('fal', rr);
      return rr.json();
    }
    await new Promise(res => setTimeout(res, i < 10 ? 2000 : 4000));
  }
  throw new AIError('انتهت مهلة الانتظار. يمكنك استكمال الطلب لاحقًا من المشروع.', 'other', 'fal');
}
// رفع ملف كبير (فيديو) إلى تخزين fal ليُمرَّر رابطه للنموذج
export async function falUpload(blob, name = 'input.bin') {
  if (blob.size < 6_000_000 && /^image\//.test(blob.type)) return blobToDataUrl(blob);
  const r = await net('https://rest.alpha.fal.ai/storage/upload/initiate?storage_type=fal-cdn-v3', { method: 'POST', headers: { authorization: 'Key ' + keys().fal, 'content-type': 'application/json' }, body: JSON.stringify({ content_type: blob.type || 'application/octet-stream', file_name: name }) });
  if (!r.ok) await fail('fal', r);
  const d = await r.json();
  const up = await fetch(d.upload_url, { method: 'PUT', headers: { 'content-type': blob.type || 'application/octet-stream' }, body: blob });
  if (!up.ok) throw new AIError('تعذّر رفع الملف إلى fal.', 'other', 'fal');
  return d.file_url;
}
const firstUrl = (d) => d?.images?.[0]?.url || d?.image?.url || d?.video?.url || d?.model_mesh?.url || d?.model_glb?.url || d?.model_urls?.glb?.url || d?.output?.url || '';

/* ---------------- الاستدعاء الموحّد ---------------- */
// task: { kind, prompt, image(Blob), mask(Blob), refs[Blob], end(Blob), video(Blob), res, aspect, n, duration, vres, audio, elements:[{front,refs[]}], level, negative, multi:[{prompt,duration}] }
// يعيد { images:[Blob] } أو { video:Blob } أو { mesh:Blob, ext } أو { pending } عند انقطاع الانتظار
export async function run(model, task, { onStatus, onJob, signal } = {}) {
  const prov = model.prov;
  if (!connected(prov)) throw new AIError(`اربط حسابك في ${PROVIDERS[prov]?.short || prov} أولًا من «الحسابات».`, 'auth', prov);
  if (prov === 'site') return runSite(model, task, onStatus);
  if (prov === 'free') return runFree(model, task, onStatus);
  if (prov === 'cloudflare') return runCloudflare(model, task, onStatus);
  if (prov === 'pollinations') return runPollinations(model, task, onStatus);
  if (prov === 'google') return runGoogle(model, task, onStatus);
  if (prov === 'openrouter') return runOpenRouter(model, task, onStatus);
  if (prov === 'openai') return runOpenAI(model, task, onStatus);
  if (prov === 'meshy') return runMeshy(model, task, onStatus, onJob, signal);
  if (prov === 'fal') {
    const { ep, input } = await falInput(model, task);
    onStatus?.('جارٍ الإرسال…');
    const job = await falSubmit(ep, input);
    onJob?.({ prov: 'fal', status_url: job.status_url, response_url: job.response_url, kind: model.kind });
    return falResult(await falWait(job, onStatus, signal), model.kind);
  }
  throw new AIError('مزوّد غير معروف.', 'other', prov);
}
export async function resume(job, { onStatus, signal } = {}) {
  if (job.prov === 'fal') return falResult(await falWait(job, onStatus, signal), job.kind);
  if (job.prov === 'meshy') return meshyWait(job, onStatus, signal);
  throw new AIError('لا يمكن استكمال هذا الطلب.', 'other', job.prov);
}
async function falResult(d, kind) {
  if (kind === 'image') { const urls = (d.images || []).map(x => x.url).filter(Boolean); if (!urls.length && firstUrl(d)) urls.push(firstUrl(d)); if (!urls.length) throw new AIError('لم يُرجع النموذج صورة.', 'other', 'fal'); return { images: await Promise.all(urls.map(fetchBlob)) }; }
  const url = firstUrl(d); if (!url) throw new AIError('لم يُرجع النموذج نتيجة.', 'other', 'fal');
  const blob = await fetchBlob(url);
  if (kind === '3d') return { mesh: blob, ext: (url.split('?')[0].split('.').pop() || 'glb').toLowerCase() };
  return { video: blob };
}
async function falInput(m, t) {
  const img = t.image ? await falUpload(await fitImage(t.image), 'image.jpg') : null;
  const refs = await Promise.all((t.refs || []).slice(0, m.refs || 3).map(async b => falUpload(await fitImage(b, 1536), 'ref.jpg')));
  const ar = t.aspect && t.aspect !== 'original' ? t.aspect : 'auto';
  switch (m.fam) {
    case 'img-urls': {
      const urls = [img, ...(t.mask ? [await falUpload(t.mask, 'mask.png')] : []), ...refs].filter(Boolean);
      const input = { prompt: t.prompt, num_images: t.n || 1 };
      if (urls.length) input.image_urls = urls;
      if (m.aspect) input.aspect_ratio = ar;
      if (m.res && t.res) input.resolution = t.res;
      return { ep: urls.length ? m.ep : (m.t2i || m.ep), input };
    }
    case 'img-url': {
      const input = { prompt: t.prompt, num_images: t.n || 1 };
      if (img) input.image_url = img; if (ar !== 'auto') input.aspect_ratio = ar;
      return { ep: img ? m.ep : (m.t2i || m.ep), input };
    }
    case 'kling3': {
      const input = { image_url: img, duration: String(t.duration || 5) };
      if (t.multi?.length > 1) input.multi_prompt = t.multi.map(s => ({ prompt: s.prompt, duration: String(s.duration) })); else input.prompt = t.prompt;
      return { ep: m.ep, input };
    }
    case 'kling-i2v': {
      const input = { prompt: t.prompt, image_url: img, duration: String(t.duration >= 10 ? 10 : 5) };
      if (t.end) input.tail_image_url = await falUpload(await fitImage(t.end), 'end.jpg');
      if (t.negative) input.negative_prompt = t.negative;
      return { ep: m.ep, input };
    }
    case 'kling-o1': {
      const input = { prompt: t.prompt + (t.end ? ' Start from @Image1 and end exactly at @Image2.' : ''), start_image_url: img, duration: String(t.duration || 5) };
      if (t.end) input.end_image_url = await falUpload(await fitImage(t.end), 'end.jpg');
      return { ep: m.ep, input };
    }
    case 'kling-o1-ref': {
      const elements = await elementsInput(t);
      const input = { prompt: t.prompt, image_urls: [img, ...refs].filter(Boolean).slice(0, 4), duration: String(t.duration >= 10 ? 10 : 5), aspect_ratio: ar === 'auto' ? '16:9' : ar };
      if (elements.length) input.elements = elements;
      return { ep: m.ep, input };
    }
    case 'veo': {
      const input = { prompt: t.prompt, duration: `${t.duration || 8}s`, resolution: t.vres || '720p', generate_audio: !!t.audio };
      if (ar !== 'auto') input.aspect_ratio = ar; else input.aspect_ratio = 'auto';
      if (t.end && m.flf) { input.first_frame_url = img; input.last_frame_url = await falUpload(await fitImage(t.end), 'end.jpg'); return { ep: m.flf, input }; }
      input.image_url = img; return { ep: m.ep, input };
    }
    case 'veo-ref': {
      const els = (t.elements || []).flatMap(e => [e.front, ...(e.refs || [])]).filter(Boolean);
      const urls = [img, ...await Promise.all(els.map(async b => falUpload(await fitImage(b, 1536), 'el.jpg'))), ...refs].filter(Boolean).slice(0, 3);
      return { ep: m.ep, input: { prompt: t.prompt, image_urls: urls, duration: '8s', resolution: t.vres || '720p', generate_audio: !!t.audio } };
    }
    case 'seedance': {
      const input = { prompt: t.prompt, image_url: img, duration: String(t.duration >= 10 ? 10 : 5), resolution: t.vres || '1080p', camera_fixed: !!t.cameraFixed };
      if (t.end) input.end_image_url = await falUpload(await fitImage(t.end), 'end.jpg');
      return { ep: m.ep, input };
    }
    case 'kling-v2v': {
      const video_url = await falUpload(t.video, 'source.mp4');
      const elements = await elementsInput(t);
      const input = { prompt: t.prompt, video_url };
      const imgs = [...refs]; if (imgs.length) input.image_urls = imgs.slice(0, 4 - elements.length);
      if (elements.length) input.elements = elements.slice(0, 4);
      return { ep: m.ep, input };
    }
    case 'luma-v2v': {
      const video_url = await falUpload(t.video, 'source.mp4');
      const mode = { conservative: 'adhere_1', balanced: 'flex_1', creative: 'reimagine_1' }[t.level] || 'flex_1';
      const input = { prompt: t.prompt, video_url, mode }; if (img) input.image_url = img;
      return { ep: m.ep, input };
    }
    case '3d-hy': return { ep: m.ep, input: { input_image_url: img, enable_pbr: t.pbr !== false, ...(t.faces ? { face_count: t.faces } : {}) } };
    case '3d-tripo': return { ep: m.ep, input: { image_url: img, texture: 'standard', pbr: t.pbr !== false, ...(t.faces ? { face_limit: t.faces } : {}), ...(t.quad ? { quad: true } : {}) } };
    default: return { ep: m.ep, input: { prompt: t.prompt, ...(img ? { image_url: img } : {}) } };
  }
}
async function elementsInput(t) {
  const out = [];
  for (const e of (t.elements || []).filter(e => e.front)) {
    out.push({ frontal_image_url: await falUpload(await fitImage(e.front, 1536), 'front.jpg'), reference_image_urls: await Promise.all((e.refs || []).slice(0, 3).map(async b => falUpload(await fitImage(b, 1536), 'ref.jpg'))) });
  }
  return out;
}

/* ---- النماذج المجانية: FLUX.2 على خادم الموقع ---- */
const sizeFor = async (t, long = 1024) => {
  let w = 1024, h = 1024;
  const ar = t.aspect && t.aspect !== 'original' ? t.aspect : t.aspectAuto;
  if (ar) { const [a, b] = ar.split(':').map(Number); if (a >= b) { w = long; h = Math.round(long * b / a); } else { h = long; w = Math.round(long * a / b); } }
  else if (t.image) { const bmp = await createImageBitmap(t.image); const k = long / Math.max(bmp.width, bmp.height); w = Math.round(bmp.width * k); h = Math.round(bmp.height * k); }
  return { w: Math.round(w / 16) * 16, h: Math.round(h / 16) * 16 };
};
// رصيدك اليومي المتبقي من النماذج المجانية (يُقسَّم رصيد الموقع على الأكواد المفعّلة)
let fq = null, fqT = 0;
export async function freeQuota(force) {
  if (!force && fq && Date.now() - fqT < 60e3) return fq;
  const tk = licenseToken(); if (!tk) return null;
  try { const d = await (await fetch('/api/vzfree?token=' + encodeURIComponent(tk))).json(); fq = d.quota || null; fqT = Date.now(); } catch { }
  return fq;
}
async function runFree(m, t, onStatus) {
  onStatus?.('جارٍ التوليد بالنموذج المجاني…');
  const { w, h } = await sizeFor(t);
  const body = { model: m.model, prompt: t.prompt.slice(0, 4000), width: w, height: h, token: licenseToken() };
  // FLUX.2 Klein يقبل صور إدخال أكبر (تفاصيل أدق وهلوسة أقل)، و Dev يقبل 512 بكسل فقط
  let inSize = m.model === 'dev' ? 512 : 1024;
  const prep = async () => {
    if (t.image) body.image = await splitData(await fitImage(t.image, inSize, 'image/jpeg'));
    if (t.refs?.length) body.refs = await Promise.all(t.refs.slice(0, 3).map(async b => splitData(await fitImage(b, Math.min(inSize, 768), 'image/jpeg'))));
  };
  await prep();
  const out = [];
  for (let i = 0; i < (t.n || 1); i++) {
    let r = await fetch('/api/vzfree', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
    if (!r.ok && r.status !== 429 && inSize > 512 && t.image) { inSize = 512; await prep(); r = await fetch('/api/vzfree', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) }); }
    const d = await r.json().catch(() => ({}));
    if (!r.ok) { if (out.length) break; throw new AIError(d.error || 'تعذّر التوليد بالنموذج المجاني.', d.quota || r.status === 429 ? 'quota' : 'other', 'free'); }
    out.push(await (await fetch(`data:${d.image.mime};base64,${d.image.data}`)).blob());
  }
  fqT = 0;
  return { images: out };
}
/* ---- Pollinations (مجاني، المفتاح اختياري) ---- */
async function runPollinations(m, t, onStatus) {
  const key = keys().pollinations;
  if (m.needKey && !key) throw new AIError('هذا النموذج يحتاج مفتاح Pollinations المجاني. سجّل في enter.pollinations.ai وأنشئ مفتاحًا ثم الصقه في «الحسابات».', 'auth', 'pollinations');
  onStatus?.('جارٍ تجهيز الصورة…');
  const { w, h } = await sizeFor(t, key ? 1024 : 768);
  let imageUrl = '';
  if (t.image && !m.t2iOnly) {
    const x = await splitData(await fitImage(t.image, 1280, 'image/jpeg'));
    const r = await fetch('/api/vztmp', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(x) });
    const d = await r.json().catch(() => ({})); if (!r.ok) throw new AIError(d.error || 'تعذّر تجهيز الصورة.', 'other', 'pollinations');
    imageUrl = d.url;
  }
  const out = [];
  for (let i = 0; i < (t.n || 1); i++) {
    onStatus?.(key ? 'جارٍ التوليد عبر Pollinations…' : 'جارٍ التوليد (الطابور المجاني قد يستغرق دقيقة)…');
    const q = new URLSearchParams({ model: m.model, width: w, height: h, nologo: 'true', enhance: 'false', private: 'true', seed: String(Math.floor(Math.random() * 1e9)) });
    if (imageUrl) q.set('image', imageUrl);
    const pr = t.prompt.length > 1800 ? t.prompt.replace(GUARD, GUARD_SHORT) : t.prompt;
    // بمفتاح: الواجهة الحديثة gen.pollinations.ai (كل النماذج المجانية)، ودونه: الواجهة الكلاسيكية (FLUX فقط)
    const url = key ? `https://gen.pollinations.ai/image/${encodeURIComponent(pr.slice(0, 1900))}?${q}` : `https://image.pollinations.ai/prompt/${encodeURIComponent(pr.slice(0, 1900))}?${q}`;
    const r = await net(url, { headers: key ? { authorization: 'Bearer ' + key } : {} });
    if (r.status === 402 || r.status === 429) { if (out.length) break; throw new AIError(key ? 'انتهى رصيد Pollen المجاني لهذا اليوم في حسابك، ويتجدد تلقائيًا كل يوم. تابع بنموذج آخر الآن.' : 'الطابور المجاني دون مفتاح يسمح بصورة كل 45 ثانية تقريبًا. انتظر قليلًا ثم أعد المحاولة، أو أضف مفتاحًا مجانيًا.', 'quota', 'pollinations'); }
    if (!r.ok || !(r.headers.get('content-type') || '').startsWith('image/')) { if (out.length) break; await fail('pollinations', r); }
    out.push(await r.blob());
  }
  return { images: out };
}

/* ---- حساب Cloudflare الخاص بالمستخدم: Workers AI برصيده اليومي المجاني ---- */
const CF_MODELS = { klein: 'flux-2-klein-4b', klein9: 'flux-2-klein-9b', dev: 'flux-2-dev' };
const cfCred = () => { const [acc, tok] = String(keys().cloudflare || '').split('|'); return { acc: (acc || '').trim(), tok: (tok || '').trim() }; };
async function runCloudflare(m, t, onStatus) {
  const { acc, tok } = cfCred(); if (!acc || !tok) throw new AIError('أدخل Account ID و API Token من حساب Cloudflare في «الحسابات».', 'auth', 'cloudflare');
  const { w, h } = await sizeFor(t);
  const inSize = m.model === 'dev' ? 512 : 1024;
  const imgs = [t.image, ...(t.refs || []).slice(0, 3)].filter(Boolean);
  const blobs = await Promise.all(imgs.map((b, i) => fitImage(b, i ? Math.min(inSize, 768) : inSize, 'image/jpeg')));
  const url = `https://api.cloudflare.com/client/v4/accounts/${encodeURIComponent(acc)}/ai/run/@cf/black-forest-labs/${CF_MODELS[m.model] || CF_MODELS.klein}`;
  const out = [];
  for (let i = 0; i < (t.n || 1); i++) {
    onStatus?.('جارٍ التوليد في حسابك على Cloudflare…');
    const f = new FormData();
    f.append('prompt', t.prompt.slice(0, 4000)); f.append('width', String(w)); f.append('height', String(h));
    if (m.model === 'dev') f.append('steps', '25');
    blobs.forEach((b, k) => f.append('input_image_' + k, b, 'in' + k + '.jpg'));
    const r = await net(url, { method: 'POST', headers: { authorization: 'Bearer ' + tok }, body: f });
    const d = await r.json().catch(() => null);
    const img = d?.result?.image || d?.image;
    if (!r.ok || !img) {
      if (out.length) break;
      const msg = d?.errors?.map(e => e.message).join(' — ') || d?.error || r.statusText || 'تعذّر التوليد';
      if (/neuron|allocation|daily|limit|quota|4006/i.test(msg) || r.status === 429) throw new AIError('انتهى رصيدك اليومي المجاني في Cloudflare، ويتجدد الساعة 3:00 فجرًا بتوقيت السعودية. جرّب Klein الأقل استهلاكًا أو تابع بنموذج آخر.', 'quota', 'cloudflare');
      throw new AIError(`${MSG[classify('cloudflare', r.status, msg)]}: ${msg}`.slice(0, 400), classify('cloudflare', r.status, msg), 'cloudflare');
    }
    out.push(await (await fetch('data:image/png;base64,' + img)).blob());
  }
  return { images: out };
}

/* ---- رصيد الموقع ---- */
async function runSite(m, t, onStatus) {
  onStatus?.('جارٍ التوليد…');
  const body = { raw: true, mode: t.image ? (t.mask ? 'edit' : 'custom') : 'create', prompt: t.prompt, engine: t.siteEngine || undefined, size: t.res || '1K', aspect: t.aspect && t.aspect !== 'original' ? t.aspect : t.aspectAuto, token: licenseToken() };
  if (t.image) body.image = await splitData(await fitImage(t.image));
  if (t.mask) body.mask = await splitData(t.mask);
  if (t.refs?.length) body.refs = await Promise.all(t.refs.slice(0, 3).map(async b => splitData(await fitImage(b, 1536))));
  const out = [];
  for (let i = 0; i < (t.n || 1); i++) {
    const r = await fetch('/api/viz', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
    const d = await r.json().catch(() => ({}));
    if (!r.ok) { if (out.length) break; throw new AIError(d.error || 'تعذّر التوليد.', r.status === 429 || /حد الاستخدام|الحصة|غير متاح حاليًا|الدفع|الرصيد/.test(d.error || '') ? 'quota' : d.license ? 'auth' : 'other', 'site'); }
    out.push(await (await fetch(`data:${d.image.mime};base64,${d.image.data}`)).blob());
  }
  return { images: out };
}
/* ---- Google ---- */
async function runGoogle(m, t, onStatus) {
  onStatus?.('جارٍ التوليد…');
  const parts = [];
  for (const b of [t.image, t.mask, ...(t.refs || [])].filter(Boolean)) { const x = await splitData(b === t.mask ? b : await fitImage(b)); parts.push({ inline_data: { mime_type: x.mime, data: x.data } }); }
  parts.push({ text: t.prompt });
  const call = (gc) => net(`https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(m.model)}:generateContent`, { method: 'POST', headers: { 'content-type': 'application/json', 'x-goog-api-key': keys().google }, body: JSON.stringify({ contents: [{ role: 'user', parts }], generationConfig: gc }) });
  const imageConfig = {}; if (t.res) imageConfig.imageSize = t.res; const ar = t.aspect && t.aspect !== 'original' ? t.aspect : t.aspectAuto; if (ar) imageConfig.aspectRatio = ar;
  const out = [];
  for (let i = 0; i < (t.n || 1); i++) {
    let r = await call({ responseModalities: ['IMAGE'], imageConfig });
    if (r.status === 400) r = await call({ responseModalities: ['IMAGE', 'TEXT'] });
    if (!r.ok) { if (out.length) break; await fail('google', r); }
    const d = await r.json();
    const p = (d.candidates?.[0]?.content?.parts || []).find(x => x.inlineData || x.inline_data);
    const inl = p && (p.inlineData || p.inline_data);
    if (!inl) { const why = d.candidates?.[0]?.finishReason || d.promptFeedback?.blockReason || ''; throw new AIError(why ? 'رفض النموذج الطلب: ' + why : 'لم يُرجع النموذج صورة.', /SAFETY|PROHIBIT|BLOCK/i.test(why) ? 'safety' : 'other', 'google'); }
    out.push(await (await fetch(`data:${inl.mimeType || inl.mime_type || 'image/png'};base64,${inl.data}`)).blob());
  }
  return { images: out };
}
/* ---- OpenRouter ---- */
async function runOpenRouter(m, t, onStatus) {
  onStatus?.('جارٍ التوليد…');
  const content = [];
  for (const b of [t.image, t.mask, ...(t.refs || [])].filter(Boolean)) content.push({ type: 'image_url', image_url: { url: await blobToDataUrl(b === t.mask ? b : await fitImage(b)) } });
  content.push({ type: 'text', text: t.prompt });
  const body = { model: m.model, messages: [{ role: 'user', content }], modalities: ['image', 'text'] };
  const ar = t.aspect && t.aspect !== 'original' ? t.aspect : t.aspectAuto; if (ar) body.image_config = { aspect_ratio: ar };
  const out = [];
  for (let i = 0; i < (t.n || 1); i++) {
    const r = await net('https://openrouter.ai/api/v1/chat/completions', { method: 'POST', headers: { authorization: 'Bearer ' + keys().openrouter, 'content-type': 'application/json', 'x-title': 'ITQAN Viz' }, body: JSON.stringify(body) });
    if (!r.ok) { if (out.length) break; await fail('openrouter', r); }
    const d = await r.json();
    const u = d.choices?.[0]?.message?.images?.[0]?.image_url?.url;
    if (!u) throw new AIError(d.error?.message || 'لم يُرجع النموذج صورة.', classify('openrouter', 200, d.error?.message), 'openrouter');
    out.push(await fetchBlob(u));
  }
  return { images: out };
}
/* ---- OpenAI ---- */
async function runOpenAI(m, t, onStatus) {
  onStatus?.('جارٍ التوليد…');
  const H = { authorization: 'Bearer ' + keys().openai };
  const ar = t.aspect && t.aspect !== 'original' ? t.aspect : t.aspectAuto;
  const size = !ar ? 'auto' : ['16:9', '3:2', '4:3', '21:9', '5:4'].includes(ar) ? '1536x1024' : ['9:16', '2:3', '3:4', '4:5'].includes(ar) ? '1024x1536' : '1024x1024';
  let r;
  if (t.image) {
    const fd = new FormData(); fd.append('model', m.model); fd.append('prompt', t.prompt); fd.append('n', String(t.n || 1)); fd.append('size', size);
    for (const b of [t.image, ...(t.refs || [])]) fd.append('image[]', await fitImage(b, 1536, 'image/png'), 'image.png');
    if (t.mask) fd.append('mask', await openAIMask(t.mask), 'mask.png');
    r = await net('https://api.openai.com/v1/images/edits', { method: 'POST', headers: H, body: fd });
  } else r = await net('https://api.openai.com/v1/images/generations', { method: 'POST', headers: { ...H, 'content-type': 'application/json' }, body: JSON.stringify({ model: m.model, prompt: t.prompt, n: t.n || 1, size }) });
  if (!r.ok) await fail('openai', r);
  const d = await r.json();
  return { images: await Promise.all((d.data || []).map(x => x.b64_json ? fetch('data:image/png;base64,' + x.b64_json).then(r => r.blob()) : fetchBlob(x.url))) };
}
// قناع OpenAI: الجزء المراد تعديله شفاف
async function openAIMask(mask) {
  const bmp = await createImageBitmap(mask), c = document.createElement('canvas'); c.width = bmp.width; c.height = bmp.height;
  const x = c.getContext('2d'); x.drawImage(bmp, 0, 0); const d = x.getImageData(0, 0, c.width, c.height);
  for (let i = 0; i < d.data.length; i += 4) { const w = d.data[i] > 127; d.data[i] = d.data[i + 1] = d.data[i + 2] = 0; d.data[i + 3] = w ? 0 : 255; }
  x.putImageData(d, 0, 0); return new Promise(res => c.toBlob(res, 'image/png'));
}
/* ---- Meshy ---- */
async function runMeshy(m, t, onStatus, onJob, signal) {
  onStatus?.('جارٍ الإرسال…');
  const body = { image_url: await blobToDataUrl(await fitImage(t.image, 2048)), enable_pbr: t.pbr !== false, should_remesh: !!t.faces || !!t.quad, ...(t.faces ? { target_polycount: t.faces } : {}), ...(t.quad ? { topology: 'quad' } : {}) };
  const r = await net('https://api.meshy.ai/openapi/v1/image-to-3d', { method: 'POST', headers: { authorization: 'Bearer ' + keys().meshy, 'content-type': 'application/json' }, body: JSON.stringify(body) });
  if (!r.ok) await fail('meshy', r);
  const job = { prov: 'meshy', id: (await r.json()).result, kind: '3d' };
  onJob?.(job);
  return meshyWait(job, onStatus, signal);
}
async function meshyWait(job, onStatus, signal) {
  for (let i = 0; i < 900; i++) {
    if (signal?.aborted) throw new AIError('أُلغي الطلب.', 'other', 'meshy');
    const r = await net('https://api.meshy.ai/openapi/v1/image-to-3d/' + job.id, { headers: { authorization: 'Bearer ' + keys().meshy } });
    if (!r.ok) await fail('meshy', r);
    const d = await r.json();
    onStatus?.(`جارٍ بناء الموديل… ${d.progress || 0}%`);
    if (d.status === 'SUCCEEDED') { const u = d.model_urls?.glb || d.model_urls?.fbx || d.model_urls?.obj; return { mesh: await fetchBlob(u), ext: u.split('?')[0].split('.').pop() }; }
    if (d.status === 'FAILED' || d.status === 'CANCELED') throw new AIError('فشل بناء الموديل: ' + (d.task_error?.message || ''), classify('meshy', 200, d.task_error?.message), 'meshy');
    await new Promise(res => setTimeout(res, 4000));
  }
  throw new AIError('انتهت مهلة الانتظار. يمكنك استكمال الطلب لاحقًا من المشروع.', 'other', 'meshy');
}

/* ---------------- قراءة نماذج الحساب وفحص الاتصال ---------------- */
export async function refreshDynamic() {
  const k = keys(), out = [];
  if (k.google) {
    try {
      const d = await (await net('https://generativelanguage.googleapis.com/v1beta/models?pageSize=200', { headers: { 'x-goog-api-key': k.google } })).json();
      for (const x of d.models || []) {
        const id = x.name.replace('models/', '');
        if (/image/i.test(id) && (x.supportedGenerationMethods || []).includes('generateContent') && !/imagen/i.test(id))
          out.push({ id: 'g-' + id, prov: 'google', kind: 'image', model: id, name: (x.displayName || id).replace(/\(.*?\)/g, '').trim(), badges: /pro/i.test(id) ? [B.q, B.p] : /lite|flash/i.test(id) ? [B.f] : [], res: ['1K', '2K', '4K'], aspect: true, refs: 3, mask: true });
      }
    } catch { }
  }
  if (k.openrouter) {
    try {
      const d = await (await net('https://openrouter.ai/api/v1/models?output_modalities=image')).json();
      for (const x of (d.data || []).filter(x => (x.architecture?.output_modalities || []).includes('image')).slice(0, 40))
        out.push({ id: 'or-' + x.id, prov: 'openrouter', kind: 'image', model: x.id, name: x.name.replace(/^[^:]+:\s*/, ''), badges: [], aspect: true, refs: 3, cost: x.pricing?.image ? `≈ $${(+x.pricing.image).toFixed(3)}` : '' });
    } catch { }
  }
  dynamic = out;
  return out;
}

/* ---------------- نموذج نصي لكتابة البرومبتات وتحسينها ---------------- */
// يُستخدم حساب المستخدم إن وُجد، وإلا خدمة الموقع (بحد يومي)
export async function aiPrompt({ action, kind = 'image', tool = '', level = 'balanced', request = '', prompt = '', image = null }) {
  const SYS = 'You are a senior architectural visualization art director and prompt engineer. Respect the creativity level: conservative = preserve the source exactly; balanced = keep design/layout/camera, refine and add tasteful details; creative = reimagine on the same concept, massing and main lines. Include essentials (lighting, materials, camera/lens, realism, constraints). No text/logos in outputs. Reply ONLY with JSON {"prompt":"<English prompt>","title_ar":"<short Arabic title>","summary_ar":"<one Arabic sentence>","notes_ar":["<Arabic notes>"]}';
  const ask = action === 'write' ? `Task type: ${kind}; tool: ${tool}; creativity level: ${level}. The user wants (may be Arabic): ${request || '(infer the best result for this image and tool)'}. Write the best prompt.`
    : action === 'refine' ? `Task type: ${kind}; tool: ${tool}; creativity level: ${level}. Improve this user prompt keeping the intent exactly, in English, adding missing essentials and constraints and removing contradictions: ${prompt}`
    : `Describe the attached image as a reusable ${kind} generation prompt reproducing its style, materials, lighting, mood and camera (no brand names).`;
  const img = image ? await fitImage(image, 1024) : null;
  const k = keys(); const parse = (txt) => { const s = String(txt || ''); const a = s.indexOf('{'), b = s.lastIndexOf('}'); try { return JSON.parse(s.slice(a, b + 1)); } catch { return { prompt: s.trim(), notes_ar: [] }; } };
  try {
    if (k.google) {
      const parts = [{ text: SYS + '\n\n' + ask }]; if (img) { const x = await splitData(img); parts.unshift({ inline_data: { mime_type: x.mime, data: x.data } }); }
      const model = CONFIG.vizStudio?.textModel?.google || 'gemini-2.5-flash';
      const r = await net(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, { method: 'POST', headers: { 'content-type': 'application/json', 'x-goog-api-key': k.google }, body: JSON.stringify({ contents: [{ role: 'user', parts }], generationConfig: { responseMimeType: 'application/json', temperature: 0.4 } }) });
      if (r.ok) { const d = await r.json(); return parse(d.candidates?.[0]?.content?.parts?.map(p => p.text || '').join('')); }
    }
    if (k.openrouter || k.openai) {
      const or = !!k.openrouter, content = [{ type: 'text', text: ask }]; if (img) content.unshift({ type: 'image_url', image_url: { url: await blobToDataUrl(img) } });
      const model = or ? (CONFIG.vizStudio?.textModel?.openrouter || 'google/gemini-2.5-flash') : (CONFIG.vizStudio?.textModel?.openai || 'gpt-4.1-mini');
      const r = await net(or ? 'https://openrouter.ai/api/v1/chat/completions' : 'https://api.openai.com/v1/chat/completions', { method: 'POST', headers: { authorization: 'Bearer ' + (or ? k.openrouter : k.openai), 'content-type': 'application/json' }, body: JSON.stringify({ model, messages: [{ role: 'system', content: SYS }, { role: 'user', content }], temperature: 0.4 }) });
      if (r.ok) { const d = await r.json(); return parse(d.choices?.[0]?.message?.content); }
    }
  } catch { }
  const body = { action, kind, tool, level, request, prompt, token: licenseToken() };
  if (img) body.image = await splitData(img);
  const r = await fetch('/api/vzprompt', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  const d = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(d.error || 'تعذّر كتابة البرومبت الآن.');
  return d;
}

/* ---------------- تسجيل الدخول بحساب OpenRouter (OAuth PKCE) ---------------- */
const b64url = (buf) => btoa(String.fromCharCode(...new Uint8Array(buf))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
export async function openRouterLogin() {
  const verifier = b64url(crypto.getRandomValues(new Uint8Array(32)));
  const challenge = b64url(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(verifier)));
  const site = (window.itqDesktop ? (await window.itqDesktop.info()).site : location.origin).replace(/\/+$/, '');
  const url = `https://openrouter.ai/auth?callback_url=${encodeURIComponent(site + '/openrouter-callback.html')}&code_challenge=${challenge}&code_challenge_method=S256`;
  const w = window.open(url, 'itq-openrouter', 'width=520,height=720');
  if (!w) throw new Error('اسمح بالنوافذ المنبثقة ثم حاول مجددًا.');
  const code = await new Promise((res, rej) => {
    const t = setInterval(() => { if (w.closed) { clearInterval(t); window.removeEventListener('message', on); try { const c = localStorage.getItem('itq-or-code'); localStorage.removeItem('itq-or-code'); c ? res(c) : rej(new Error('أُغلقت نافذة تسجيل الدخول.')); } catch { rej(new Error('أُغلقت نافذة تسجيل الدخول.')); } } }, 600);
    const on = (e) => { if (e.data?.itqOpenRouterCode) { clearInterval(t); window.removeEventListener('message', on); try { w.close(); } catch { } res(e.data.itqOpenRouterCode); } };
    window.addEventListener('message', on);
  });
  const r = await fetch('https://openrouter.ai/api/v1/auth/keys', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ code, code_verifier: verifier, code_challenge_method: 'S256' }) }).catch(() => null)
    || await fetch('/api/aiproxy?u=' + encodeURIComponent('https://openrouter.ai/api/v1/auth/keys'), { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ code, code_verifier: verifier, code_challenge_method: 'S256' }) });
  const d = await r.json().catch(() => ({}));
  if (!d.key) throw new Error('تعذّر إتمام تسجيل الدخول: ' + (d.error?.message || ''));
  setKey('openrouter', d.key);
  return true;
}
export async function testKey(p) {
  const k = keys()[p]; if (!k) return false;
  const tries = {
    google: () => net('https://generativelanguage.googleapis.com/v1beta/models?pageSize=1', { headers: { 'x-goog-api-key': k } }),
    openrouter: () => net('https://openrouter.ai/api/v1/key', { headers: { authorization: 'Bearer ' + k } }),
    openai: () => net('https://api.openai.com/v1/models', { headers: { authorization: 'Bearer ' + k } }),
    meshy: () => net('https://api.meshy.ai/openapi/v1/balance', { headers: { authorization: 'Bearer ' + k } }),
    pollinations: () => net('https://gen.pollinations.ai/account/balance', { headers: { authorization: 'Bearer ' + k } }),
    cloudflare: () => { const { acc, tok } = cfCred(); return net(`https://api.cloudflare.com/client/v4/accounts/${encodeURIComponent(acc)}/ai/models/search?per_page=1`, { headers: { authorization: 'Bearer ' + tok } }); },
    fal: () => net('https://queue.fal.run/fal-ai/nano-banana/requests/00000000-0000-0000-0000-000000000000/status', { headers: { authorization: 'Key ' + k } }),
  };
  try { const r = await tries[p](); return p === 'fal' ? r.status !== 401 && r.status !== 403 : r.ok; } catch { return false; }
}
