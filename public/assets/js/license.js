// اشتراك المستخدم في الأدوات المدفوعة: يُحفظ الرمز الموقّع على الجهاز، ويُجدَّد تلقائيًا من الخادم.
const KEY = 'itq-license', DEV = 'itq-device';

export function deviceId() {
  try {
    let d = localStorage.getItem(DEV);
    if (!d) { d = 'd-' + crypto.randomUUID().replace(/-/g, ''); localStorage.setItem(DEV, d); }
    return d;
  } catch { return 'd-' + Math.random().toString(36).slice(2, 14) + Date.now().toString(36); }
}
export function getLicense() { try { return JSON.parse(localStorage.getItem(KEY) || 'null'); } catch { return null; } }
function save(l) { try { if (l) localStorage.setItem(KEY, JSON.stringify(l)); else localStorage.removeItem(KEY); } catch { } }
export const clearLicense = () => save(null);

// هل الأداة مفتوحة لهذا الجهاز؟ (التحقق النهائي للأدوات العاملة على الخادم يتم هناك)
export function hasTool(id) {
  const l = getLicense(); if (!l?.token) return false;
  if (l.expires && Date.parse(l.expires) < Date.now()) return false;
  return (l.tools || []).includes('*') || (l.tools || []).includes(id);
}

async function call(body) {
  const r = await fetch('/api/license', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ ...body, device: deviceId() }) });
  const d = await r.json().catch(() => ({}));
  if (!r.ok) { const e = new Error(d.error || 'تعذّر الاتصال بالخادم.'); e.revoked = !!d.revoked; throw e; }
  return d;
}
export async function activate(code) {
  const d = await call({ action: 'activate', code });
  const l = { ...d, checked: Date.now() }; save(l); return l;
}
// تجديد الرمز (عند فتح الموقع، مرة كل 12 ساعة على الأكثر)
export async function refresh(force) {
  const l = getLicense(); if (!l?.token) return null;
  if (!force && Date.now() - (l.checked || 0) < 12 * 3600e3 && Date.now() < (l.tokenExp || 0)) return l;
  try { const d = await call({ action: 'refresh', token: l.token }); const n = { ...l, ...d, checked: Date.now() }; save(n); return n; }
  catch (e) { if (e.revoked) save(null); return e.revoked ? null : l; }
}
export const licenseToken = () => getLicense()?.token || '';
