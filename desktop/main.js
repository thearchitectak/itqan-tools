// ITQAN Tools Desktop — برنامج سطح المكتب لكل أدوات إتقان.
// - يعرض الأدوات من نسخة مضمّنة داخل البرنامج (تعمل دون إنترنت)، ويحدّثها تلقائيًا من الموقع عند توفر الاتصال.
// - طلبات /api (الذكاء الاصطناعي، التراخيص، المكتبات، Viz) تُمرَّر إلى الموقع المباشر.
// - مركز تنزيلات يحمّل أحدث البلجنات بكود المستخدم مباشرة إلى جهازه.
const { app, BrowserWindow, protocol, net, session, shell, ipcMain, dialog, Menu } = require('electron');
const path = require('path');
const fs = require('fs');
const fsp = fs.promises;
const waAuto = require('./whatsapp-auto.js');

const CFG = (() => { try { return JSON.parse(fs.readFileSync(path.join(__dirname, 'app-config.json'), 'utf8')); } catch { return {}; } })();
const SITE = (CFG.site || 'https://itqan-tools.pages.dev').replace(/\/+$/, '');
const ORIGIN = 'app://itqan';
const BUNDLE = path.join(__dirname, 'site');
const USER = () => app.getPath('userData');
const CACHE = () => path.join(USER(), 'site-cache');
const SETTINGS = () => path.join(USER(), 'settings.json');

const MIME = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp', '.gif': 'image/gif', '.ico': 'image/x-icon', '.woff2': 'font/woff2', '.woff': 'font/woff',
  '.ttf': 'font/ttf', '.otf': 'font/otf', '.wasm': 'application/wasm', '.txt': 'text/plain; charset=utf-8', '.map': 'application/json', '.mp4': 'video/mp4', '.webm': 'video/webm', '.pdf': 'application/pdf' };

protocol.registerSchemesAsPrivileged([{ scheme: 'app', privileges: { standard: true, secure: true, supportFetchAPI: true, corsEnabled: true, stream: true, codeCache: true } }]);

/* ---------------- الإعدادات ---------------- */
function readSettings() { try { return JSON.parse(fs.readFileSync(SETTINGS(), 'utf8')); } catch { return {}; } }
function writeSettings(s) { try { fs.mkdirSync(USER(), { recursive: true }); fs.writeFileSync(SETTINGS(), JSON.stringify(s, null, 2)); } catch { } }
const settings = () => ({ liveUpdate: true, downloadDir: path.join(app.getPath('downloads'), 'ITQAN'), ...readSettings() });

/* ---------------- خادم الملفات الداخلي ---------------- */
const safeRel = (p) => { const r = path.normalize(decodeURIComponent(p)).replace(/^([/\\])+/, ''); return r.startsWith('..') ? null : r; };
async function fileResponse(file) {
  const buf = await fsp.readFile(file);
  return new Response(buf, { status: 200, headers: { 'content-type': MIME[path.extname(file).toLowerCase()] || 'application/octet-stream', 'cache-control': 'no-cache' } });
}
async function exists(f) { try { return (await fsp.stat(f)).isFile(); } catch { return false; } }
let online = true;
const withTimeout = (p, ms) => Promise.race([p, new Promise((_, rej) => setTimeout(() => rej(new Error('timeout')), ms))]);

// ملف ثابت: من الموقع المباشر (وتُحفظ نسخة) ← النسخة المحفوظة ← النسخة المضمّنة في البرنامج
async function serveStatic(url) {
  let rel = safeRel(url.pathname === '/' ? '/index.html' : url.pathname);
  if (rel == null || rel.startsWith('admin')) return new Response('غير متاح', { status: 404 });
  const st = settings();
  if (st.liveUpdate !== false && online) {
    try {
      const r = await withTimeout(net.fetch(SITE + '/' + rel.replace(/\\/g, '/'), { cache: 'no-cache' }), 6000);
      if (r.ok && !(r.headers.get('content-type') || '').includes('text/html') || (r.ok && rel.endsWith('.html'))) {
        const buf = Buffer.from(await r.arrayBuffer());
        const dst = path.join(CACHE(), rel);
        fsp.mkdir(path.dirname(dst), { recursive: true }).then(() => fsp.writeFile(dst, buf)).catch(() => { });
        return new Response(buf, { status: 200, headers: { 'content-type': MIME[path.extname(rel).toLowerCase()] || r.headers.get('content-type') || 'application/octet-stream', 'cache-control': 'no-cache' } });
      }
    } catch { }
  }
  for (const base of [CACHE(), BUNDLE]) { const f = path.join(base, rel); if (await exists(f)) return fileResponse(f); }
  // تطبيق صفحة واحدة: أي مسار غير موجود يعرض الصفحة الرئيسية
  if (!path.extname(rel)) for (const base of [CACHE(), BUNDLE]) { const f = path.join(base, 'index.html'); if (await exists(f)) return fileResponse(f); }
  return new Response('Not found', { status: 404 });
}

// طلبات الخادم تُمرَّر إلى الموقع المباشر، مع نسخة احتياطية من الإعدادات للعمل دون إنترنت
async function serveApi(req, url) {
  const target = SITE + url.pathname + url.search;
  const headers = new Headers(req.headers); headers.delete('origin'); headers.delete('referer'); headers.delete('host');
  headers.set('x-itqan-desktop', app.getVersion());
  const init = { method: req.method, headers, redirect: 'follow' };
  if (!['GET', 'HEAD'].includes(req.method)) { init.body = Buffer.from(await req.arrayBuffer()); }
  const backup = path.join(USER(), 'api-config.json');
  try {
    const r = await net.fetch(target, init);
    online = true;
    if (url.pathname === '/api/config' && r.ok) { const t = await r.text(); fsp.writeFile(backup, t).catch(() => { }); return new Response(t, { status: 200, headers: { 'content-type': 'application/json; charset=utf-8' } }); }
    const h = new Headers(r.headers); h.delete('content-encoding'); h.delete('content-length');
    return new Response(r.body, { status: r.status, headers: h });
  } catch {
    online = false;
    if (url.pathname === '/api/config' && await exists(backup)) return fileResponse(backup);
    if (url.pathname === '/api/config') { const f = path.join(BUNDLE, 'api-config.json'); if (await exists(f)) return fileResponse(f); }
    if (url.pathname === '/api/track') return new Response(null, { status: 204 });
    return new Response(JSON.stringify({ error: 'لا يوجد اتصال بالإنترنت. هذه الميزة تحتاج إلى الاتصال، أما أدوات الملفات والحاسبات فتعمل دون إنترنت.' }), { status: 503, headers: { 'content-type': 'application/json; charset=utf-8' } });
  }
}

/* ---------------- النافذة ---------------- */
let win = null, pending = null;
function actionFromArgs(argv) {
  const a = argv.find(x => /^--(open|get)=/.test(x)); if (!a) return null;
  const [k, v] = a.slice(2).split('='); return { [k]: v };
}
const hashOf = (act) => act?.open === 'viz' ? '#/tool/viz' : '#/tool/desktop-app' + (act?.get ? '?get=' + encodeURIComponent(act.get) : '');
function sendAction(act) {
  if (!act || !win) return;
  win.webContents.executeJavaScript(`location.hash = ${JSON.stringify(hashOf(act))}`).catch(() => { });
}

/* ---------------- صندوق «أرسل اللقطة إلى Viz» من 3ds Max ----------------
   سكربت ماكس يحفظ لقطة الشاشة أو آخر رندر في Documents\ITQAN\Viz_Inbox ثم يشغّل البرنامج بـ --open=viz.
   البرنامج يراقب المجلد ويسلّم الصور الجديدة إلى استوديو Viz، ثم ينقلها إلى المجلد الفرعي Done. */
const INBOX = path.join(app.getPath('documents'), 'ITQAN', 'Viz_Inbox');
const IMG_RX = /\.(png|jpe?g|webp|bmp)$/i;
let inboxTimer = 0;
function inboxFiles() { try { return fs.readdirSync(INBOX).filter(f => IMG_RX.test(f)).map(f => path.join(INBOX, f)); } catch { return []; } }
function notifyInbox() {
  clearTimeout(inboxTimer);
  inboxTimer = setTimeout(() => { const n = inboxFiles().length; if (n && win) { win.webContents.send('itq:inbox', n); if (win.isMinimized()) win.restore(); win.focus(); } }, 700);
}
function startInbox() {
  try {
    fs.mkdirSync(path.join(INBOX, 'Done'), { recursive: true });
    fs.writeFileSync(path.join(INBOX, 'app.txt'), process.execPath, 'utf8'); // يقرأه سكربت ماكس لتشغيل البرنامج
    fs.watch(INBOX, (_ev, f) => { if (f && IMG_RX.test(f)) notifyInbox(); });
  } catch (e) { console.error('inbox', e); }
}
ipcMain.handle('itq:take-inbox', async () => {
  const out = [];
  for (const f of inboxFiles().slice(0, 12)) {
    try {
      const data = await fsp.readFile(f); if (!data.length) continue;
      out.push({ name: path.basename(f), data: data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength) });
      const dst = path.join(INBOX, 'Done', Date.now() + '_' + path.basename(f));
      await fsp.rename(f, dst).catch(() => fsp.unlink(f));
    } catch { }
  }
  return out;
});
function iconPath() { const p = path.join(__dirname, 'build', 'icon.png'); return fs.existsSync(p) ? p : undefined; }

function createWindow() {
  const st = settings();
  win = new BrowserWindow({
    width: st.w || 1360, height: st.h || 880, minWidth: 900, minHeight: 600, show: false, backgroundColor: '#f5f7fa', title: 'أدوات إتقان', icon: iconPath(),
    webPreferences: { preload: path.join(__dirname, 'preload.js'), contextIsolation: true, sandbox: false, spellcheck: false },
  });
  if (st.max) win.maximize();
  win.once('ready-to-show', () => win.show());
  win.on('close', () => { const b = win.getNormalBounds(); writeSettings({ ...readSettings(), w: b.width, h: b.height, max: win.isMaximized() }); });
  win.loadURL(ORIGIN + '/' + (pending?.open || pending?.get ? hashOf(pending) : ''));
  pending = null;

  // الروابط الخارجية تُفتح في المتصفح، ونوافذ المعاينة الداخلية (blob) تبقى داخل البرنامج
  win.webContents.setWindowOpenHandler(({ url }) => {
    if (url.startsWith(ORIGIN) || url.startsWith('blob:') || url === 'about:blank') return { action: 'allow', overrideBrowserWindowOptions: { icon: iconPath(), autoHideMenuBar: true } };
    // نافذة تسجيل الدخول بحساب OpenRouter داخل البرنامج (تعود إلى صفحة الموقع التي ترسل الرمز إلى الاستوديو)
    if (url.startsWith('https://openrouter.ai/auth')) return { action: 'allow', overrideBrowserWindowOptions: { width: 520, height: 720, icon: iconPath(), autoHideMenuBar: true, webPreferences: { contextIsolation: true, sandbox: true } } };
    if (/^https?:|^mailto:|^whatsapp:/.test(url)) shell.openExternal(url);
    return { action: 'deny' };
  });
  win.webContents.on('will-navigate', (e, url) => { if (!url.startsWith(ORIGIN)) { e.preventDefault(); if (/^https?:|^mailto:|^whatsapp:/.test(url)) shell.openExternal(url); } });
}

function buildMenu() {
  const go = (hash) => win?.webContents.executeJavaScript(`location.hash = ${JSON.stringify(hash)}`).catch(() => { });
  Menu.setApplicationMenu(Menu.buildFromTemplate([
    { label: 'البرنامج', submenu: [
      { label: 'الصفحة الرئيسية', accelerator: 'Alt+Home', click: () => go('#/') },
      { label: 'مركز التنزيلات', accelerator: 'CmdOrCtrl+D', click: () => go('#/tool/desktop-app') },
      { label: 'استوديو الإظهار (Viz)', click: () => go('#/tool/viz') },
      { label: 'تفعيل كود الاشتراك', click: () => go('#/subscribe') },
      { type: 'separator' },
      { label: 'فتح الموقع في المتصفح', click: () => shell.openExternal(SITE) },
      { label: 'فتح مجلد التنزيلات', click: async () => { const d = settings().downloadDir; await fsp.mkdir(d, { recursive: true }).catch(() => { }); shell.openPath(d); } },
      { type: 'separator' },
      { label: 'خروج', role: 'quit' },
    ] },
    { label: 'تحرير', submenu: [{ label: 'تراجع', role: 'undo' }, { label: 'إعادة', role: 'redo' }, { type: 'separator' }, { label: 'قص', role: 'cut' }, { label: 'نسخ', role: 'copy' }, { label: 'لصق', role: 'paste' }, { label: 'تحديد الكل', role: 'selectAll' }] },
    { label: 'عرض', submenu: [
      { label: 'رجوع', accelerator: 'Alt+Left', click: () => win?.webContents.navigationHistory?.canGoBack() && win.webContents.navigationHistory.goBack() },
      { label: 'إعادة التحميل', role: 'reload' },
      { type: 'separator' }, { label: 'تكبير', role: 'zoomIn' }, { label: 'تصغير', role: 'zoomOut' }, { label: 'الحجم الأصلي', role: 'resetZoom' },
      { type: 'separator' }, { label: 'ملء الشاشة', role: 'togglefullscreen' },
      { label: 'أدوات المطور', role: 'toggleDevTools', visible: !app.isPackaged },
    ] },
    { label: 'مساعدة', submenu: [
      { label: 'التحقق من وجود تحديث للبرنامج', click: () => checkAppUpdate(true) },
      { label: 'حول البرنامج', click: () => dialog.showMessageBox(win, { type: 'info', title: 'أدوات إتقان', message: 'أدوات إتقان لسطح المكتب', detail: `الإصدار ${app.getVersion()}\nالمهندس/ أحمد خالد\n${SITE}`, buttons: ['حسنًا'] }) },
    ] },
  ]));
}

/* ---------------- تحديث البرنامج نفسه ----------------
   يعرف البرنامج أحدث إصدار من مصدرين: آخر إصدار منشور في GitHub Releases (الوسم desktop-vX.Y.Z)، والإصدار المكتوب
   في لوحة التحكم. إن وجد أحدث من إصداره سأل: «تحديث الآن» ينزّل ملف التثبيت داخل البرنامج (مع شريط التقدم)،
   ويثبّته بصمت فوق الإصدار الحالي، ثم يعيد فتح البرنامج. */
const REPO = CFG.repo || 'thearchitectak/itqan-tools';
const newer = (a, b) => { const x = String(a).split('.').map(Number), y = String(b).split('.').map(Number); for (let i = 0; i < 3; i++) { if ((x[i] || 0) > (y[i] || 0)) return true; if ((x[i] || 0) < (y[i] || 0)) return false; } return false; };
async function latestFromGitHub() {
  const r = await withTimeout(net.fetch(`https://api.github.com/repos/${REPO}/releases?per_page=30`, { headers: { 'user-agent': 'ITQAN-Tools-Desktop', accept: 'application/vnd.github+json' } }), 12000);
  if (!r.ok) return null;
  let best = null;
  for (const rel of await r.json()) {
    const m = /^desktop-v(\d+\.\d+\.\d+)$/.exec(rel.tag_name || ''); if (!m || rel.draft || rel.prerelease) continue;
    const exe = (rel.assets || []).find(x => /\.exe$/i.test(x.name || ''));
    if (exe && (!best || newer(m[1], best.version))) best = { version: m[1], downloadUrl: exe.browser_download_url, size: exe.size || 0 };
  }
  return best;
}
async function latestFromSite() {
  const c = await withTimeout(net.fetch(SITE + '/api/config').then(r => r.json()), 12000), d = c.desktopApp || {};
  return d.version && /^https:\/\//.test(d.downloadUrl || '') ? { version: String(d.version).trim(), downloadUrl: d.downloadUrl, size: 0 } : null;
}
let updating = false;
async function installUpdate(u) {
  updating = true;
  const f = path.join(app.getPath('temp'), `ITQAN_Tools_Setup_${u.version}.exe`);
  try {
    win?.setProgressBar(0.01);
    const r = await net.fetch(u.downloadUrl); if (!r.ok) throw new Error('تعذّر تنزيل التحديث (' + r.status + ')');
    const total = +r.headers.get('content-length') || u.size || 0; let got = 0;
    const out = fs.createWriteStream(f), rd = r.body.getReader();
    for (;;) {
      const { done, value } = await rd.read(); if (done) break;
      out.write(Buffer.from(value)); got += value.length;
      if (total) win?.setProgressBar(Math.min(0.99, got / total));
      win?.setTitle(`أدوات إتقان — تنزيل التحديث ${u.version}… ${total ? Math.round(100 * got / total) + '%' : Math.round(got / 1048576) + ' م.ب'}`);
    }
    await new Promise((res, rej) => out.end(err => err ? rej(err) : res()));
    if ((await fsp.stat(f)).size < 1048576) throw new Error('ملف التحديث غير مكتمل');
    win?.setProgressBar(-1); win?.setTitle('أدوات إتقان');
    const ok = await dialog.showMessageBox(win, { type: 'info', title: 'التحديث جاهز', message: `نُزّل الإصدار ${u.version}.`, detail: 'سيُغلق البرنامج الآن ويُثبَّت التحديث، ثم يُفتح من جديد تلقائيًا خلال لحظات.', buttons: ['تثبيت الآن', 'لاحقًا'], defaultId: 0, cancelId: 1 });
    if (ok.response !== 0) { updating = false; return; }
    // تثبيت صامت فوق الإصدار الحالي (المجلد نفسه)، ثم يُفتح البرنامج بعد انتهائه
    const { spawn } = require('child_process');
    spawn(f, ['/S', '--force-run'], { detached: true, stdio: 'ignore' }).unref();
    setTimeout(() => app.quit(), 300);
  } catch (e) {
    updating = false; win?.setProgressBar(-1); win?.setTitle('أدوات إتقان');
    const r2 = await dialog.showMessageBox(win, { type: 'warning', title: 'أدوات إتقان', message: 'تعذّر تنزيل التحديث داخل البرنامج.', detail: String(e?.message || e) + '\nيمكنك تنزيله من المتصفح وتثبيته يدويًا.', buttons: ['فتح رابط التنزيل', 'إغلاق'], defaultId: 0, cancelId: 1 });
    if (r2.response === 0) shell.openExternal(u.downloadUrl);
  }
}
async function checkAppUpdate(manual) {
  if (updating) return;
  let a = null, b = null;
  try { a = await latestFromGitHub(); } catch { }
  try { b = await latestFromSite(); } catch { }
  const u = a && b ? (newer(b.version, a.version) ? b : a) : (a || b);
  if (!u) { if (manual) dialog.showMessageBox(win, { type: 'warning', title: 'أدوات إتقان', message: 'تعذّر الاتصال للتحقق من التحديثات.', buttons: ['حسنًا'] }); return; }
  if (newer(u.version, app.getVersion())) {
    const r = await dialog.showMessageBox(win, { type: 'info', title: 'تحديث متاح', message: `يتوفر الإصدار ${u.version} من البرنامج (لديك ${app.getVersion()}).`, detail: 'يُنزَّل التحديث ويُثبَّت داخل البرنامج، ثم يُعاد فتحه تلقائيًا. (الأدوات نفسها تتحدث وحدها دون تثبيت.)', buttons: ['تحديث الآن', 'لاحقًا'], defaultId: 0, cancelId: 1 });
    if (r.response === 0) installUpdate(u);
  } else if (manual) dialog.showMessageBox(win, { type: 'info', title: 'أدوات إتقان', message: `لديك أحدث إصدار من البرنامج (${app.getVersion()}).`, buttons: ['حسنًا'] });
}

/* ---------------- واجهة البرنامج للصفحات (عبر preload) ---------------- */
const inDir = (dir, rel) => { const p = path.resolve(dir, rel); if (!p.startsWith(path.resolve(dir))) throw new Error('مسار غير صالح'); return p; };
ipcMain.handle('itq:settings', () => settings());
ipcMain.handle('itq:set-settings', (_e, s) => { const allowed = {}; for (const k of ['liveUpdate', 'downloadDir', 'installed']) if (k in s) allowed[k] = s[k]; writeSettings({ ...readSettings(), ...allowed }); return settings(); });
ipcMain.handle('itq:choose-folder', async () => { const r = await dialog.showOpenDialog(win, { properties: ['openDirectory', 'createDirectory'], defaultPath: settings().downloadDir }); return r.canceled ? null : r.filePaths[0]; });
// حفظ ملف أو مجموعة ملفات داخل مجلد التنزيلات (لا يُسمح بالكتابة خارجه)
ipcMain.handle('itq:save', async (_e, { name, data, sub }) => {
  const base = settings().downloadDir, dir = sub ? inDir(base, sub) : base;
  await fsp.mkdir(dir, { recursive: true });
  const f = inDir(dir, path.basename(name)); await fsp.writeFile(f, Buffer.from(data)); return f;
});
ipcMain.handle('itq:save-tree', async (_e, { sub, files }) => {
  const dir = inDir(settings().downloadDir, sub);
  for (const [rel, data] of files) { const f = inDir(dir, rel); await fsp.mkdir(path.dirname(f), { recursive: true }); await fsp.writeFile(f, Buffer.from(data)); }
  return dir;
});
// تنزيل ملف كبير من رابط (مثل ملف تثبيت برنامج) مع إرسال نسبة التقدم
ipcMain.handle('itq:download-url', async (e, { url, name }) => {
  if (!/^https:\/\//.test(url)) throw new Error('رابط غير صالح');
  const dir = settings().downloadDir; await fsp.mkdir(dir, { recursive: true });
  const f = inDir(dir, path.basename(name || new URL(url).pathname.split('/').pop() || 'download.bin'));
  const r = await net.fetch(url); if (!r.ok) throw new Error('تعذّر التنزيل (' + r.status + ')');
  const total = +r.headers.get('content-length') || 0; let got = 0;
  const out = fs.createWriteStream(f), rd = r.body.getReader();
  for (;;) { const { done, value } = await rd.read(); if (done) break; out.write(Buffer.from(value)); got += value.length; e.sender.send('itq:progress', { url, got, total }); }
  await new Promise((res, rej) => out.end(err => err ? rej(err) : res()));
  return f;
});
const inDownloads = (p) => path.resolve(p).startsWith(path.resolve(settings().downloadDir));
ipcMain.handle('itq:open', (_e, p) => { if (!inDownloads(p)) throw new Error('مسار غير مسموح'); return shell.openPath(p); });
ipcMain.handle('itq:show', (_e, p) => { if (!inDownloads(p)) throw new Error('مسار غير مسموح'); shell.showItemInFolder(p); });
ipcMain.handle('itq:open-downloads', async () => { const d = settings().downloadDir; await fsp.mkdir(d, { recursive: true }); return shell.openPath(d); });
ipcMain.handle('itq:info', () => ({ version: app.getVersion(), site: SITE, platform: process.platform, online }));

/* ---------------- التشغيل ---------------- */
if (!app.requestSingleInstanceLock()) app.quit();
else {
  pending = actionFromArgs(process.argv);
  app.on('second-instance', (_e, argv) => {
    if (win) { if (win.isMinimized()) win.restore(); win.focus(); sendAction(actionFromArgs(argv)); }
  });
  app.whenReady().then(async () => {
    app.setAppUserModelId('com.itqan.tools');
    protocol.handle('app', (req) => {
      const url = new URL(req.url);
      if (url.host !== 'itqan') return new Response('Not found', { status: 404 });
      return url.pathname.startsWith('/api/') ? serveApi(req, url) : serveStatic(url);
    });
    // السماح بأذونات الملفات والحافظة والإشعارات لصفحات البرنامج فقط
    session.defaultSession.setPermissionRequestHandler((wc, perm, cb, details) => cb((details.requestingUrl || wc.getURL()).startsWith(ORIGIN) && ['fileSystem', 'clipboard-read', 'clipboard-sanitized-write', 'notifications', 'fullscreen'].includes(perm)));
    session.defaultSession.on('will-download', (_e, item) => { item.setSaveDialogOptions({ title: 'حفظ الملف', defaultPath: path.join(settings().downloadDir, item.getFilename()) }); });
    if (process.platform === 'win32') {
      app.setUserTasks([
        { program: process.execPath, arguments: '--open=downloads', iconPath: process.execPath, iconIndex: 0, title: 'مركز التنزيلات', description: 'تنزيل أحدث البلجنات بكودك' },
        { program: process.execPath, arguments: '--get=all', iconPath: process.execPath, iconIndex: 0, title: 'تنزيل كل التحديثات الآن', description: 'يحمّل أحدث إصدار من كل ما اشتركت فيه' },
      ]);
    }
    buildMenu();
    createWindow();
    waAuto.register(() => win);
    startInbox();
    setTimeout(() => checkAppUpdate(false), 8000);
    // ومرة كل ست ساعات ما دام البرنامج مفتوحًا
    setInterval(() => checkAppUpdate(false), 6 * 3600 * 1000);
  });
  app.on('window-all-closed', () => app.quit());
}
