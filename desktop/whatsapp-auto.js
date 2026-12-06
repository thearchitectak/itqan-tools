// الإرسال التلقائي لأداة «مُرسِل رسائل واتساب» داخل البرنامج:
// نافذة واتساب ويب خاصة بالبرنامج (تسجيل الدخول برمز QR مرة واحدة، وتبقى الجلسة محفوظة)، تفتح محادثة كل رقم
// والرسالة مكتوبة، وتنتظر معاينة الروابط، ثم تضغط Enter وتتأكد أن الرسالة خرجت قبل الانتقال إلى الرقم التالي.
// الطابور نفسه (الفواصل والحد اليومي والإيقاف) تديره صفحة الأداة؛ هنا إرسال رسالة واحدة في كل طلب.
const { BrowserWindow, ipcMain, shell } = require('electron');

const WA = process.env.ITQ_WA_URL || 'https://web.whatsapp.com/';
let waWin = null, busy = false, cancel = false;

const UA = () => `Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/${process.versions.chrome} Safari/537.36`;
const sleep = (ms) => new Promise(r => setTimeout(r, ms));

// حالة الصفحة كما يراها المستخدم: تسجيل الدخول، مربع الكتابة، رسالة «رقم غير صالح»، عدد الرسائل الصادرة
const PROBE = `(() => {
  const q = (s) => document.querySelector(s);
  const logged = !!(q('#pane-side') || q('[data-testid="chat-list"]') || q('#side'));
  const qr = !logged && !!(q('canvas[aria-label]') || q('div[data-ref] canvas') || q('[data-testid="qrcode"]'));
  let box = q('footer div[contenteditable="true"]');
  if (!box) { const all = [...document.querySelectorAll('#main div[contenteditable="true"]')]; box = all[all.length - 1] || null; }
  const dlg = [...document.querySelectorAll('[role="dialog"], div[data-animate-modal-popup="true"]')].map(d => d.innerText || '').join(' ');
  const invalid = /invalid|غير صالح|isn.t on WhatsApp|not on WhatsApp|ليس على واتساب|ليس مسجل|غير مسجل/i.test(dlg);
  const outs = document.querySelectorAll('#main .message-out');
  const last = outs[outs.length - 1];
  const pending = !!(last && last.querySelector('[data-icon="msg-time"], [data-icon="msg-time-light"]'));
  const failed = !!(last && last.querySelector('[data-icon="msg-error"], [data-icon="error"]'));
  return { logged, qr, box: !!box, text: box ? (box.innerText || '').trim().length : 0, invalid, dlg: dlg.slice(0, 200), outs: outs.length, pending, failed };
})()`;
const FOCUS = `(() => { let b = document.querySelector('footer div[contenteditable="true"]'); if (!b) { const a = [...document.querySelectorAll('#main div[contenteditable="true"]')]; b = a[a.length - 1]; }
  if (!b) return false; b.focus(); const r = document.createRange(); r.selectNodeContents(b); r.collapse(false); const s = getSelection(); s.removeAllRanges(); s.addRange(r); return true; })()`;
const CLICK_SEND = `(() => { const i = document.querySelector('footer [data-icon="send"], footer [data-icon="wds-ic-send-filled"], footer button[aria-label="Send"], footer button[aria-label="إرسال"]');
  const b = i && (i.closest('button') || i.closest('[role="button"]') || i); if (!b) return false; b.click(); return true; })()`;

function ensureWin(show = true) {
  if (waWin && !waWin.isDestroyed()) { if (show) { if (waWin.isMinimized()) waWin.restore(); waWin.show(); } return waWin; }
  waWin = new BrowserWindow({
    width: 1100, height: 820, title: 'واتساب — أدوات إتقان', autoHideMenuBar: true, show,
    webPreferences: { partition: 'persist:itq-whatsapp', contextIsolation: true, sandbox: true, backgroundThrottling: false, spellcheck: false },
  });
  waWin.webContents.setUserAgent(UA());
  // الروابط داخل المحادثات تُفتح في المتصفح، لا في هذه النافذة
  waWin.webContents.setWindowOpenHandler(({ url }) => { if (/^https?:/.test(url)) shell.openExternal(url); return { action: 'deny' }; });
  waWin.on('closed', () => { waWin = null; cancel = true; });
  waWin.loadURL(WA);
  return waWin;
}
const probe = async () => { try { return await waWin.webContents.executeJavaScript(PROBE, true); } catch { return null; } };

// ينتظر حتى تتحقق الدالة أو تنتهي المهلة (أو يُلغى الإرسال)
async function until(fn, ms) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) {
    if (cancel || !waWin) return { cancelled: true };
    const s = await probe();
    if (s) { const r = fn(s); if (r) return { s, r }; }
    await sleep(500);
  }
  return { timeout: true, s: await probe() };
}

async function pressEnter() {
  const wc = waWin.webContents;
  await wc.executeJavaScript(FOCUS, true).catch(() => false);
  wc.sendInputEvent({ type: 'keyDown', keyCode: 'Enter' });
  wc.sendInputEvent({ type: 'char', keyCode: '\r' });
  wc.sendInputEvent({ type: 'keyUp', keyCode: 'Enter' });
}

async function sendOne({ phone, text, previewWait = 8 }) {
  const d = String(phone || '').replace(/\D/g, '');
  if (!/^\d{8,15}$/.test(d)) return { status: 'invalid', note: 'رقم غير صالح' };
  ensureWin(true);
  // لا تُغادر المحادثة السابقة قبل أن تخرج رسالتها
  await until(s => !s.pending, 30000);
  if (!String(text || '').trim()) return { status: 'failed', note: 'الرسالة فارغة' };
  try { await waWin.loadURL(WA + 'send?phone=' + d + '&text=' + encodeURIComponent(text)); } catch { /* واتساب يعيد التوجيه داخل الصفحة: نتابع بالفحص */ }
  // تسجيل الدخول، أو مربع الكتابة جاهزًا ومعه النص، أو رسالة الرقم غير المسجل
  const w = await until(s => (s.qr ? 'login' : s.invalid ? 'invalid' : (s.box && s.text > 0) ? 'ready' : null), 75000);
  if (w.cancelled) return { status: 'stopped' };
  if (w.timeout) return { status: w.s?.qr ? 'login' : 'failed', note: w.s?.qr ? 'سجّل الدخول إلى واتساب' : 'لم تجهز المحادثة في الوقت' };
  if (w.r === 'login') return { status: 'login', note: 'سجّل الدخول إلى واتساب' };
  if (w.r === 'invalid') return { status: 'nowa', note: 'الرقم غير مسجل في واتساب' };
  // وقت لظهور معاينة الروابط والصور داخل الرسالة
  for (let k = 0; k < Math.max(0, +previewWait || 0) * 2; k++) { if (cancel || !waWin) return { status: 'stopped' }; await sleep(500); }
  await pressEnter();
  let sent = await until(s => (s.text === 0 ? true : null), 6000);
  if (!sent.r && !sent.cancelled) {
    // Enter لم يُرسل (تغيّر في واجهة واتساب): زر الإرسال نفسه
    await waWin.webContents.executeJavaScript(CLICK_SEND, true).catch(() => false);
    sent = await until(s => (s.text === 0 ? true : null), 8000);
  }
  if (sent.cancelled) return { status: 'stopped' };
  if (!sent.r) return { status: 'failed', note: 'لم تُرسل الرسالة' };
  // حتى تغادر الساعة (الرسالة وصلت إلى خوادم واتساب)
  const out = await until(s => (!s.pending ? (s.failed ? 'fail' : 'ok') : null), 45000);
  if (out.r === 'fail') return { status: 'failed', note: 'لم تُرسل الرسالة (خطأ في واتساب)' };
  return { status: 'sent', note: out.timeout ? 'في انتظار الإرسال' : '' };
}

function register(getMainWin) {
  ipcMain.handle('itq:wa-open', async () => { ensureWin(true); return true; });
  ipcMain.handle('itq:wa-state', async () => {
    if (!waWin) return { open: false };
    const s = await probe();
    return { open: true, logged: !!s?.logged, qr: !!s?.qr };
  });
  ipcMain.handle('itq:wa-send', async (_e, job) => {
    if (busy) return { status: 'busy' };
    busy = true; cancel = false;
    try { return await sendOne(job || {}); }
    catch (e) { return { status: 'failed', note: String(e?.message || e).slice(0, 120) }; }
    finally { busy = false; }
  });
  ipcMain.handle('itq:wa-stop', async () => { cancel = true; return true; });
  // إغلاق البرنامج يغلق نافذة واتساب معه
  const mw = getMainWin(); if (mw) mw.on('closed', () => { if (waWin && !waWin.isDestroyed()) waWin.destroy(); });
}

module.exports = { register, sendOne };
