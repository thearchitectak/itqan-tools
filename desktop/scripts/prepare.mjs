// ينسخ ملفات الموقع (public) إلى مجلد site داخل البرنامج، ويكتب عنوان الموقع ورقم الإصدار.
// الاستخدام: node scripts/prepare.mjs [site_url]
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
const here = path.dirname(fileURLToPath(import.meta.url)), root = path.resolve(here, '..'), pub = path.resolve(root, '..', 'public'), out = path.join(root, 'site');
const site = (process.argv[2] || process.env.ITQAN_SITE || 'https://itqan-tools.pages.dev').replace(/\/+$/, '');
fs.rmSync(out, { recursive: true, force: true });
const skip = new Set(['admin', '_headers', '_redirects']);
(function copy(src, dst) {
  fs.mkdirSync(dst, { recursive: true });
  for (const e of fs.readdirSync(src, { withFileTypes: true })) {
    if (src === pub && skip.has(e.name)) continue;
    const s = path.join(src, e.name), d = path.join(dst, e.name);
    e.isDirectory() ? copy(s, d) : fs.copyFileSync(s, d);
  }
})(pub, out);
fs.writeFileSync(path.join(root, 'app-config.json'), JSON.stringify({ site, built: new Date().toISOString() }, null, 2));
let n = 0; (function count(d) { for (const e of fs.readdirSync(d, { withFileTypes: true })) e.isDirectory() ? count(path.join(d, e.name)) : n++; })(out);
console.log(`site copied: ${n} files → ${out}\nsite url: ${site}`);
// نسخة من إعدادات الموقع ليعمل البرنامج من أول تشغيل حتى دون إنترنت
try {
  const r = await fetch(site + '/api/config', { signal: AbortSignal.timeout(15000) });
  if (r.ok) { fs.writeFileSync(path.join(out, 'api-config.json'), await r.text()); console.log('api-config.json saved'); }
} catch { console.log('api-config.json skipped (offline)'); }
