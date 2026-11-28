import { json, err, requireAdmin } from '../../_lib/core.js';
import { LIC_PREFIX, newCode, normCode, getCode, putCode, codeState } from '../../_lib/license.js';

// إدارة أكواد الاشتراك (للمالك فقط)
const clean = (b, rec = {}) => {
  const tools = Array.isArray(b.tools) ? [...new Set(b.tools.map(String).filter(t => /^[\w*-]{1,40}$/.test(t)))] : rec.tools || [];
  let expires = rec.expires ?? null;
  if (b.expires !== undefined) expires = b.expires ? new Date(b.expires).toISOString() : null;
  if (Number(b.days) > 0) expires = new Date(Date.now() + Number(b.days) * 864e5).toISOString();
  return {
    ...rec,
    name: String(b.name ?? rec.name ?? '').slice(0, 80),
    phone: String(b.phone ?? rec.phone ?? '').slice(0, 30),
    note: String(b.note ?? rec.note ?? '').slice(0, 300),
    tools, expires,
    maxDevices: Math.max(0, Math.min(50, Number(b.maxDevices ?? rec.maxDevices ?? 1) || 0)),
    dailyLimit: Math.max(0, Math.min(10000, Number(b.dailyLimit ?? rec.dailyLimit ?? 0) || 0)), // 0 = الحد الافتراضي من الإعدادات
    pluginDaily: Math.max(0, Math.min(10000, Number(b.pluginDaily ?? rec.pluginDaily ?? 0) || 0)), // حد مصنع البلجنز اليومي (0 = الافتراضي)
    freeShare: Math.max(0, Math.min(100, Number(b.freeShare ?? rec.freeShare ?? 0) || 0)), // نسبة ثابتة من رصيد النماذج المجانية (0 = تقسيم متساوٍ تلقائي)
  };
};

export async function onRequestGet({ request, env }) {
  if (!await requireAdmin(request, env)) return err('غير مصرح.', 401);
  if (!env.ITQAN_KV) return json({ codes: [] });
  const out = []; let cursor;
  do {
    const r = await env.ITQAN_KV.list({ prefix: LIC_PREFIX, cursor, limit: 1000 });
    const recs = await Promise.all(r.keys.map(k => env.ITQAN_KV.get(k.name, 'json')));
    for (const rec of recs) if (rec) out.push({ ...rec, state: codeState(rec) });
    cursor = r.list_complete ? null : r.cursor;
  } while (cursor);
  out.sort((a, b) => (b.created || '').localeCompare(a.created || ''));
  return json({ codes: out });
}

export async function onRequestPost({ request, env }) {
  if (!await requireAdmin(request, env)) return err('غير مصرح.', 401);
  if (!env.ITQAN_KV) return err('اربط مخزن ITQAN_KV أولًا.', 503);
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const rec = clean(b);
  if (!rec.tools.length) return err('اختر أداة واحدة على الأقل لهذا الكود.');
  let code; for (let i = 0; i < 5; i++) { code = newCode(); if (!await getCode(env, code)) break; }
  Object.assign(rec, { code, created: new Date().toISOString(), active: true, devices: [] });
  await putCode(env, rec);
  return json({ code: { ...rec, state: codeState(rec) } });
}

// تعديل كود: الحقول، أو إجراء: suspend | activate | resetDevices | removeDevice | extend
export async function onRequestPut({ request, env }) {
  if (!await requireAdmin(request, env)) return err('غير مصرح.', 401);
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const code = normCode(b.code), rec = await getCode(env, code);
  if (!rec) return err('الكود غير موجود.', 404);
  let out = rec;
  switch (b.action) {
    case 'suspend': rec.active = false; break;
    case 'activate': rec.active = true; break;
    case 'resetDevices': rec.devices = []; break;
    case 'removeDevice': rec.devices = (rec.devices || []).filter(d => d.id !== b.device); break;
    case 'extend': {
      const base = rec.expires && Date.parse(rec.expires) > Date.now() ? Date.parse(rec.expires) : Date.now();
      rec.expires = Number(b.days) > 0 ? new Date(base + Number(b.days) * 864e5).toISOString() : null; break;
    }
    default: out = clean(b, rec); if (!out.tools.length) return err('اختر أداة واحدة على الأقل لهذا الكود.');
  }
  out.updated = new Date().toISOString();
  await putCode(env, out);
  return json({ code: { ...out, state: codeState(out) } });
}

export async function onRequestDelete({ request, env }) {
  if (!await requireAdmin(request, env)) return err('غير مصرح.', 401);
  const code = normCode(new URL(request.url).searchParams.get('code'));
  if (!code) return err('الكود غير صالح.');
  await env.ITQAN_KV.delete(LIC_PREFIX + code);
  try { await env.ITQAN_KV.delete('vzf:codes'); } catch { }
  return json({ ok: true });
}
