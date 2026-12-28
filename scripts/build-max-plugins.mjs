// يجمع حزم 3ds Max في وحدة JS تُستخدم على الخادم لبناء ملفات .mzp بعد التحقق من الاشتراك:
//  - plugins/max     → حزمة البلجنز (max-plugins)
//  - plugins/max-pm  → مدير المشاريع (project-manager): سكربتات + ملفات Python
//  - plugins/revit   → أدوات Revit (revit-tools): إضافة pyRevit (الصور تُحفظ base64)
// التشغيل: node scripts/build-max-plugins.mjs
import { readdirSync, readFileSync, writeFileSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';
import { lintMaxScript } from './lint-maxscript.mjs';
// أي خطأ MAXScript معروف يوقف البناء قبل أن يصل إلى المستخدم
const lint = lintMaxScript(['plugins/max', 'plugins/max-pm']);
if (lint.length) { console.error(lint.join('\n')); console.error(`\nتوقف البناء: ${lint.length} مشكلة في MAXScript`); process.exit(1); }
const BIN = ['.png', '.ico', '.dll'];
function collect(dir, exts) {
  const out = {};
  const walk = (d) => { for (const f of readdirSync(d).sort()) { const p = join(d, f); if (statSync(p).isDirectory()) { if (f !== '__pycache__') walk(p); } else if (exts.some(e => f.endsWith(e))) {
    const key = relative(dir, p).replace(/\\/g, '/');
    if (BIN.some(e => f.endsWith(e))) out[key] = 'base64:' + readFileSync(p).toString('base64');
    else out[key] = readFileSync(p, 'utf8').replace(/\r?\n/g, (f.endsWith('.ms') || f.endsWith('.bat') || f.endsWith('.txt')) ? '\r\n' : '\n');
  } } };
  walk(dir); return out;
}
const ver = (d) => JSON.parse(readFileSync(`${d}/version.json`, 'utf8')).version;
const max = collect('plugins/max', ['.ms', '.png', '.dll']), pm = collect('plugins/max-pm', ['.ms', '.py']), rvt = collect('plugins/revit', ['.py', '.yaml', '.png', '.bat', '.txt']);
writeFileSync('functions/_lib/maxplugins.js', `// ملف مولَّد تلقائيًا من plugins/ — لا تعدّله يدويًا (scripts/build-max-plugins.mjs)
export const MAX_PLUGINS_VERSION = ${JSON.stringify(ver('plugins/max'))};
export const MAX_PLUGIN_FILES = ${JSON.stringify(max)};
export const PM_VERSION = ${JSON.stringify(ver('plugins/max-pm'))};
export const PM_FILES = ${JSON.stringify(pm)};
export const REVIT_VERSION = ${JSON.stringify(ver('plugins/revit'))};
export const REVIT_FILES = ${JSON.stringify(rvt)};
`);
console.log('max:', Object.keys(max).length, 'files v' + ver('plugins/max'), '| pm:', Object.keys(pm).length, 'files v' + ver('plugins/max-pm'), '| revit:', Object.keys(rvt).length, 'files v' + ver('plugins/revit'));
