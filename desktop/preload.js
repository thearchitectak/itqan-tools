// الجسر بين صفحات الأدوات والبرنامج: حفظ الملفات في مجلد التنزيلات وفتحها، وإعدادات البرنامج.
const { contextBridge, ipcRenderer } = require('electron');
const progress = new Set();
const inbox = new Set();
ipcRenderer.on('itq:inbox', (_e, n) => inbox.forEach(fn => { try { fn(n); } catch { } }));
ipcRenderer.on('itq:progress', (_e, p) => progress.forEach(fn => { try { fn(p); } catch { } }));
const buf = async (d) => (d instanceof Blob ? await d.arrayBuffer() : d instanceof ArrayBuffer ? d : d.buffer ? d.buffer.slice(d.byteOffset, d.byteOffset + d.byteLength) : new TextEncoder().encode(String(d)).buffer);
contextBridge.exposeInMainWorld('itqDesktop', {
  info: () => ipcRenderer.invoke('itq:info'),
  settings: () => ipcRenderer.invoke('itq:settings'),
  setSettings: (s) => ipcRenderer.invoke('itq:set-settings', s),
  chooseFolder: () => ipcRenderer.invoke('itq:choose-folder'),
  save: async (name, data, sub) => ipcRenderer.invoke('itq:save', { name, data: await buf(data), sub }),
  saveTree: async (sub, files) => ipcRenderer.invoke('itq:save-tree', { sub, files: await Promise.all(files.map(async ([p, d]) => [p, await buf(d)])) }),
  downloadUrl: (url, name, onProgress) => { const fn = (p) => p.url === url && onProgress?.(p); progress.add(fn); return ipcRenderer.invoke('itq:download-url', { url, name }).finally(() => progress.delete(fn)); },
  open: (p) => ipcRenderer.invoke('itq:open', p),
  show: (p) => ipcRenderer.invoke('itq:show', p),
  openDownloads: () => ipcRenderer.invoke('itq:open-downloads'),
  // صور قادمة من 3ds Max («أرسل اللقطة إلى Viz»)
  onInbox: (fn) => { inbox.add(fn); return () => inbox.delete(fn); },
  takeInbox: () => ipcRenderer.invoke('itq:take-inbox'),
  // مُرسِل رسائل واتساب: نافذة واتساب ويب داخل البرنامج والإرسال التلقائي رسالةً رسالة
  wa: {
    open: () => ipcRenderer.invoke('itq:wa-open'),
    state: () => ipcRenderer.invoke('itq:wa-state'),
    send: (job) => ipcRenderer.invoke('itq:wa-send', job),
    stop: () => ipcRenderer.invoke('itq:wa-stop'),
  },
});
