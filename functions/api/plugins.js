import { json, err, getConfig } from '../_lib/core.js';
import { checkLicense } from '../_lib/license.js';
import { MAX_PLUGIN_FILES, MAX_PLUGINS_VERSION, PM_FILES, PM_VERSION, REVIT_FILES, REVIT_VERSION } from '../_lib/maxplugins.js';
import { makeZip } from '../_lib/zip.js';

// تنزيل حزمة بلجنز 3ds Max الجاهزة (.mzp): تُبنى على الخادم بعد التحقق من كود الاشتراك.
export async function onRequestGet() {
  return json({ version: MAX_PLUGINS_VERSION, files: Object.keys(MAX_PLUGIN_FILES).length, pm: PM_VERSION, revit: REVIT_VERSION });
}
const pyStr = (s) => JSON.stringify(String(s || '').replace(/[\r\n]/g, ' ').slice(0, 80));

const msStr = (s) => '"' + String(s || '').replace(/[\\"]/g, '').replace(/[\r\n]/g, ' ').slice(0, 60) + '"';

export async function onRequestPost({ request, env }) {
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  if (b?.pack === 'pm-app') {
    // برنامج ويندوز المستقل: يُعطى الرابط للمشترك فقط (والبرنامج نفسه يطلب الكود عند التشغيل)
    const lic = await checkLicense(env, b?.token, 'project-manager');
    if (!lic.ok) return err(lic.error, 403);
    const cfg = await getConfig(env), url = cfg.pmApp?.downloadUrl || '';
    if (!/^https:\/\//.test(url)) return err('رابط تنزيل البرنامج لم يُضبط بعد.', 404);
    return json({ url, version: cfg.pmApp?.version || '' });
  }
  if (b?.pack === 'revit') {
    // أدوات Revit: إضافة pyRevit مضغوطة، مع عنوان الموقع واسم المشترك
    const lic = await checkLicense(env, b?.token, 'revit-tools');
    if (!lic.ok) return err(lic.error, 403);
    const site = new URL(request.url).origin, who = lic.rec.name || lic.rec.code;
    const info = `# -*- coding: utf-8 -*-\n# generated for this licence\nSITE = ${pyStr(site)}\nLIC_NAME = ${pyStr(who)}\n`;
    const bin = (v) => v.startsWith('base64:') ? Uint8Array.from(atob(v.slice(7)), c => c.charCodeAt(0)) : v;
    const entries = [['ITQAN.extension/lib/itqan_site.py', info], ...Object.entries(REVIT_FILES).map(([k, v]) => [k, bin(v)])];
    return new Response(makeZip(entries), { headers: {
      'content-type': 'application/zip',
      'content-disposition': `attachment; filename="ITQAN_Revit_Tools_v${REVIT_VERSION}.zip"`,
      'cache-control': 'no-store',
    } });
  }
  const isPm = b?.pack === 'pm';
  const lic = await checkLicense(env, b?.token, isPm ? 'project-manager' : 'max-plugins');
  if (!lic.ok) return err(lic.error, 403);
  const who = lic.rec.name || lic.rec.code;
  let entries, fname;
  if (isPm) {
    // مدير المشاريع: سكربتات ماكس + حزمة Python، مع عنوان الموقع لتفعيل الكود
    const site = new URL(request.url).origin;
    const run = ['name "ITQAN Project Manager"', `version ${PM_VERSION.split('.').slice(0, 2).join('.')}`, 'extract to "$userScripts\\ITQAN\\pm\\"',
      'run "$userScripts\\ITQAN\\pm\\install.ms"', 'drop "$userScripts\\ITQAN\\pm\\install.ms"', 'clear temp on MAX exit'].join('\r\n') + '\r\n';
    const info = `# generated for this licence\nSITE = ${pyStr(site)}\nLIC_NAME = ${pyStr(who)}\n`;
    entries = [['mzp.run', run], ['python/itq_pm/site_info.py', info], ...Object.entries(PM_FILES)];
    fname = `ITQAN_ProjectManager_v${PM_VERSION}.mzp`;
  } else {
    const info = `\uFEFF-- ITQAN Tools | license info (generated)\r\nglobal ITQ_Version = ${msStr(MAX_PLUGINS_VERSION)}\r\nglobal ITQ_LicName = ${msStr(who)}\r\n`;
    const run = [
      'name "ITQAN Tools"',
      `version ${MAX_PLUGINS_VERSION.split('.').slice(0, 2).join('.')}`,
      'extract to "$userScripts\\ITQAN\\"',
      'run "$userScripts\\ITQAN\\install.ms"',
      'drop "$userScripts\\ITQAN\\install.ms"',
      'clear temp on MAX exit',
    ].join('\r\n') + '\r\n';
    // الصور (خرائط أنماط الواجهات) محفوظة base64 في الحزمة
    const bin = (v) => v.startsWith('base64:') ? Uint8Array.from(atob(v.slice(7)), c => c.charCodeAt(0)) : v;
    entries = [['mzp.run', run], ['ITQ_Info.ms', info], ...Object.entries(MAX_PLUGIN_FILES).map(([k, v]) => [k, bin(v)])];
    fname = `ITQAN_Tools_Max_v${MAX_PLUGINS_VERSION}.mzp`;
  }
  const zip = makeZip(entries);
  return new Response(zip, { headers: {
    'content-type': 'application/octet-stream',
    'content-disposition': `attachment; filename="${fname}"`,
    'cache-control': 'no-store',
  } });
}
