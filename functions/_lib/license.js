// نظام أكواد الاشتراك في الأدوات المدفوعة.
// الأكواد محفوظة في KV بالمفتاح lic:<CODE>. عند التفعيل يُصدر الخادم رمزًا موقّعًا قصير الصلاحية،
// ويُجدَّد تلقائيًا ما دام الكود صالحًا، فإيقاف الكود من لوحة التحكم يسري خلال يوم على الأكثر.
import { signToken, verifyToken } from './core.js';

export const LIC_PREFIX = 'lic:';
const ALPHA = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; // دون الأحرف الملتبسة (O و0 و I و1 و L)
export const TOKEN_DAYS = 3;

export function newCode() {
  const b = crypto.getRandomValues(new Uint8Array(12));
  const s = [...b].map(x => ALPHA[x % ALPHA.length]).join('');
  return `ITQ-${s.slice(0, 4)}-${s.slice(4, 8)}-${s.slice(8, 12)}`;
}
export const normCode = (c) => {
  const s = String(c || '').toUpperCase().replace(/[^A-Z0-9]/g, '');
  const body = s.startsWith('ITQ') ? s.slice(3) : s;
  return body.length === 12 ? `ITQ-${body.slice(0, 4)}-${body.slice(4, 8)}-${body.slice(8, 12)}` : '';
};
export async function getCode(env, code) {
  if (!env.ITQAN_KV || !code) return null;
  try { return await env.ITQAN_KV.get(LIC_PREFIX + code, 'json'); } catch { return null; }
}
export async function putCode(env, rec) {
  await env.ITQAN_KV.put(LIC_PREFIX + rec.code, JSON.stringify(rec));
  try { await env.ITQAN_KV.delete('vzf:codes'); } catch { } // يُعاد حساب توزيع رصيد النماذج المجانية
}

// حالة الكود: active | expired | suspended
export function codeState(rec, now = Date.now()) {
  if (!rec) return 'missing';
  if (rec.active === false) return 'suspended';
  if (rec.expires && Date.parse(rec.expires) < now) return 'expired';
  return 'active';
}
export const STATE_MSG = {
  missing: 'الكود غير صحيح. تأكد من كتابته كما وصلك.',
  suspended: 'هذا الكود موقوف. تواصل معنا لمعرفة السبب.',
  expired: 'انتهت صلاحية هذا الكود. تواصل معنا لتجديد الاشتراك.',
};

export async function issueToken(env, rec, device) {
  const exp = Math.min(Date.now() + TOKEN_DAYS * 864e5, rec.expires ? Date.parse(rec.expires) : Infinity);
  const token = await signToken(env, { typ: 'lic', c: rec.code, t: rec.tools, d: device, exp });
  return { token, code: rec.code, tools: rec.tools, expires: rec.expires || null, name: rec.name || '', tokenExp: exp };
}

// للخدمات على الخادم (مثل أداة Viz): يتحقق من الرمز ومن أن الكود ما زال صالحًا ويشمل الأداة
export async function checkLicense(env, token, toolId) {
  const p = await verifyToken(env, token);
  if (!p || p.typ !== 'lic') return { ok: false, error: 'يلزم كود اشتراك صالح لاستخدام هذه الأداة.' };
  const rec = await getCode(env, p.c), st = codeState(rec);
  if (st !== 'active') return { ok: false, error: STATE_MSG[st] };
  if (toolId && !(rec.tools || []).includes('*') && !(rec.tools || []).includes(toolId)) return { ok: false, error: 'اشتراكك لا يشمل هذه الأداة.' };
  return { ok: true, rec, payload: p };
}
