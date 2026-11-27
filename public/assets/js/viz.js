// استوديو الإظهار بالذكاء الاصطناعي (Viz): تحسين الواقعية، من الاسكتش إلى الريندر، تغيير الوقت والجو،
// تعديل جزء محدد بقناع، وصف حر، وتكبير الدقة. التوليد على الخادم (Gemini) ويتحقق من كود الاشتراك في كل طلب.
import { h, ico, toast, select, dropzone, download, trackUse } from './ui.js';
import { licenseToken } from './license.js';
import { analysisCanvas, regionGrow } from './render/match.js';

const MODES = [
  ['realism', 'تحسين الواقعية', 'sparkles', 'يحوّل الريندر إلى صورة فوتوغرافية واقعية مع الحفاظ على التصميم والمنظور والخامات.'],
  ['sketch', 'من اسكتش إلى ريندر', 'pencil', 'يحوّل الاسكتش أو الموديل الخام (Clay/White model) إلى ريندر واقعي بنفس الخطوط والتكوين.'],
  ['atmos', 'الوقت والجو', 'sun', 'يغيّر وقت اللقطة والطقس والإضاءة فقط، دون أي تغيير في التصميم.'],
  ['edit', 'تعديل جزء محدد', 'brush', 'حدّد جزءًا من الصورة بالفرشاة أو بالنقر، واكتب التعديل المطلوب، فيتغير هذا الجزء وحده.'],
  ['custom', 'وصف حر', 'message-square', 'اكتب أي تعديل تريده على الصورة بلغتك.'],
  ['upscale', 'توضيح وتكبير', 'scan', 'يعيد رسم الصورة بدقة أعلى وتفاصيل أوضح دون تغيير محتواها.'],
];
const ATMOS = [['day', 'نهار مشمس'], ['morning', 'صباح باكر'], ['sunset', 'غروب ذهبي'], ['bluehour', 'الساعة الزرقاء'], ['night', 'ليل بإضاءة صناعية'], ['overcast', 'غائم'], ['rain', 'ممطر'], ['snow', 'ثلجي'], ['fog', 'ضبابي']];
// أوصاف جاهزة لكل وضع: [النص العربي الظاهر، الوصف المرسل]
const PRESETS = {
  realism: [
    ['داخلي فاخر بإضاءة نهارية ناعمة', 'luxury interior, soft natural daylight from windows, warm accent lights, high-end editorial interior photography'],
    ['خارجي واجهة بسماء صافية', 'exterior facade photography, clear sky, crisp sunlight, realistic landscaping and reflections in glass'],
    ['أجواء دافئة مسائية', 'warm cozy evening mood, interior lamps on, gentle warm color grading'],
    ['أسلوب مجلة معمارية', 'architectural magazine style, balanced exposure, neutral color grading, ultra sharp details'],
    ['إضافة نباتات وتفاصيل حياة', 'add subtle realistic life details: a few plants, books and decor items where natural, without changing the design'],
  ],
  sketch: [
    ['داخلي حديث بألوان محايدة', 'modern interior, neutral palette, oak wood, white plaster walls, light stone floor, soft daylight'],
    ['داخلي كلاسيكي فاخر', 'luxury classic interior, marble, gold accents, crown moldings, warm lighting'],
    ['فيلا حديثة نهارًا', 'modern villa exterior, white render, wood cladding, large glass, landscaped garden, sunny day'],
    ['مبنى تجاري زجاجي', 'contemporary commercial building, glass curtain wall, aluminium fins, urban context, daytime'],
    ['أسلوب نجدي / تراثي', 'traditional Najdi Saudi architecture style, earthy mud-plaster walls, triangular openings, warm sunlight'],
  ],
  edit: [
    ['تغيير قماش الكنبة إلى مخمل أخضر', 'change the upholstery to deep green velvet'],
    ['تغيير الأرضية إلى رخام أبيض', 'change the floor material to polished white Carrara marble with subtle grey veins'],
    ['تغيير الجدار إلى خشب طولي', 'change this wall to vertical natural oak wood slats'],
    ['إضافة نباتات في هذا المكان', 'add realistic indoor plants in this area'],
    ['حذف العنصر وإكمال الخلفية', 'remove the object in this area and realistically fill the background'],
    ['إضافة أشخاص بشكل طبيعي', 'add a few naturally posed people appropriate to the space'],
  ],
  custom: [
    ['تحويل إلى رسم مائي معماري', 'turn it into an elegant architectural watercolor illustration'],
    ['أسلوب رسم بالقلم الرصاص', 'turn it into a detailed architectural pencil sketch'],
    ['إضافة سيارات وحركة في الشارع', 'add realistic cars and pedestrians in the street'],
  ],
};
const RATIOS = [['1:1', 1], ['3:2', 1.5], ['2:3', 2 / 3], ['3:4', 0.75], ['4:3', 4 / 3], ['4:5', 0.8], ['5:4', 1.25], ['9:16', 9 / 16], ['16:9', 16 / 9], ['21:9', 21 / 9]];
const units = (n) => n === 1 ? 'وحدة واحدة' : n === 2 ? 'وحدتان' : n >= 3 && n <= 10 ? `${n} وحدات` : `${n} وحدة`;
const nearestRatio = (w, h) => RATIOS.reduce((b, r) => Math.abs(Math.log(r[1] / (w / h))) < Math.abs(Math.log(b[1] / (w / h))) ? r : b)[0];

const toCanvas = (src, max = 4096) => {
  const w = src.naturalWidth || src.width, hh = src.naturalHeight || src.height, k = Math.min(1, max / Math.max(w, hh));
  const c = document.createElement('canvas'); c.width = Math.round(w * k); c.height = Math.round(hh * k);
  const x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(src, 0, 0, c.width, c.height); return c;
};
const payload = (c, max = 2048, type = 'image/jpeg', q = 0.92) => { const s = toCanvas(c, max), u = s.toDataURL(type, q); return { mime: type, data: u.slice(u.indexOf(',') + 1) }; };
const loadImg = (src) => new Promise((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = rej; i.src = src; });

/* ---------- السجل على الجهاز (آخر 24 نتيجة) ---------- */
const DB = 'itq-viz';
const idb = () => new Promise((res) => { try { const r = indexedDB.open(DB, 1); r.onupgradeneeded = () => r.result.createObjectStore('h', { keyPath: 'id' }); r.onsuccess = () => res(r.result); r.onerror = () => res(null); } catch { res(null); } });
async function histAll() { const d = await idb(); if (!d) return []; return new Promise(res => { const t = d.transaction('h').objectStore('h').getAll(); t.onsuccess = () => res((t.result || []).sort((a, b) => b.id - a.id)); t.onerror = () => res([]); }); }
async function histPut(it) { const d = await idb(); if (!d) return; const all = await histAll(); const tx = d.transaction('h', 'readwrite'), st = tx.objectStore('h'); st.put(it); all.slice(23).forEach(x => st.delete(x.id)); }
async function histDel(id) { const d = await idb(); if (d) d.transaction('h', 'readwrite').objectStore('h').delete(id); }

export function renderViz(body) {
  let base = null, result = null, mode = 'realism', atmos = 'sunset', ref = null, A = null, cfgV = null;
  const MY = 'itq-viz-presets';
  const myPresets = () => { try { return JSON.parse(localStorage.getItem(MY) || '[]'); } catch { return []; } };

  /* ---------- المعاينة: صورة + قناع + مقارنة ---------- */
  const view = document.createElement('canvas'), maskC = document.createElement('canvas'), stage = h('div', { class: 'vz-stage' }, view, maskC);
  const cmpRange = h('input', { type: 'range', min: 0, max: 100, value: 50, class: 'vz-cmp hidden', 'aria-label': 'مقارنة قبل وبعد' });
  const viewMode = h('div', { class: 'seg vz-viewseg hidden' });
  let showing = 'result';
  const setView = (v) => { showing = v; [...viewMode.children].forEach(b => b.classList.toggle('on', b.dataset.v === v)); cmpRange.classList.toggle('hidden', v !== 'compare'); paint(); };
  for (const [v, t] of [['before', 'قبل'], ['compare', 'مقارنة'], ['result', 'بعد']]) viewMode.append(h('button', { type: 'button', 'data-v': v, onclick: () => setView(v) }, t));
  cmpRange.oninput = () => paint();
  function paint() {
    if (!base) return;
    const W = base.width, H = base.height; if (view.width !== W || view.height !== H) { view.width = W; view.height = H; }
    const x = view.getContext('2d');
    if (!result || showing === 'before') x.drawImage(base, 0, 0);
    else if (showing === 'result') x.drawImage(result, 0, 0, W, H);
    else { const cut = W * cmpRange.value / 100; x.drawImage(base, 0, 0); x.save(); x.beginPath(); x.rect(cut, 0, W - cut, H); x.clip(); x.drawImage(result, 0, 0, W, H); x.restore(); x.fillStyle = '#fff'; x.fillRect(cut - 2, 0, 4, H); }
    maskC.classList.toggle('hidden', mode !== 'edit');
  }

  /* ---------- رسم القناع ---------- */
  const brush = h('input', { type: 'range', min: 5, max: 200, value: 40 });
  const tool = { v: 'brush' };
  const toolSeg = h('div', { class: 'seg' }, [['brush', 'فرشاة'], ['erase', 'ممحاة'], ['smart', 'نقرة ذكية']].map(([v, t]) => h('button', { type: 'button', class: v === 'brush' ? 'on' : '', onclick: (e) => { tool.v = v; [...e.currentTarget.parentNode.children].forEach(b => b.classList.remove('on')); e.currentTarget.classList.add('on'); } }, t)));
  const clearMask = h('button', { class: 'btn light sm', type: 'button', onclick: () => { maskC.getContext('2d').clearRect(0, 0, maskC.width, maskC.height); } }, ico('trash-2', 14), 'مسح التحديد');
  const maskTools = h('div', { class: 'vz-masktools hidden' }, toolSeg, h('label', { class: 'field' }, h('span', {}, 'حجم الفرشاة'), brush), clearMask,
    h('p', { class: 'muted' }, 'لوّن الجزء المراد تعديله باللون الوردي. «النقرة الذكية» تحدد سطحًا كاملًا (جدار، كنبة، أرضية) بنقرة واحدة.'));
  let drawing = false, last = null;
  const mpos = (e) => { const r = maskC.getBoundingClientRect(); return [(e.clientX - r.left) * maskC.width / r.width, (e.clientY - r.top) * maskC.height / r.height]; };
  const stroke = (a, b) => { const x = maskC.getContext('2d'); x.globalCompositeOperation = tool.v === 'erase' ? 'destination-out' : 'source-over'; x.strokeStyle = 'rgba(236,72,153,.55)'; x.lineCap = x.lineJoin = 'round'; x.lineWidth = +brush.value * maskC.width / 1000; x.beginPath(); x.moveTo(...a); x.lineTo(...b); x.stroke(); x.globalCompositeOperation = 'source-over'; };
  maskC.onpointerdown = (e) => {
    if (mode !== 'edit' || !base) return;
    const p = mpos(e);
    if (tool.v === 'smart') {
      A = A || analysisCanvas(base, 480);
      const sel = regionGrow(A, Math.min(A.w - 1, Math.round(p[0] * A.k)), Math.min(A.h - 1, Math.round(p[1] * A.k)), 14);
      const t = document.createElement('canvas'); t.width = A.w; t.height = A.h; const tx = t.getContext('2d'), im = tx.createImageData(A.w, A.h);
      for (let i = 0; i < sel.mask.length; i++) if (sel.mask[i]) { im.data[i * 4] = 236; im.data[i * 4 + 1] = 72; im.data[i * 4 + 2] = 153; im.data[i * 4 + 3] = 140; }
      tx.putImageData(im, 0, 0); const x = maskC.getContext('2d'); x.imageSmoothingEnabled = true; x.drawImage(t, 0, 0, maskC.width, maskC.height); return;
    }
    drawing = true; last = p; stroke(p, p); maskC.setPointerCapture(e.pointerId);
  };
  maskC.onpointermove = (e) => { if (!drawing) return; const p = mpos(e); stroke(last, p); last = p; };
  maskC.onpointerup = () => { drawing = false; };
  const hasMask = () => { const d = maskC.getContext('2d').getImageData(0, 0, maskC.width, maskC.height).data; for (let i = 3; i < d.length; i += 64) if (d[i] > 10) return true; return false; };
  // قناع ثنائي من التحديد: أبيض معتم = محدد. solidBg: خلفية سوداء معتمة (للإرسال) أو شفافة (للدمج)
  function solidMask(W, H, solidBg) {
    const c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d');
    x.drawImage(maskC, 0, 0, W, H); const im = x.getImageData(0, 0, W, H), d = im.data;
    for (let i = 0; i < d.length; i += 4) { const on = d[i + 3] > 10; d[i] = d[i + 1] = d[i + 2] = on ? 255 : 0; d[i + 3] = on || solidBg ? 255 : 0; }
    x.putImageData(im, 0, 0); return c;
  }
  const maskPayload = () => { const k = Math.min(1, 2048 / Math.max(maskC.width, maskC.height)); return payload(solidMask(Math.round(maskC.width * k), Math.round(maskC.height * k), true), 2048, 'image/png'); };
  // دمج نتيجة التعديل داخل القناع فقط، بحواف ناعمة، فيبقى خارج التحديد مطابقًا للأصل تمامًا
  function composite(res) {
    const W = base.width, H = base.height, c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d');
    const m = document.createElement('canvas'); m.width = W; m.height = H; const mx = m.getContext('2d');
    mx.filter = `blur(${Math.max(2, Math.round(W / 300))}px)`; mx.drawImage(solidMask(W, H, false), 0, 0);
    const r = document.createElement('canvas'); r.width = W; r.height = H; const rx = r.getContext('2d'); rx.drawImage(res, 0, 0, W, H);
    rx.globalCompositeOperation = 'destination-in'; rx.drawImage(m, 0, 0);
    x.drawImage(base, 0, 0); x.drawImage(r, 0, 0); return c;
  }

  /* ---------- لوحة التحكم ---------- */
  const modeBox = h('div', { class: 'vz-modes' });
  const modeNote = h('p', { class: 'muted' });
  const atmosBox = h('div', { class: 'rs-chips hidden' }, ATMOS.map(([v, t]) => h('button', { type: 'button', class: v === atmos ? 'on' : '', onclick: (e) => { atmos = v; [...atmosBox.children].forEach(b => b.classList.remove('on')); e.currentTarget.classList.add('on'); } }, t)));
  const prompt = h('textarea', { class: 'input', rows: 3, placeholder: 'اكتب ما تريده بأي لغة… (اختياري في أغلب الأوضاع)' });
  const presetSel = h('select', { class: 'input' });
  const fillPresets = () => {
    presetSel.innerHTML = ''; presetSel.append(h('option', { value: '' }, 'أوصاف جاهزة…'));
    for (const [t, v] of PRESETS[mode] || []) presetSel.append(h('option', { value: v }, t));
    const mine = myPresets(); if (mine.length) { const g = h('optgroup', { label: 'أوصافي المحفوظة' }); mine.forEach(p => g.append(h('option', { value: p.text }, p.name))); presetSel.append(g); }
  };
  presetSel.onchange = () => { if (presetSel.value) { prompt.value = prompt.value.trim() ? prompt.value.trim() + '، ' + presetSel.value : presetSel.value; presetSel.value = ''; } };
  const savePreset = h('button', { class: 'btn light sm', type: 'button', title: 'حفظ الوصف الحالي' }, ico('save', 14), 'حفظ وصفي');
  savePreset.onclick = () => { const t = prompt.value.trim(); if (!t) return toast('اكتب الوصف أولًا.', true); const n = window.prompt('اسم الوصف:', t.slice(0, 30)); if (!n) return; const a = myPresets().filter(p => p.name !== n); a.unshift({ name: n, text: t }); localStorage.setItem(MY, JSON.stringify(a.slice(0, 40))); fillPresets(); toast('حُفظ الوصف في «أوصافي».'); };
  const delPreset = h('button', { class: 'btn light sm', type: 'button' }, 'إدارة أوصافي');
  delPreset.onclick = () => { const a = myPresets(); if (!a.length) return toast('لا توجد أوصاف محفوظة.'); const n = window.prompt('اكتب اسم الوصف المراد حذفه:\n' + a.map(p => '• ' + p.name).join('\n')); if (!n) return; localStorage.setItem(MY, JSON.stringify(a.filter(p => p.name !== n.trim()))); fillPresets(); };
  const refBox = h('div', { class: 'vz-ref' });
  const refDz = dropzone({ accept: 'image/*', label: 'صورة مرجعية (اختيارية)', hint: 'لخامة أو أسلوب أو أجواء تريد محاكاتها', onFiles: async ([f]) => { try { ref = toCanvas(await loadImg(URL.createObjectURL(f)), 1536); refBox.innerHTML = ''; refBox.append(h('img', { src: ref.toDataURL('image/jpeg', 0.8), alt: '' }), h('button', { class: 'btn light sm', type: 'button', onclick: () => { ref = null; refBox.innerHTML = ''; } }, 'إزالة')); } catch { toast('تعذّر فتح الصورة.', true); } } });
  const engSel = h('select', { class: 'input' }), sizeSel = h('select', { class: 'input' });
  const quota = h('p', { class: 'muted vz-quota' });
  const go = h('button', { class: 'btn block vz-go', type: 'button', disabled: true }, ico('wand-sparkles', 18), 'توليد');
  const status = h('p', { class: 'muted', role: 'status' });
  const outActions = h('div', { class: 'vz-out hidden' });

  function setMode(m) {
    mode = m; const M = MODES.find(x => x[0] === m);
    [...modeBox.children].forEach(b => b.classList.toggle('on', b.dataset.m === m));
    modeNote.textContent = M[3];
    atmosBox.classList.toggle('hidden', m !== 'atmos');
    maskTools.classList.toggle('hidden', m !== 'edit');
    prompt.placeholder = m === 'edit' ? 'اكتب التعديل المطلوب للجزء المحدد، مثل: غيّر الكنبة إلى جلد بني' : m === 'upscale' ? 'لا يحتاج وصفًا' : 'اكتب ما تريده بأي لغة… (اختياري)';
    fillPresets(); paint();
  }
  MODES.forEach(([id, t, icn]) => modeBox.append(h('button', { type: 'button', 'data-m': id, onclick: () => setMode(id) }, ico(icn, 16), t)));

  async function loadCfg() {
    try {
      const r = await fetch('/api/viz?token=' + encodeURIComponent(licenseToken()), { cache: 'no-store' }); cfgV = await r.json();
      engSel.innerHTML = ''; (cfgV.engines || []).forEach(e => engSel.append(h('option', { value: e.id, selected: e.id === cfgV.defaultEngine }, `${e.label} — ${units(e.cost)}`)));
      sizeSel.innerHTML = ''; ['1K', '2K', '4K'].slice(0, ['1K', '2K', '4K'].indexOf(cfgV.maxSize || '4K') + 1).forEach(s => sizeSel.append(h('option', { value: s, selected: s === '2K' }, s + (cfgV.sizeCost?.[s] ? ` (+${units(cfgV.sizeCost[s])})` : ''))));
      paintQuota();
    } catch { quota.textContent = 'تعذّر الاتصال بالخادم.'; }
  }
  const paintQuota = () => { if (!cfgV) return; quota.textContent = cfgV.limit ? `الاستخدام اليوم: ${cfgV.used} من ${cfgV.limit} — المتبقي ${units(Math.max(0, cfgV.limit - cfgV.used))}` : ''; };

  /* ---------- التوليد ---------- */
  go.onclick = async () => {
    if (!base) return;
    if (mode === 'edit' && !hasMask()) return toast('حدّد الجزء المراد تعديله بالفرشاة أو بالنقرة الذكية أولًا.', true);
    if (mode === 'edit' && !prompt.value.trim()) return toast('اكتب التعديل المطلوب للجزء المحدد.', true);
    go.disabled = true; status.textContent = 'جارٍ التوليد… قد يستغرق من 10 إلى 60 ثانية.'; status.className = 'muted vz-busy';
    try {
      const src = result && keepIterate.checked ? result : base;
      const body = { mode, prompt: prompt.value.trim(), atmos, engine: engSel.value, size: sizeSel.value, aspect: nearestRatio(base.width, base.height), image: payload(src, 2048), token: licenseToken() };
      if (mode === 'edit') body.mask = maskPayload();
      if (ref && mode !== 'upscale') body.ref = payload(ref, 1024);
      const r = await fetch('/api/viz', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
      const d = await r.json().catch(() => ({}));
      if (!r.ok) { if (d.used != null && cfgV) { cfgV.used = d.used; paintQuota(); } throw new Error(d.error || 'تعذّر التوليد.'); }
      let img = toCanvas(await loadImg(`data:${d.image.mime};base64,${d.image.data}`));
      if (mode === 'edit') img = composite(img);
      result = img; if (cfgV) { cfgV.used = d.used; cfgV.limit = d.limit; paintQuota(); }
      status.textContent = `اكتمل التوليد (${units(d.cost)}). قارن النتيجة بالأصل، أو استخدمها أساسًا لتعديل آخر.`; status.className = 'ok-t';
      viewMode.classList.remove('hidden'); setView('compare'); outActions.classList.remove('hidden');
      trackUse('viz');
      const thumb = toCanvas(result, 360).toDataURL('image/jpeg', 0.8), blob = await new Promise(res => result.toBlob(res, 'image/jpeg', 0.95));
      await histPut({ id: Date.now(), mode, prompt: body.prompt, thumb, blob }); drawHist();
    } catch (e) { status.textContent = e.message; status.className = 'no-t'; }
    go.disabled = false;
  };
  const keepIterate = h('input', { type: 'checkbox' });
  const dl = (fmt) => { if (!result) return; result.toBlob(b => download(b, `ITQAN_Viz_${Date.now()}.${fmt === 'png' ? 'png' : 'jpg'}`), fmt === 'png' ? 'image/png' : 'image/jpeg', 0.95); };
  const useAsBase = h('button', { class: 'btn light sm', type: 'button', onclick: () => { if (!result) return; base = result; result = null; A = null; maskC.width = base.width; maskC.height = base.height; viewMode.classList.add('hidden'); setView('result'); toast('أصبحت النتيجة هي الصورة الأساسية.'); } }, ico('refresh-cw', 14), 'اعتمادها صورة أساسية');
  const upLocal = h('button', { class: 'btn light sm', type: 'button' }, ico('maximize-2', 14), 'تكبير ×2 على جهازي (مجاني)');
  upLocal.onclick = async () => {
    if (!result) return; upLocal.disabled = true;
    try { const { enhanceLocal } = await import('./render/enhance.js'); result = await enhanceLocal(result, Math.min(8192, Math.max(result.width, result.height) * 2), { sharpen: 0.5, clarity: 0.1 }); toast(`أصبحت الدقة ${result.width}×${result.height}.`); paint(); }
    catch (e) { toast(e.message, true); }
    upLocal.disabled = false;
  };
  outActions.append(h('button', { class: 'btn sm', type: 'button', onclick: () => dl('jpg') }, ico('download', 14), 'تنزيل JPG'), h('button', { class: 'btn light sm', type: 'button', onclick: () => dl('png') }, 'PNG'), useAsBase, upLocal);

  /* ---------- السجل ---------- */
  const histBox = h('div', { class: 'vz-hist' });
  async function drawHist() {
    const all = await histAll(); histBox.innerHTML = '';
    if (!all.length) { histBox.append(h('p', { class: 'muted' }, 'تظهر هنا نتائجك السابقة (تُحفظ على جهازك فقط).')); return; }
    all.forEach(it => {
      const fig = h('figure', { title: it.prompt || '' }, h('img', { src: it.thumb, alt: '' }), h('figcaption', {}, (MODES.find(m => m[0] === it.mode) || [])[1] || ''));
      fig.onclick = async () => { const c = toCanvas(await loadImg(URL.createObjectURL(it.blob))); if (!base) { base = c; maskC.width = c.width; maskC.height = c.height; go.disabled = false; stageWrap.classList.remove('hidden'); } result = c; viewMode.classList.remove('hidden'); outActions.classList.remove('hidden'); setView('result'); };
      const del = h('button', { class: 'icon-btn', type: 'button', title: 'حذف', onclick: async (e) => { e.stopPropagation(); await histDel(it.id); drawHist(); } }, ico('x', 14));
      fig.append(del); histBox.append(fig);
    });
  }

  /* ---------- رفع الصورة ---------- */
  const stageWrap = h('div', { class: 'vz-viewer hidden' }, viewMode, stage, cmpRange);
  const dz = dropzone({ accept: 'image/*', label: 'اختر صورة الريندر أو الاسكتش', hint: 'JPG أو PNG — لقطة ريندر، أو صورة شاشة من ماكس، أو اسكتش', onFiles: async ([f]) => {
    try {
      base = toCanvas(await loadImg(URL.createObjectURL(f)), 4096); result = null; A = null;
      maskC.width = base.width; maskC.height = base.height; maskC.getContext('2d').clearRect(0, 0, base.width, base.height);
      stageWrap.classList.remove('hidden'); viewMode.classList.add('hidden'); outActions.classList.add('hidden'); setView('result'); go.disabled = false; status.textContent = '';
    } catch { toast('تعذّر فتح الصورة.', true); }
  } });

  body.append(h('div', { class: 'vz' },
    h('div', { class: 'vz-main' }, dz, stageWrap, outActions, h('h3', {}, ico('history', 18), ' السجل'), histBox),
    h('div', { class: 'vz-side panel' },
      h('h3', { style: { marginTop: 0 } }, 'ماذا تريد أن تفعل؟'), modeBox, modeNote, atmosBox, maskTools,
      h('label', { class: 'field' }, h('span', {}, 'الوصف'), prompt), h('div', { class: 'row', style: { gap: '6px', flexWrap: 'wrap' } }, presetSel, savePreset, delPreset),
      refDz, refBox,
      h('div', { class: 'opts' }, h('label', { class: 'field' }, h('span', {}, 'المحرك'), engSel), h('label', { class: 'field' }, h('span', {}, 'الدقة'), sizeSel)),
      h('label', { class: 'check' }, keepIterate, 'البناء على آخر نتيجة بدل الصورة الأصلية'),
      go, status, quota,
      h('p', { class: 'muted', style: { fontSize: '12px' } }, 'تُرسل الصورة إلى Gemini لتوليد النتيجة فقط ولا تُحفظ لدينا. الصور المولّدة تحمل علامة SynthID غير مرئية من Google.'))));
  setMode('realism'); loadCfg(); drawHist();
}
