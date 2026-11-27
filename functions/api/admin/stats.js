import { json, err, requireAdmin } from '../../_lib/core.js';
import { ensureSchema, dayOf } from '../../_lib/stats.js';

export async function onRequestGet({ request, env }) {
  if (!await requireAdmin(request, env)) return err('غير مصرح.', 401);
  const db = env.ITQAN_DB;
  if (!db) return json({ enabled: false });
  await ensureSchema(db);
  const days = Math.max(1, Math.min(365, Number(new URL(request.url).searchParams.get('days')) || 30));
  const today = dayOf(), from = dayOf(Date.now() - (days - 1) * 864e5), d7 = dayOf(Date.now() - 6 * 864e5), d30 = dayOf(Date.now() - 29 * 864e5);
  const q = (sql, ...a) => db.prepare(sql).bind(...a).all().then(r => r.results || []);
  const sums = (since) => q("SELECT kind, SUM(n) AS n FROM st_daily WHERE day >= ?1 AND kind IN ('pv','uv','use') GROUP BY kind", since);
  const top = (kind) => q('SELECT k, SUM(n) AS n FROM st_daily WHERE kind = ?1 AND day >= ?2 GROUP BY k ORDER BY n DESC LIMIT 20', kind, from);
  const [series, tT, t7, t30, tAll, tools, pages, countries, devices, refs] = await Promise.all([
    q("SELECT day, kind, SUM(n) AS n FROM st_daily WHERE day >= ?1 AND kind IN ('pv','uv','use') GROUP BY day, kind", from),
    sums(today), sums(d7), sums(d30), sums('0000'),
    q("SELECT kind, k, SUM(n) AS n FROM st_daily WHERE day >= ?1 AND kind IN ('open','use','tu') GROUP BY kind, k", from),
    top('pv'), top('country'), top('dev'), top('ref'),
  ]);
  const obj = (rows) => Object.fromEntries(rows.map(r => [r.kind, r.n]));
  const byDay = {}; for (const r of series) (byDay[r.day] ||= { day: r.day, pv: 0, uv: 0, use: 0 })[r.kind] = r.n;
  const list = []; for (let i = days - 1; i >= 0; i--) { const d = dayOf(Date.now() - i * 864e5); list.push(byDay[d] || { day: d, pv: 0, uv: 0, use: 0 }); }
  const tm = {}; for (const r of tools) (tm[r.k] ||= { id: r.k, open: 0, use: 0, users: 0 })[r.kind === 'tu' ? 'users' : r.kind] = r.n;
  return json({ enabled: true, days, series: list, totals: { today: obj(tT), d7: obj(t7), d30: obj(t30), all: obj(tAll) }, tools: Object.values(tm), pages, countries, devices, refs });
}
