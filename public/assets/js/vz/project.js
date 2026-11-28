// مشاريع استوديو Viz: كل مشروع لوحة عُقد (مصدر ← نتيجة ← فيديو ...) تُحفظ على جهاز المستخدم فور كل خطوة،
// فلا يضيع شيء إذا توقف نموذج أو أُغلق البرنامج، ويمكن تصدير المشروع ملفًا (.itqviz) وفتحه لاحقًا.
import { libs } from '../ui.js';

const DB = 'itq-vz', V = 1;
let dbp = null;
function db() {
  if (!dbp) dbp = new Promise((res, rej) => {
    const r = indexedDB.open(DB, V);
    r.onupgradeneeded = () => { const d = r.result; if (!d.objectStoreNames.contains('projects')) d.createObjectStore('projects', { keyPath: 'id' }); if (!d.objectStoreNames.contains('media')) d.createObjectStore('media'); };
    r.onsuccess = () => res(r.result); r.onerror = () => rej(r.error);
  });
  return dbp;
}
const tx = async (store, mode, fn) => { const d = await db(); return new Promise((res, rej) => { const t = d.transaction(store, mode), s = t.objectStore(store); const out = fn(s); t.oncomplete = () => res(out?.result ?? out); t.onerror = () => rej(t.error); }); };
const uid = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 8);

export async function listProjects() { const all = await tx('projects', 'readonly', s => s.getAll()); return (all || []).sort((a, b) => b.updated - a.updated); }
export async function getProject(id) { return tx('projects', 'readonly', s => s.get(id)); }
export async function saveProject(p) { p.updated = Date.now(); await tx('projects', 'readwrite', s => s.put(structuredClone(p))); return p; }
export async function newProject(name) { return saveProject({ id: uid(), name: name || 'مشروع جديد', created: Date.now(), updated: Date.now(), nodes: [] }); }
export async function deleteProject(p) { await tx('media', 'readwrite', s => { for (const n of p.nodes) for (const k of mediaKeys(n)) s.delete(k); }); await tx('projects', 'readwrite', s => s.delete(p.id)); }
export async function putMedia(blob) { const k = uid(); await tx('media', 'readwrite', s => s.put(blob, k)); return k; }
export async function getMedia(k) { return k ? tx('media', 'readonly', s => s.get(k)) : null; }
export async function delMedia(k) { if (k) await tx('media', 'readwrite', s => s.delete(k)); }
const mediaKeys = (n) => [n.media, n.thumb, n.mask, ...(n.inputs?.refs || []), n.inputs?.end, n.inputs?.video].filter(Boolean);

// عقدة جديدة: kind = source | image | video | 3d | text
export function addNode(p, node) { const n = { id: uid(), t: Date.now(), status: 'ok', ...node }; p.nodes.push(n); return n; }
export const nodeOf = (p, id) => p.nodes.find(n => n.id === id);
export const children = (p, id) => p.nodes.filter(n => n.parent === id);
export async function removeNode(p, id) {
  const kill = new Set([id]); let grew = true;
  while (grew) { grew = false; for (const n of p.nodes) if (n.parent && kill.has(n.parent) && !kill.has(n.id)) { kill.add(n.id); grew = true; } }
  for (const n of p.nodes.filter(n => kill.has(n.id))) for (const k of mediaKeys(n)) await delMedia(k);
  p.nodes = p.nodes.filter(n => !kill.has(n.id));
}

// صورة مصغرة سريعة للعرض في اللوحة
export async function thumbOf(blob, max = 420) {
  try {
    if (blob.type.startsWith('video/')) return await videoThumb(blob, max);
    const bmp = await createImageBitmap(blob), k = Math.min(1, max / Math.max(bmp.width, bmp.height));
    const c = document.createElement('canvas'); c.width = Math.round(bmp.width * k); c.height = Math.round(bmp.height * k); c.getContext('2d').drawImage(bmp, 0, 0, c.width, c.height);
    return { blob: await new Promise(r => c.toBlob(r, 'image/jpeg', 0.85)), w: bmp.width, h: bmp.height };
  } catch { return null; }
}
function videoThumb(blob, max) {
  return new Promise((res) => {
    const v = document.createElement('video'), u = URL.createObjectURL(blob); v.muted = true; v.src = u; v.preload = 'auto';
    v.onloadeddata = () => { v.currentTime = Math.min(0.5, (v.duration || 1) / 3); };
    v.onseeked = () => { const k = Math.min(1, max / Math.max(v.videoWidth, v.videoHeight)); const c = document.createElement('canvas'); c.width = Math.round(v.videoWidth * k); c.height = Math.round(v.videoHeight * k); c.getContext('2d').drawImage(v, 0, 0, c.width, c.height); c.toBlob(b => { URL.revokeObjectURL(u); res({ blob: b, w: v.videoWidth, h: v.videoHeight, dur: v.duration }); }, 'image/jpeg', 0.85); };
    v.onerror = () => { URL.revokeObjectURL(u); res(null); };
  });
}

/* ---------------- تصدير واستيراد ملف المشروع ---------------- */
export async function exportProject(p) {
  const JSZip = await libs.jszip(), z = new JSZip();
  z.file('project.json', JSON.stringify({ format: 'itqan-viz', version: 1, project: p }, null, 1));
  for (const n of p.nodes) for (const k of mediaKeys(n)) { const b = await getMedia(k); if (b) z.file('media/' + k, b); }
  return z.generateAsync({ type: 'blob', compression: 'STORE' });
}
export async function importProject(file) {
  const JSZip = await libs.jszip(), z = await JSZip.loadAsync(file);
  const meta = JSON.parse(await z.file('project.json').async('string'));
  if (meta.format !== 'itqan-viz') throw new Error('هذا الملف ليس مشروع Viz.');
  const p = meta.project, map = {};
  for (const name of Object.keys(z.files)) if (name.startsWith('media/') && !z.files[name].dir) { const old = name.slice(6); map[old] = await putMedia(await z.files[name].async('blob')); }
  const fix = (k) => (k && map[k]) || k;
  for (const n of p.nodes) { n.media = fix(n.media); n.thumb = fix(n.thumb); n.mask = fix(n.mask); if (n.inputs) { n.inputs.refs = (n.inputs.refs || []).map(fix); n.inputs.end = fix(n.inputs.end); n.inputs.video = fix(n.inputs.video); } }
  p.id = uid(); p.name = p.name + ' (مستورد)';
  return saveProject(p);
}
