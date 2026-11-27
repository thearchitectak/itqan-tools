import { json, err, clientIp } from '../_lib/core.js';
import { normCode, getCode, putCode, codeState, STATE_MSG, issueToken } from '../_lib/license.js';
import { verifyTokenSig } from '../_lib/core.js';

// تفعيل كود اشتراك على جهاز، أو تجديد رمز جهاز مفعّل.
// body: { action: 'activate', code, device } | { action: 'refresh', token, device }
export async function onRequestPost({ request, env }) {
  if (!env.ITQAN_KV) return err('خدمة الاشتراكات غير مهيأة على الخادم.', 503);
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const device = String(b?.device || '').slice(0, 64);
  if (!/^[\w-]{8,64}$/.test(device)) return err('معرّف الجهاز غير صالح.');

  let code;
  if (b.action === 'refresh') {
    // يُقبل الرمز المنتهي للتجديد ما دام توقيعه صحيحًا، ثم يُتحقق من الكود نفسه في KV
    const p = await verifyTokenSig(env, b.token);
    code = p?.typ === 'lic' && p.d === device ? p.c : null;
    if (!code) return json({ error: 'انتهت جلسة الاشتراك. أدخل الكود مرة أخرى.', revoked: true }, 401);
  } else {
    // حماية بسيطة من تخمين الأكواد: 10 محاولات خاطئة كل ساعة لكل عنوان
    const ip = clientIp(request), fk = 'licfail:' + ip, fails = Number(await env.ITQAN_KV.get(fk)) || 0;
    if (fails >= 10) return err('محاولات كثيرة غير صحيحة. حاول مجددًا بعد ساعة.', 429);
    code = normCode(b.code);
    const rec0 = code ? await getCode(env, code) : null;
    if (!rec0) { await env.ITQAN_KV.put(fk, String(fails + 1), { expirationTtl: 3600 }); return json({ error: STATE_MSG.missing }, 404); }
  }

  const rec = await getCode(env, code), st = codeState(rec);
  if (st !== 'active') return json({ error: STATE_MSG[st], revoked: true }, st === 'missing' ? 404 : 403);

  // ربط الأجهزة
  const devs = Array.isArray(rec.devices) ? rec.devices : (rec.devices = []);
  const now = new Date().toISOString();
  let d = devs.find(x => x.id === device), changed = false;
  if (!d) {
    const max = Number(rec.maxDevices) || 0;
    if (max > 0 && devs.length >= max) return json({ error: `هذا الكود مفعّل على الحد الأقصى من الأجهزة (${max}). تواصل معنا لإضافة جهاز جديد.`, revoked: b.action === 'refresh' }, 403);
    d = { id: device, first: now, last: now, ua: (request.headers.get('user-agent') || '').slice(0, 120) }; devs.push(d); changed = true;
  } else if (Date.now() - Date.parse(d.last || 0) > 6 * 3600e3) { d.last = now; changed = true; }
  if (!rec.firstUse) { rec.firstUse = now; changed = true; }
  if (changed) { rec.lastUse = now; await putCode(env, rec); }
  return json(await issueToken(env, rec, device));
}

