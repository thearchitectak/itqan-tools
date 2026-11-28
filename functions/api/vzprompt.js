import { json, err, getConfig, clientIp } from '../_lib/core.js';
import { callAI, extractJson } from '../_lib/ai.js';
import { checkLicense } from '../_lib/license.js';
import { dayOf } from '../_lib/stats.js';

// كاتب البرومبتات في استوديو Viz (يُستخدم عندما لا يربط المستخدم حسابًا خاصًا به لنموذج نصي):
// write: يكتب برومبتًا من طلب المستخدم وصورته — refine: يحسّن برومبت المستخدم ويقترح شروطًا — describe: يستخرج برومبت صورة.
const SYSTEM = `You are a senior architectural visualization art director and prompt engineer for image, video and 3D generation models.
You write precise English prompts that models follow reliably. Always respect the requested creativity level:
- "conservative": preserve the source exactly (camera, perspective, framing, geometry, layout, every object, materials) and change only what is asked.
- "balanced": keep the design, layout, camera and main elements; refine and add tasteful realistic details where natural.
- "creative": reimagine freely on the same concept, massing and main lines; new materials, styling and details are welcome.
Include the essentials for the task (lighting, materials, camera/lens, realism cues, what must not change). No text, logos or watermarks in outputs.
Reply ONLY with JSON: {"prompt":"<English prompt>","title_ar":"<short Arabic title>","summary_ar":"<one Arabic sentence>","notes_ar":["<Arabic note on what you added or fixed>", "..."]}`;

const TASKS = new Set(['image', 'video', '3d', 'v2v']);
export async function onRequestPost({ request, env }) {
  const cfg = await getConfig(env);
  if (cfg.aiTools?.enabled === false) return err('الذكاء الاصطناعي في الأدوات متوقف حاليًا.', 403);
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const action = ['write', 'refine', 'describe'].includes(b?.action) ? b.action : '';
  if (!action) return err('طلب غير معروف.');
  const kind = TASKS.has(b.kind) ? b.kind : 'image', level = ['conservative', 'balanced', 'creative'].includes(b.level) ? b.level : 'balanced';
  const tool = String(b.tool || '').slice(0, 80), req = String(b.request || '').slice(0, 2000), prompt = String(b.prompt || '').slice(0, 4000);
  const img = b.image && ['image/jpeg', 'image/png', 'image/webp'].includes(b.image.mime) && typeof b.image.data === 'string' && b.image.data.length < 3_000_000 ? b.image : null;
  if (action === 'refine' && !prompt) return err('اكتب البرومبت أولًا.');
  if (action === 'write' && !req && !img) return err('اكتب ما تريده أولًا.');
  if (action === 'describe' && !img) return err('أضف صورة أولًا.');

  // حد يومي: لكل كود اشتراك، أو لكل زائر
  let key, limit;
  const lic = b.token ? await checkLicense(env, b.token, 'viz') : { ok: false };
  if (lic.ok) { key = `vzp:${dayOf()}:${lic.rec.code}`; limit = 120; } else { key = `vzpi:${dayOf()}:${clientIp(request)}`; limit = 15; }
  let used = 0;
  if (env.ITQAN_KV) { used = Number(await env.ITQAN_KV.get(key)) || 0; if (used >= limit) return err(`وصلت إلى الحد اليومي لكتابة البرومبتات بالذكاء الاصطناعي (${limit}). اربط حسابك الخاص بنموذج نصي في «الحسابات» لاستخدام بلا حدود من موقعنا.`, 429); }

  const task = action === 'write' ? `Task type: ${kind} — tool: ${tool}. Creativity level: ${level}.\nThe user wants (may be Arabic): ${req || '(nothing written: infer the best result for this image and tool)'}\n${img ? 'The attached image is the source.' : ''}\nWrite the best prompt for this.`
    : action === 'refine' ? `Task type: ${kind} — tool: ${tool}. Creativity level: ${level}.\nImprove this user prompt: keep the user's intent exactly, translate to English if needed, add the missing essentials and constraints for this task and level, remove contradictions.\nUser prompt: ${prompt}\n${img ? 'The attached image is the source.' : ''}`
    : `Describe the attached image as a reusable ${kind} generation prompt that reproduces its style, materials, lighting, mood and camera, without naming any brand. Creativity level of the target: ${level}.`;
  const providers = ['anthropic', 'gemini'];
  let res = null, last = null;
  for (const p of providers) {
    try { res = await callAI(env, { provider: p, system: SYSTEM, prompt: task, maxTokens: 1500, images: img ? [img] : null, temperature: 0.4 }); break; } catch (e) { last = e; }
  }
  if (!res) return err('تعذّر الاتصال بنموذج الكتابة الآن: ' + (last?.message || ''), 502);
  let out = null; try { out = extractJson(res.text); } catch { }
  if (!out?.prompt) out = { prompt: String(res.text || '').trim().slice(0, 4000), title_ar: '', summary_ar: '', notes_ar: [] };
  if (env.ITQAN_KV) { try { await env.ITQAN_KV.put(key, String(used + 1), { expirationTtl: 90000 }); } catch { } }
  return json({ ...out, used: used + 1, limit });
}
