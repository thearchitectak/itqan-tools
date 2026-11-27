import { clientIp, requireAdmin } from '../_lib/core.js';
import { ensureSchema, dayOf, inc, visitorHash, BOT, deviceOf } from '../_lib/stats.js';

// تسجيل حدث مجهول: { e: 'view', p: 'home' | 'tool:omr' | 'page:about', r?: 'google.com' } أو { e: 'use', t: 'omr' }
const ok = () => new Response(null, { status: 204 });
const safe = (s, n = 60) => String(s || '').toLowerCase().replace(/[^\w:.\-]/g, '').slice(0, n);

export async function onRequestPost({ request, env, waitUntil }) {
  const db = env.ITQAN_DB; if (!db) return ok();
  const ua = request.headers.get('user-agent') || '';
  if (!ua || BOT.test(ua)) return ok();
  if (await requireAdmin(request, env)) return ok(); // زيارات المالك لا تُحسب
  let b; try { b = JSON.parse(await request.text()); } catch { return ok(); }
  const work = (async () => {
    await ensureSchema(db);
    const day = dayOf(), h = await visitorHash(env, day, clientIp(request), ua);
    if (b.e === 'view') {
      const p = safe(b.p) || 'home';
      const r = await db.prepare('INSERT OR IGNORE INTO st_visitor (day, h) VALUES (?1, ?2)').bind(day, h).run();
      const st = [inc(db, day, 'pv', p)];
      if (p.startsWith('tool:')) st.push(inc(db, day, 'open', p.slice(5)));
      if (r.meta?.changes) st.push(inc(db, day, 'uv', 'all'), inc(db, day, 'country', request.cf?.country || 'XX'), inc(db, day, 'dev', deviceOf(ua)), inc(db, day, 'ref', safe(b.r, 50) || 'direct'));
      await db.batch(st);
    } else if (b.e === 'use') {
      const t = safe(b.t, 40); if (!t) return;
      const r = await db.prepare('INSERT OR IGNORE INTO st_tooluser (day, tool, h) VALUES (?1, ?2, ?3)').bind(day, t, h).run();
      const st = [inc(db, day, 'use', t)]; if (r.meta?.changes) st.push(inc(db, day, 'tu', t));
      await db.batch(st);
    }
    // تنظيف دوري لرموز الزوار القديمة (الأعداد اليومية تبقى)
    if (Math.random() < 0.005) { const old = dayOf(Date.now() - 120 * 864e5); await db.batch([db.prepare('DELETE FROM st_visitor WHERE day < ?1').bind(old), db.prepare('DELETE FROM st_tooluser WHERE day < ?1').bind(old)]); }
  })().catch(() => { });
  if (waitUntil) waitUntil(work); else await work;
  return ok();
}
