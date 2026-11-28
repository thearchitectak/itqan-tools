import { json, err, clientIp, requireAdmin } from '../_lib/core.js';
import { dayOf } from '../_lib/stats.js';

// مكتبة البرومبتات المشتركة في Viz: كل برومبت جديد ينجح عند المستخدمين يُضاف تلقائيًا، ويُدمج المكرر،
// ويُرتَّب بعدد مرات النجاح. يظهر للجميع بعد نجاحه مرتين أو اعتماده من لوحة التحكم.
const KINDS = new Set(['image', 'video', '3d', 'v2v']);
const LEVELS = new Set(['conservative', 'balanced', 'creative']);
const MAX = 600;
const norm = (s) => String(s || '').toLowerCase().replace(/[^\p{L}\p{N}]+/gu, ' ').trim();
const words = (s) => new Set(norm(s).split(' ').filter(w => w.length > 2));
function similar(a, b) { const A = words(a), B = words(b); if (!A.size || !B.size) return 0; let i = 0; for (const w of A) if (B.has(w)) i++; return i / (A.size + B.size - i); }
async function hash(s) { const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(norm(s))); return [...new Uint8Array(d)].slice(0, 8).map(x => x.toString(16).padStart(2, '0')).join(''); }
const keyOf = (kind, tool) => `vzlib:${kind}:${String(tool || 'general').replace(/[^a-z0-9-]/gi, '').slice(0, 40) || 'general'}`;
async function load(env, k) { try { return (await env.ITQAN_KV.get(k, 'json')) || []; } catch { return []; } }

export async function onRequestGet({ request, env }) {
  if (!env.ITQAN_KV) return json({ items: [] });
  const u = new URL(request.url), kind = KINDS.has(u.searchParams.get('kind')) ? u.searchParams.get('kind') : 'image';
  const tool = u.searchParams.get('tool') || 'general', admin = u.searchParams.get('admin') === '1';
  if (admin && !(await requireAdmin(request, env))) return err('غير مصرح.', 401);
  const list = await load(env, keyOf(kind, tool));
  const items = (admin ? list : list.filter(x => x.a || x.ok >= 2)).sort((a, b) => (b.ok - a.ok) || (b.n - a.n)).slice(0, 300);
  return json({ items }, 200, { 'cache-control': admin ? 'no-store' : 'public, max-age=120' });
}

export async function onRequestPost({ request, env }) {
  if (!env.ITQAN_KV) return json({ ok: true });
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const kind = KINDS.has(b?.kind) ? b.kind : 'image', k = keyOf(kind, b?.tool);
  if (b?.action === 'approve' || b?.action === 'delete') {
    if (!(await requireAdmin(request, env))) return err('غير مصرح.', 401);
    let list = await load(env, k);
    list = b.action === 'delete' ? list.filter(x => x.id !== b.id) : list.map(x => x.id === b.id ? { ...x, a: true } : x);
    await env.ITQAN_KV.put(k, JSON.stringify(list)); return json({ ok: true });
  }
  // حد بسيط لكل زائر يوميًا
  const rk = `vzl:${dayOf()}:${clientIp(request)}`, used = Number(await env.ITQAN_KV.get(rk)) || 0;
  if (used > 200) return json({ ok: false });
  await env.ITQAN_KV.put(rk, String(used + 1), { expirationTtl: 90000 });
  let list = await load(env, k);
  if (b?.action === 'used') {
    const it = list.find(x => x.id === String(b.id || '')); if (!it) return json({ ok: false });
    it.n = (it.n || 0) + 1; if (b.ok) it.ok = (it.ok || 0) + 1;
    await env.ITQAN_KV.put(k, JSON.stringify(list)); return json({ ok: true });
  }
  if (b?.action !== 'add') return err('طلب غير معروف.');
  const p = String(b.prompt || '').trim().slice(0, 4000);
  if (p.length < 25) return json({ ok: false, reason: 'short' });
  const id = await hash(p);
  let it = list.find(x => x.id === id) || list.find(x => similar(x.p, p) > 0.85);
  if (it) { it.n = (it.n || 0) + 1; if (b.ok) it.ok = (it.ok || 0) + 1; }
  else {
    it = { id, p, t: String(b.title || '').slice(0, 80), lvl: LEVELS.has(b.level) ? b.level : 'balanced', n: 1, ok: b.ok ? 1 : 0, a: false, d: Date.now() };
    list.push(it);
    if (list.length > MAX) list = list.sort((x, y) => (y.ok - x.ok) || (y.d - x.d)).slice(0, MAX);
  }
  await env.ITQAN_KV.put(k, JSON.stringify(list));
  return json({ ok: true, id: it.id, known: it.n > 1 });
}
