// يجمع حزم 3ds Max في وحدة JS تُستخدم على الخادم لبناء ملفات .mzp بعد التحقق من الاشتراك:
//  - plugins/max     → حزمة البلجنز (max-plugins)
//  - plugins/max-pm  → مدير المشاريع (project-manager): سكربتات + ملفات Python
// التشغيل: node scripts/build-max-plugins.mjs
import { readdirSync, readFileSync, writeFileSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';
function collect(dir, exts) {
  const out = {};
  const walk = (d) => { for (const f of readdirSync(d).sort()) { const p = join(d, f); if (statSync(p).isDirectory()) { if (f !== '__pycache__') walk(p); } else if (exts.some(e => f.endsWith(e))) out[relative(dir, p).replace(/\\/g, '/')] = readFileSync(p, 'utf8').replace(/\r?\n/g, f.endsWith('.ms') ? '\r\n' : '\n'); } };
  walk(dir); return out;
}
const ver = (d) => JSON.parse(readFileSync(`${d}/version.json`, 'utf8')).version;
const max = collect('plugins/max', ['.ms']), pm = collect('plugins/max-pm', ['.ms', '.py']);
writeFileSync('functions/_lib/maxplugins.js', `// ملف مولَّد تلقائيًا من plugins/ — لا تعدّله يدويًا (scripts/build-max-plugins.mjs)
export const MAX_PLUGINS_VERSION = ${JSON.stringify(ver('plugins/max'))};
export const MAX_PLUGIN_FILES = ${JSON.stringify(max)};
export const PM_VERSION = ${JSON.stringify(ver('plugins/max-pm'))};
export const PM_FILES = ${JSON.stringify(pm)};
`);
console.log('max:', Object.keys(max).length, 'files v' + ver('plugins/max'), '| pm:', Object.keys(pm).length, 'files v' + ver('plugins/max-pm'));
