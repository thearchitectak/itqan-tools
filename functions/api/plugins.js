import { json, err } from '../_lib/core.js';
import { checkLicense } from '../_lib/license.js';
import { MAX_PLUGIN_FILES, MAX_PLUGINS_VERSION } from '../_lib/maxplugins.js';
import { makeZip } from '../_lib/zip.js';

// تنزيل حزمة بلجنز 3ds Max الجاهزة (.mzp): تُبنى على الخادم بعد التحقق من كود الاشتراك.
export async function onRequestGet() {
  return json({ version: MAX_PLUGINS_VERSION, files: Object.keys(MAX_PLUGIN_FILES).length });
}

const msStr = (s) => '"' + String(s || '').replace(/[\\"]/g, '').replace(/[\r\n]/g, ' ').slice(0, 60) + '"';

export async function onRequestPost({ request, env }) {
  let b; try { b = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const lic = await checkLicense(env, b?.token, 'max-plugins');
  if (!lic.ok) return err(lic.error, 403);
  const info = `\uFEFF-- ITQAN Tools | license info (generated)\r\nglobal ITQ_Version = ${msStr(MAX_PLUGINS_VERSION)}\r\nglobal ITQ_LicName = ${msStr(lic.rec.name || lic.rec.code)}\r\n`;
  const run = [
    'name "ITQAN Tools"',
    `version ${MAX_PLUGINS_VERSION.split('.').slice(0, 2).join('.')}`,
    'extract to "$userScripts\\ITQAN\\"',
    'run "$userScripts\\ITQAN\\install.ms"',
    'clear temp on MAX exit',
  ].join('\r\n') + '\r\n';
  const entries = [['mzp.run', run], ['ITQ_Info.ms', info], ...Object.entries(MAX_PLUGIN_FILES)];
  const zip = makeZip(entries);
  return new Response(zip, { headers: {
    'content-type': 'application/octet-stream',
    'content-disposition': `attachment; filename="ITQAN_Tools_Max_v${MAX_PLUGINS_VERSION}.mzp"`,
    'cache-control': 'no-store',
  } });
}
