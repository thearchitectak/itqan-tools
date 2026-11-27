// إحصائيات مجهولة الهوية في قاعدة D1 (الربط باسم ITQAN_DB).
// لا تُحفظ عناوين IP ولا ملفات تعريف ارتباط: الزائر رمز مُجزّأ (hash) يتغير يوميًا، فلا يمكن تتبعه عبر الأيام.
let ready = false;
export async function ensureSchema(db) {
  if (ready) return;
  await db.batch([
    db.prepare('CREATE TABLE IF NOT EXISTS st_daily (day TEXT NOT NULL, kind TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (day, kind, k))'),
    db.prepare('CREATE TABLE IF NOT EXISTS st_visitor (day TEXT NOT NULL, h TEXT NOT NULL, PRIMARY KEY (day, h))'),
    db.prepare('CREATE TABLE IF NOT EXISTS st_tooluser (day TEXT NOT NULL, tool TEXT NOT NULL, h TEXT NOT NULL, PRIMARY KEY (day, tool, h))'),
  ]);
  ready = true;
}
// اليوم بتوقيت السعودية (UTC+3، دون توقيت صيفي)
export const dayOf = (t = Date.now()) => new Date(t + 3 * 3600e3).toISOString().slice(0, 10);
export const inc = (db, day, kind, k) => db.prepare('INSERT INTO st_daily (day, kind, k, n) VALUES (?1, ?2, ?3, 1) ON CONFLICT (day, kind, k) DO UPDATE SET n = n + 1').bind(day, kind, String(k).slice(0, 80));
export async function visitorHash(env, day, ip, ua) {
  const d = new TextEncoder().encode(`${env.SESSION_SECRET || env.ADMIN_PASSWORD || 'itq'}|${day}|${ip}|${ua}`);
  return [...new Uint8Array(await crypto.subtle.digest('SHA-256', d))].slice(0, 8).map(b => b.toString(16).padStart(2, '0')).join('');
}
export const BOT = /bot|crawl|spider|slurp|facebookexternalhit|preview|headless|lighthouse|pingdom|monitor|curl|wget|python|axios|node-fetch|go-http/i;
export function deviceOf(ua) { return /ipad|tablet/i.test(ua) ? 'tablet' : /mobi|android|iphone/i.test(ua) ? 'mobile' : 'desktop'; }
