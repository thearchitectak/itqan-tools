import { json, err, getConfig } from '../_lib/core.js';
import { callAI, extractJson } from '../_lib/ai.js';
import { toolsAiStatus, markDown } from '../_lib/status.js';
import { checkLicense } from '../_lib/license.js';
import { dayOf } from '../_lib/stats.js';
import { lintMaxScript } from '../../public/assets/js/render/mslint.js';

// مصنع بلجنز 3ds Max: وصف → مواصفات معاملات قابلة للتعديل → بلجن MAXScript كامل بلوحة إعدادات → إصلاح بالخطأ.
// التعليمات ثابتة على الخادم، والأداة مدفوعة (تتطلب كود اشتراك يشمل plugin-maker).
const TYPES = {
  modifier: 'a scripted MODIFIER that changes topology: "plugin simpleMeshMod" with "on modifyMesh do" (read and rebuild the internal "mesh" value; use setMesh mesh vertices:… faces:… materialIDs:…, meshop.setMapSupport / setMapVert / setMapFace for UVs). It appears in the Modifier List and all its parameters are editable in the Modify panel at any time.',
  deform: 'a scripted DEFORM modifier: "plugin simpleMod" with "on map i p do (… return the new point3 …)" (no topology change). It appears in the Modifier List with an animatable gizmo.',
  object: 'a scripted parametric OBJECT: "plugin simpleObject" with "on buildMesh do" (build the internal "mesh" with setMesh) and a "tool create" that lets the user draw it with the mouse (on mousePoint / on mouseMove with gridDist). It appears in Create panel > Geometry > the category, and all parameters stay editable in the Modify panel.',
  tool: 'a TOOL: a rollout dialog (createDialog) with all the controls, plus a macroScript (category "ITQAN Tools") that opens it. It works on the current selection with undo support.',
};
const SYSTEM = `You are a senior 3ds Max technical artist and an expert MAXScript developer who writes production-quality scripted plugins for 3ds Max 2020-2027 (Corona and V-Ray users).
Hard rules for every script you write:
- Pure MAXScript only (no Python, no .NET unless unavoidable). Must run with fileIn without any error.
- Inside scripted plugins never use a "for ... collect" expression (or a nested function) that reads a local declared inside a loop or block: 3ds Max throws "Bad free thunk local member index". Declare locals at the top of the function and build arrays with explicit loops and append.
- Never pass #style_minimizebox to createDialog: a minimized dialog reopens as an empty title bar. Never create scene nodes inside buildMesh / on create; create them from a button or UI event and link them with .parent.
- Ear-clipping polygons with a bridged hole repeat points: skip a point that coincides with a corner of the ear when testing it, or the triangulation falls back to wrong triangles.
- Never use "return" inside a try(...) block (MAXScript implements return with exceptions, so catch swallows it). Use a result variable.
- MAXScript is case-insensitive: a local variable must never have the same name as any function in the file, and never use built-in names as variables (e, pi, ok, mesh, length, distance, angle, random, seed, copy, delete, select, box, plane, point, line, text, name, material, pos, scale, transform, center, width, height, color, units, selection, objects, geometry, red, green, blue, white, black).
- Never use a MAXScript keyword or constant as a variable, function argument or loop counter: off, on, at, by, to, in, as, of, from, where, while, collect, about, set, tool, max, e, pi, ok (a local named "off" makes the whole file fail with "Syntax error: at off, expected name").
- No local, argument or loop counter may share a name with a plugin parameter, ignoring letter case (parameter bW and local bw clash). Prefix parameters (for example p or b) and give locals different words.
- Never write a case expression on one line with semicolons, like case x of (1: a; 2: b): write each case on its own line, or use if / else if.
- Pass negative numbers to functions in parentheses: foo a (-0.5), never foo a -0.5 (read as subtraction). Never put ";" right before else.
- Loop order is "for x in arr where cond while cond2 do", never while before where.
- Define every function before the first line that calls it (a later definition is undefined at load time).
- Every user setting is a parameter in a "parameters main rollout:params" block, bound to a control with ui:, with sensible defaults, ranges and type:#worldUnits for distances. Group controls with "group". English UI labels (short). Add a "Seed" spinner for anything random and call seed() with it so results are deterministic.
- Keep it fast and smooth in the viewport: for heavy geometry add an "Auto update" checkbox with an "Update now" button (reuse the last result while it is off), and build a lighter preview while a spinner is being dragged (spinner buttondown/buttonup events), the full result on release. Avoid per-vertex string ops, preallocate arrays where possible, guard against empty input and huge counts (cap with a sensible limit and show it in a label).
- Clean, commented code. A header comment with the plugin name, what it does, how to use it, and the line "-- Supported: 3ds Max 2020 - 2027".
- Output ONLY the complete script inside one \`\`\`maxscript code block. No explanation outside the block.`;

const SPEC_SCHEMA = `{
  "name": "Short English plugin name, e.g. ITQ Tile Generator",
  "className": "ITQ_TileGenerator (letters, digits, underscore; starts with ITQ_)",
  "type": "modifier | deform | object | tool",
  "summary_ar": "وصف قصير بالعربية الفصحى لما يفعله البلجن وطريقة استخدامه",
  "params": [
    { "id": "camelCaseId", "label": "Short English UI label", "label_ar": "اسم المعامل بالعربية", "kind": "float | integer | worldUnits | percent | angle | boolean | list | color", "default": 0, "min": 0, "max": 100, "items": ["only for list"], "group": "English group name" }
  ],
  "notes_ar": ["ملاحظات تنفيذ أو حدود مهمة بالعربية"]
}`;

const clip = (s, n) => String(s || '').slice(0, n);
const hex = () => '0x' + [...crypto.getRandomValues(new Uint8Array(4))].map(b => b.toString(16).padStart(2, '0')).join('');
function codeOf(text) {
  const m = String(text || '').match(/```(?:maxscript|ms)?\s*\n([\s\S]*?)```/i);
  return (m ? m[1] : String(text || '')).trim();
}
function cleanSpec(s) {
  const out = {
    name: clip(s?.name, 60) || 'ITQ Plugin',
    className: (String(s?.className || '').replace(/[^\w]/g, '') || 'ITQ_Plugin').slice(0, 40),
    type: TYPES[s?.type] ? s.type : 'modifier',
    summary_ar: clip(s?.summary_ar, 600),
    notes_ar: (Array.isArray(s?.notes_ar) ? s.notes_ar : []).slice(0, 8).map(x => clip(x, 300)),
    params: [],
  };
  if (!/^ITQ_/i.test(out.className)) out.className = 'ITQ_' + out.className;
  const KINDS = ['float', 'integer', 'worldUnits', 'percent', 'angle', 'boolean', 'list', 'color'];
  for (const p of (Array.isArray(s?.params) ? s.params : []).slice(0, 40)) {
    const id = String(p?.id || '').replace(/[^\w]/g, '').slice(0, 32);
    if (!id) continue;
    out.params.push({
      id, label: clip(p.label, 40) || id, label_ar: clip(p.label_ar, 60), kind: KINDS.includes(p.kind) ? p.kind : 'float',
      default: p.default ?? 0, min: Number.isFinite(+p.min) ? +p.min : undefined, max: Number.isFinite(+p.max) ? +p.max : undefined,
      items: Array.isArray(p.items) ? p.items.slice(0, 20).map(x => clip(x, 40)) : undefined, group: clip(p.group, 30) || 'Parameters',
    });
  }
  return out;
}

const MOCK_CODE = (spec, cid) => `-- ${spec.name} (mock)\nplugin simpleMeshMod ${spec.className}\n\tname:"${spec.name}"\n\tclassID:#(${cid[0]}, ${cid[1]})\n\tcategory:"ITQAN Tools"\n(\n\tparameters main rollout:params\n\t(\n\t\tamount type:#worldUnits ui:spAmount default:10.0\n\t)\n\trollout params "${spec.name}"\n\t(\n\t\tspinner spAmount "Amount:" type:#worldunits range:[0,1000,10]\n\t)\n\ton modifyMesh do\n\t(\n\t\tfor i = 1 to mesh.numverts do (local v = getVert mesh i; setVert mesh i (v + [0, 0, amount]))\n\t)\n)\n`;

async function ask(env, cfg, status, { system, prompt, maxTokens }) {
  const A = cfg.aiTools || {}, P = cfg.pluginMaker || {};
  const want = P.provider === 'gemini' ? 'gemini' : 'anthropic';
  const order = [want]; if (A.autoFallback !== false) order.push(want === 'anthropic' ? 'gemini' : 'anthropic');
  const cands = order.filter(p => status[p]?.available);
  if (!cands.length) { const e = new Error('الذكاء الاصطناعي غير متاح حاليًا.'); e.unavailable = true; throw e; }
  let lastErr = null;
  for (const p of cands) {
    try { const r = await callAI(env, { provider: p, model: P.models?.[p] || A.providers?.[p]?.model || '', system, prompt, maxTokens, temperature: 0.2 }); return { ...r, provider: p }; }
    catch (e) { lastErr = e; if (['credit', 'quota', 'auth', 'nokey'].includes(e.code)) { await markDown(env, p, e.code); continue; } if (e.code === 'busy') continue; break; }
  }
  throw lastErr || new Error('خطأ غير معروف');
}

export async function onRequestGet({ env }) {
  const cfg = await getConfig(env), P = cfg.pluginMaker || {};
  return json({ types: Object.keys(TYPES), dailyPerCode: Number(P.dailyPerCode) || 30 });
}

export async function onRequestPost({ request, env }) {
  const cfg = await getConfig(env), P = cfg.pluginMaker || {};
  if (cfg.aiTools?.enabled === false) return err('الذكاء الاصطناعي في الأدوات متوقف حاليًا.', 403);
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const lic = await checkLicense(env, b?.token, 'plugin-maker');
  if (!lic.ok) return err(lic.error, 403);
  const step = ['spec', 'code', 'fix', 'change'].includes(b.step) ? b.step : 'spec';

  // حد يومي لكل كود (الخطوة spec تُحسب 1، والكود والإصلاح 2)
  const cost = step === 'spec' ? 1 : 2;
  const limit = Number(lic.rec.pluginDaily) || Number(P.dailyPerCode) || 30;
  const key = `pgc:${dayOf()}:${lic.rec.code}`;
  const used = Number(await env.ITQAN_KV.get(key)) || 0;
  if (used + cost > limit) return json({ error: `وصلت إلى الحد اليومي لمصنع البلجنز (${limit} وحدة). عُد غدًا.`, limit: true }, 429);

  const status = await toolsAiStatus(env, cfg, { probeNow: false });
  const mock = env.AI_MOCK === '1';
  let out = {};
  try {
    if (step === 'spec') {
      const desc = clip(b.description, 3000).trim();
      if (desc.length < 8) return err('اكتب وصفًا أوضح للبلجن الذي تريده.');
      const type = TYPES[b.type] ? b.type : '';
      const prompt = `A 3ds Max user (architect / visualizer) wants this plugin (the description may be in Arabic):
"""${desc}"""
${type ? `Requested plugin type: ${type} — ${TYPES[type]}` : `Choose the best plugin type among: ${Object.entries(TYPES).map(([k, v]) => `${k}: ${v}`).join('\n')}`}
Design the plugin as a complete, flexible, professional tool (not a one-off script): every useful option the user could want to tweak later must be a parameter (dimensions, counts, spacing, randomness, offsets, rotation, material IDs, UV/mapping size, seed, toggles…), ordered in logical groups. Usually 6 to 25 parameters.
Return ONLY JSON with this shape:
${SPEC_SCHEMA}`;
      let spec;
      if (mock) spec = { name: 'ITQ Mock Plugin', className: 'ITQ_MockPlugin', type: type || 'modifier', summary_ar: 'بلجن تجريبي.', params: [{ id: 'amount', label: 'Amount', label_ar: 'المقدار', kind: 'worldUnits', default: 10, min: 0, max: 1000, group: 'Main' }], notes_ar: [] };
      else { const r = await ask(env, cfg, status, { system: 'You are a senior 3ds Max plugin designer. Answer with JSON only.', prompt, maxTokens: 4000 }); spec = extractJson(r.text); out.provider = r.provider; }
      out.spec = cleanSpec(spec);
    } else {
      const spec = cleanSpec(b.spec || {});
      const desc = clip(b.description, 3000);
      let prompt;
      const cid = [hex(), hex()];
      if (step === 'code') {
        prompt = `Write the complete plugin.
Original request from the user: """${desc}"""
Plugin type: ${spec.type} — ${TYPES[spec.type]}
Name: name:"${spec.name}"   Class: ${spec.className}   category:"ITQAN Tools"   ${spec.type === 'tool' ? '' : `classID:#(${cid[0]}, ${cid[1]})   (use exactly this classID)`}
Implement ALL of these parameters, with these ids, labels, kinds, defaults, ranges and groups (the user has reviewed and edited them):
${JSON.stringify(spec.params, null, 1)}
${spec.notes_ar.length ? 'Notes: ' + spec.notes_ar.join(' | ') : ''}
Add a small info label in the rollout that shows a useful count (faces, items…) after each update.`;
      } else {
        const code = clip(b.code, 60000);
        if (!code.trim()) return err('لا يوجد كود لتعديله.');
        prompt = step === 'fix'
          ? `This MAXScript plugin fails in 3ds Max. Fix the cause and return the complete corrected script (keep all parameters, the class name and the classID unchanged).
3ds Max error message / Listener output:
"""${clip(b.error, 4000)}"""
Script:
\`\`\`maxscript
${code}
\`\`\``
          : `Update this MAXScript plugin as requested and return the complete script (keep the class name and classID unchanged; keep existing parameters unless the request says otherwise).
Requested change (may be Arabic): """${clip(b.change, 2000)}"""
Script:
\`\`\`maxscript
${code}
\`\`\``;
      }
      let code, lint;
      if (mock) { code = (step === 'code' ? MOCK_CODE(spec, cid) : clip(b.code, 60000)); }
      else {
        const r = await ask(env, cfg, status, { system: SYSTEM, prompt, maxTokens: 16000 });
        code = codeOf(r.text); out.provider = r.provider;
        lint = lintMaxScript(code);
        // إصلاح ذاتي مرة واحدة إن وجد الفاحص أخطاء
        if (!lint.ok) {
          const r2 = await ask(env, cfg, status, { system: SYSTEM, prompt: `A static check found these problems in your MAXScript. Fix them and return the complete script:\n${lint.errors.map(e => `- line ${e.line}: ${e.msg}`).join('\n')}\n\`\`\`maxscript\n${code}\n\`\`\``, maxTokens: 16000 });
          const c2 = codeOf(r2.text), l2 = lintMaxScript(c2);
          if (l2.errors.length <= lint.errors.length) { code = c2; lint = l2; }
        }
      }
      out.code = code;
      out.lint = lint || lintMaxScript(code);
      out.spec = spec;
    }
  } catch (e) {
    if (e.unavailable) return json({ error: e.message, unavailable: true }, 503);
    return json({ error: 'تعذّر التوليد: ' + (e?.message || 'خطأ غير معروف') }, 502);
  }
  try { await env.ITQAN_KV.put(key, String(used + cost), { expirationTtl: 90000 }); } catch { }
  out.used = used + cost; out.limit = limit;
  return json(out);
}
