// يجمع ملفات plugins/max/*.ms في وحدة JS تُستخدم على الخادم لبناء حزمة .mzp بعد التحقق من الاشتراك.
// التشغيل: node scripts/build-max-plugins.mjs
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
const dir = 'plugins/max';
const files = {};
for (const f of readdirSync(dir).sort()) if (f.endsWith('.ms')) files[f] = readFileSync(`${dir}/${f}`, 'utf8').replace(/\r?\n/g, '\r\n');
const version = JSON.parse(readFileSync(`${dir}/version.json`, 'utf8')).version;
writeFileSync('functions/_lib/maxplugins.js', `// ملف مولَّد تلقائيًا من plugins/max — لا تعدّله يدويًا (scripts/build-max-plugins.mjs)\nexport const MAX_PLUGINS_VERSION = ${JSON.stringify(version)};\nexport const MAX_PLUGIN_FILES = ${JSON.stringify(files, null, 0)};\n`);
console.log('built', Object.keys(files).length, 'files, v' + version);
