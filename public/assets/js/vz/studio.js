// استوديو الإظهار Viz (الإصدار الثاني): مشاريع بلوحة عُقد، نماذج متعددة بحسابات المستخدمين، مكتبة برومبتات ضخمة
// بثلاثة مستويات إبداع، وثلاث طرق للبرومبت (المكتبة / الذكاء الاصطناعي / برومبتك مع اقتراح تحسين)، و«تابع بـ» عند توقف أي نموذج.
import { h, ico, toast, download, trackUse } from '../ui.js';
import { CONFIG } from '../app.js';
import * as P from './providers.js';
import * as L from './prompts.js';
import * as S from './project.js';
import * as V from './video.js';
import * as X from './extras.js';

const SETK = 'itq-vz-settings';
const settings = () => { try { return { level: 'balanced', autosave: true, startup: true, private: false, ...JSON.parse(localStorage.getItem(SETK) || '{}') }; } catch { return { level: 'balanced', autosave: true, startup: true }; } };
const setSettings = (o) => { try { localStorage.setItem(SETK, JSON.stringify({ ...settings(), ...o })); } catch { } };
const RATIOS = [['original', 'نسبة الأصل'], ['1:1', '1:1'], ['16:9', '16:9'], ['9:16', '9:16'], ['4:3', '4:3'], ['3:4', '3:4'], ['3:2', '3:2'], ['2:3', '2:3'], ['21:9', '21:9'], ['2:1', '2:1 (بانوراما)']];
const nearest = (w, h) => { const r = w / h; let best = '1:1', d = 9; for (const x of ['1:1', '3:2', '2:3', '4:3', '3:4', '4:5', '5:4', '16:9', '9:16', '21:9']) { const [a, b] = x.split(':').map(Number), e = Math.abs(Math.log(r / (a / b))); if (e < d) { d = e; best = x; } } return best; };
const urlCache = new Map();
async function mediaUrl(k) { if (!k) return ''; if (urlCache.has(k)) return urlCache.get(k); const b = await S.getMedia(k); if (!b) return ''; const u = URL.createObjectURL(b); urlCache.set(k, u); return u; }
const modal = (title, body, { wide } = {}) => {
  const close = () => wrap.remove();
  const wrap = h('div', { class: 'vs-modal', onclick: (e) => { if (e.target === wrap) close(); } },
    h('div', { class: 'vs-dialog' + (wide ? ' wide' : '') }, h('div', { class: 'vs-dhead' }, h('b', {}, title), h('button', { type: 'button', class: 'btn ghost sm', onclick: close, 'aria-label': 'إغلاق' }, ico('x', 18))), body));
  document.body.append(wrap); return { close, wrap };
};

export async function renderViz(root) {
  trackUse('viz');
  let proj = null, sel = null, compare = false, busy = 0;
  let kind = 'image', tool = 'render', level = settings().level, pmode = 'library';
  let libPick = null, refs = [], maskBlob = null;
  let vtool = 'i2v';
  const vo = { camera: 'auto', style: 'arch', lens: 'auto', focus: 'auto', speed: 'slow', duration: 5, vres: '', aspect: '16:9', audio: false, endNode: '', endBlob: null, chain: true,
    elements: V.ELEMENTS.map(([k]) => ({ k, on: false, count: 'auto', lock: false, front: null })), shots: [{ prompt: '', camera: 'dolly-in', duration: 5 }, { prompt: '', camera: 'orbit-half', duration: 5 }] };
  const o3 = { pbr: true, faces: '', quad: false };
  const mkind = () => kind === 'video' && vtool === 'v2v' ? 'v2v' : kind;
  const curTool = () => kind === 'image' ? L.TOOL_BY[tool] : kind === 'video' ? V.VTOOL_BY[vtool] : { id: '3d', ar: 'صورة إلى موديل 3D', need: 'image' };

  /* ---------- عناصر الواجهة ---------- */
  const title = h('input', { class: 'vs-title', value: '', 'aria-label': 'اسم المشروع' });
  title.onchange = async () => { if (proj) { proj.name = title.value.trim() || 'مشروع'; await S.saveProject(proj); } };
  const canvas = h('div', { class: 'vs-canvas' }), graph = h('div', { class: 'vs-graph' }), svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  svg.classList.add('vs-wires'); graph.append(svg); canvas.append(graph);
  const empty = h('div', { class: 'vs-empty' }, ico('image', 48), h('h3', {}, 'ابدأ الإبداع'), h('p', { class: 'muted' }, 'اسحب صورة (لقطة فيوبورت، ريندر، اسكتش، مسقط) إلى هنا، أو اختر «إنشاء صورة من النص».'));
  const fileIn = h('input', { type: 'file', accept: 'image/*,video/*,.itqviz', multiple: true, class: 'hidden' });
  const addBtn = h('button', { type: 'button', class: 'btn' }, ico('upload', 16), 'إضافة صورة أو فيديو');
  addBtn.onclick = () => fileIn.click();
  empty.append(addBtn);
  canvas.append(empty);
  const preview = h('div', { class: 'vs-preview' }), cmpBtn = h('button', { type: 'button', class: 'btn ghost sm' }, 'مقارنة');
  const pvBar = h('div', { class: 'vs-pvbar' });

  // اللوحة الجانبية
  const kindTabs = h('div', { class: 'vs-tabs' });
  const toolSel = h('select', { class: 'input' }), modelSel = h('select', { class: 'input' }), modelInfo = h('div', { class: 'vs-badges' });
  const resSel = h('select', { class: 'input' }), arSel = h('select', { class: 'input' }, ...RATIOS.map(([v, t]) => h('option', { value: v }, t))), nSel = h('select', { class: 'input' }, ...[1, 2, 3, 4].map(n => h('option', { value: n }, n === 1 ? 'صورة واحدة' : n + ' صور')));
  const lvlSeg = h('div', { class: 'vs-seg' }), lvlHint = h('small', { class: 'muted' });
  const refBox = h('div', { class: 'vs-refs' }), refIn = h('input', { type: 'file', accept: 'image/*', multiple: true, class: 'hidden' });
  const maskRow = h('div', { class: 'vs-mask hidden' });
  const pSeg = h('div', { class: 'vs-seg' }), pArea = h('div', { class: 'vs-parea' });
  const make = h('button', { type: 'button', class: 'btn vs-make' }, ico('wand-sparkles', 18), 'تنفيذ');
  const note = h('p', { class: 'muted vs-note' });

  /* ---------- الحسابات والنماذج ---------- */
  const accBtn = h('button', { type: 'button', class: 'btn light sm' }, ico('key-round', 15), 'الحسابات والنماذج');
  accBtn.onclick = () => accounts();
  async function refreshModels() { await P.refreshDynamic().catch(() => { }); paintModels(); }

  function paintKinds() {
    kindTabs.innerHTML = '';
    for (const [k, t, i] of [['image', 'صورة', 'image'], ['video', 'فيديو', 'video'], ['3d', '3D', 'box']])
      kindTabs.append(h('button', { type: 'button', class: k === kind ? 'on' : '', onclick: () => { kind = k; paintAll(); } }, ico(i, 16), t));
  }
  function paintTools() {
    toolSel.innerHTML = '';
    if (kind === 'image') for (const t of L.IMAGE_TOOLS) toolSel.append(h('option', { value: t.id, selected: t.id === tool }, t.ar));
    else if (kind === 'video') for (const t of V.VIDEO_TOOLS) toolSel.append(h('option', { value: t.id, selected: t.id === vtool }, t.ar));
    else toolSel.append(h('option', { value: '3d' }, 'صورة إلى موديل ثلاثي الأبعاد'));
    toolSel.onchange = () => { if (kind === 'image') tool = toolSel.value; else if (kind === 'video') vtool = toolSel.value; libPick = null; paintAll(); };
  }
  function paintModels() {
    const list = P.allModels(mkind()), cur = settings()['model_' + mkind()] || modelSel.value;
    modelSel.innerHTML = '';
    const groups = {};
    for (const m of list) (groups[m.prov] = groups[m.prov] || []).push(m);
    for (const [prov, ms] of Object.entries(groups)) {
      const ok = P.connected(prov), g = h('optgroup', { label: P.PROVIDERS[prov]?.short + (ok ? '' : ' — غير مربوط') });
      for (const m of ms) { const u = P.usable(m); g.append(h('option', { value: m.id, disabled: !u }, '\u2068' + m.name + '\u2069' + (ok && !u ? ' — يحتاج مفتاحًا مجانيًا' : m.cost ? ' — \u2068' + m.cost + '\u2069' : ''))); }
      modelSel.append(g);
    }
    const usable = list.filter(P.usable);
    modelSel.value = usable.some(m => m.id === cur) ? cur : (usable.find(m => m.prov === 'site')?.id || usable.find(m => !m.badges?.includes('مجاني'))?.id || usable[0]?.id || '');
    paintModelOpts();
  }
  const curModel = () => P.allModels(mkind()).find(m => m.id === modelSel.value);
  modelSel.onchange = () => { setSettings({ ['model_' + mkind()]: modelSel.value }); paintModelOpts(); if (kind === 'video') paintVideo(); };
  function paintModelOpts() {
    const m = curModel(); modelInfo.innerHTML = '';
    if (!m) { modelInfo.append(h('span', { class: 'muted' }, 'لا يوجد نموذج متاح. اربط حسابًا من «الحسابات والنماذج».')); return; }
    for (const b of m.badges || []) modelInfo.append(h('em', {}, b));
    modelInfo.append(h('small', { class: 'muted' }, P.PROVIDERS[m.prov]?.short));
    if (m.prov === 'free') {
      const q = h('small', { class: 'vs-fq' }, 'جارٍ حساب رصيدك…'); modelInfo.append(q);
      P.freeQuota().then(d => {
        if (!d) { q.textContent = 'فعّل كود الاشتراك لاستخدام الرصيد المجاني'; return; }
        const n = d.images?.[m.model] ?? 0;
        q.textContent = `متبقٍ لك اليوم ≈ ${n === 0 ? 'لا شيء' : n === 1 ? 'صورة واحدة' : n === 2 ? 'صورتان' : n + (n < 11 ? ' صور' : ' صورة')} بهذا النموذج` + (d.codes > 1 ? ` (الرصيد مقسوم على ${d.codes} أكواد)` : '') + ' — يتجدد 3:00 فجرًا';
        q.className = 'vs-fq ' + (n ? 'ok-t' : 'no-t');
      });
    }
    const res = m.res || (m.prov === 'site' ? ['1K', '2K', '4K'] : null);
    resSel.innerHTML = ''; (res || ['تلقائي']).forEach(r => resSel.append(h('option', { value: res ? r : '' }, r)));
    resSel.disabled = !res;
  }

  function paintLevel() {
    lvlSeg.innerHTML = '';
    for (const [k, t, d] of L.LEVELS) lvlSeg.append(h('button', { type: 'button', class: k === level ? 'on' : '', title: d, onclick: () => { level = k; setSettings({ level }); paintLevel(); } }, t));
    lvlHint.textContent = L.LEVELS.find(x => x[0] === level)[2];
  }
  function paintRefs() {
    refBox.innerHTML = '';
    const t = L.TOOL_BY[tool], max = Math.min(curModel()?.refs ?? 3, 3);
    refs.forEach((b, i) => { const u = URL.createObjectURL(b); refBox.append(h('div', { class: 'vs-ref' }, h('img', { src: u }), h('button', { type: 'button', onclick: () => { refs.splice(i, 1); paintRefs(); }, 'aria-label': 'حذف' }, '×'))); });
    if (refs.length < max) refBox.append(h('button', { type: 'button', class: 'vs-ref add', onclick: () => refIn.click() }, ico('plus', 18), h('small', {}, t?.ref ? 'مرجع مطلوب' : 'مرجع')));
  }
  refIn.onchange = () => { for (const f of refIn.files) if (refs.length < 3) refs.push(f); refIn.value = ''; paintRefs(); };

  /* ---------- البرومبت: ثلاث طرق ---------- */
  const userTxt = h('textarea', { class: 'input', rows: 4, placeholder: 'اكتب البرومبت بأي لغة…' });
  const aiReq = h('textarea', { class: 'input', rows: 3, placeholder: 'صف ما تريده بالعربية، مثل: حوّلها لريندر نهاري لفيلا مودرن بحجر بيج وزجاج ولاندسكيب نخيل' });
  const aiOut = h('textarea', { class: 'input', rows: 5, placeholder: 'سيظهر البرومبت المكتوب هنا، ويمكنك تعديله.' });
  const aiNotes = h('ul', { class: 'vs-notes' });
  const refineChk = h('input', { type: 'checkbox', checked: true });
  function paintPrompt() {
    pSeg.innerHTML = '';
    for (const [k, t] of [['library', 'من المكتبة'], ['ai', 'يكتبه الذكاء الاصطناعي'], ['own', 'أكتبه بنفسي']]) pSeg.append(h('button', { type: 'button', class: k === pmode ? 'on' : '', onclick: () => { pmode = k; paintPrompt(); } }, t));
    pArea.innerHTML = '';
    if (pmode === 'library') {
      const pickBtn = h('button', { type: 'button', class: 'btn light' }, ico('library', 16), libPick ? 'تغيير البرومبت' : 'اختر من مكتبة البرومبتات');
      pickBtn.onclick = () => libraryPicker();
      const extra = h('textarea', { class: 'input', rows: 2, placeholder: 'إضافة اختيارية على البرومبت…' });
      extra.oninput = () => { if (libPick) libPick.extra = extra.value; };
      if (libPick) extra.value = libPick.extra || '';
      const cnt = kind === 'video' ? V.videoLibrary().filter(x => vtool === 'v2v' ? x.tool === 'v2v' : x.tool === 'i2v').length : L.libraryFor(tool).length;
      pArea.append(pickBtn, libPick ? h('div', { class: 'vs-pick' }, h('b', {}, libPick.ar), h('small', { dir: 'ltr' }, libPick.en)) : h('p', { class: 'muted' }, `${cnt} برومبت جاهز لهذه الأداة، بالمستويات الثلاثة.`), extra);
    } else if (pmode === 'ai') {
      const go = h('button', { type: 'button', class: 'btn light' }, ico('sparkles', 16), 'اكتب البرومبت');
      go.onclick = async () => {
        go.disabled = true; go.lastChild.textContent = 'جارٍ الكتابة…';
        try { const src = await inputBlob(); const d = await P.aiPrompt({ action: 'write', kind, tool: curTool()?.ar, level, request: aiReq.value, image: src }); aiOut.value = d.prompt || ''; paintNotes(d); }
        catch (e) { toast(e.message, true); }
        go.disabled = false; go.lastChild.textContent = 'اكتب البرومبت';
      };
      pArea.append(aiReq, go, aiOut, aiNotes);
    } else {
      const fromImg = h('button', { type: 'button', class: 'btn ghost sm' }, ico('scan', 14), 'استخرج برومبت من صورة');
      const fi = h('input', { type: 'file', accept: 'image/*', class: 'hidden' });
      fromImg.onclick = () => fi.click();
      fi.onchange = async () => { const f = fi.files[0]; fi.value = ''; if (!f) return; toast('جارٍ تحليل الصورة…'); try { const d = await P.aiPrompt({ action: 'describe', kind, level, image: f }); userTxt.value = d.prompt || ''; } catch (e) { toast(e.message, true); } };
      pArea.append(userTxt, h('div', { class: 'row', style: { gap: '8px', flexWrap: 'wrap', alignItems: 'center' } }, h('label', { class: 'check' }, refineChk, ' اقترح تحسينًا وشروطًا قبل التنفيذ'), fromImg, fi));
    }
  }
  function paintNotes(d) { aiNotes.innerHTML = ''; for (const n of [d.summary_ar, ...(d.notes_ar || [])].filter(Boolean)) aiNotes.append(h('li', {}, n)); }

  function libraryPicker() {
    const q = h('input', { class: 'input', type: 'search', placeholder: 'ابحث في البرومبتات…' });
    const chips = h('div', { class: 'rs-chips' }), list = h('div', { class: 'vs-liblist' });
    const all = kind === 'video' ? V.videoLibrary().filter(x => vtool === 'v2v' ? x.tool === 'v2v' : x.tool === 'i2v') : L.libraryFor(tool), groups = [...new Set(all.map(x => x.group))];
    let g = '', comm = [];
    const draw = () => {
      list.innerHTML = '';
      const w = q.value.trim().toLowerCase();
      const items = g === '__c' ? comm.map(c => ({ id: 'c:' + c.id, ar: c.t || 'برومبت من المستخدمين', en: c.p, group: 'المستخدمون', uses: c.ok })) : all.filter(x => (!g || x.group === g));
      const shown = items.filter(x => !w || x.ar.includes(w) || x.en.toLowerCase().includes(w)).slice(0, 300);
      for (const x of shown) list.append(h('button', { type: 'button', class: 'vs-libitem', onclick: () => { libPick = { ...x }; if (x.camera) { vo.camera = x.camera; paintVideo(); } dlg.close(); paintPrompt(); } }, h('b', {}, x.ar), h('small', { dir: 'ltr' }, x.en), x.uses ? h('em', {}, `نجح ${x.uses} مرة`) : null));
      if (!shown.length) list.append(h('p', { class: 'muted' }, 'لا توجد نتائج.'));
    };
    const chip = (t, v) => { const b = h('button', { type: 'button', class: g === v ? 'on' : '' }, t); b.onclick = () => { g = v; chips.querySelectorAll('button').forEach(x => x.classList.toggle('on', x === b)); draw(); }; return b; };
    chips.append(chip('الكل', ''), ...groups.map(x => chip(x, x)), chip('أضافها المستخدمون', '__c'));
    q.oninput = draw;
    const dlg = modal(`مكتبة البرومبتات — ${curTool()?.ar}`, h('div', {}, h('p', { class: 'muted' }, 'يُطبَّق مستوى الإبداع المختار والشروط الأساسية للأداة تلقائيًا على أي برومبت تختاره.'), q, chips, list), { wide: true });
    draw();
    L.community(mkind(), kind === 'image' ? tool : vtool).then(c => { comm = c; });
  }

  /* ---------- الحسابات ---------- */
  function accounts() {
    const box = h('div', { class: 'vs-accs' });
    const paint = () => {
      box.innerHTML = '';
      for (const [id, pv] of Object.entries(P.PROVIDERS)) {
        const ok = P.connected(id), st = h('small', { class: ok ? 'ok-t' : 'muted' }, ok ? '✓ مربوط' : 'غير مربوط');
        const card = h('div', { class: 'panel vs-acc' }, h('div', { class: 'vs-acchead' }, h('b', {}, pv.name), st), h('p', { class: 'muted' }, pv.hint));
        if (id === 'site') { card.append(h('a', { href: '#/subscribe', class: 'btn ghost sm' }, 'تفعيل كود الاشتراك')); box.append(card); continue; }
        if (id === 'free') { st.textContent = '✓ متاح للجميع'; st.className = 'ok-t'; box.append(card); continue; }
        if (pv.optionalKey && !P.keys()[id]) { st.textContent = 'يعمل جزئيًا دون مفتاح'; st.className = 'muted'; }
        if (pv.oauth) { const b = h('button', { type: 'button', class: 'btn sm' }, 'تسجيل الدخول بحساب OpenRouter'); b.onclick = async () => { try { await P.openRouterLogin(); toast('تم ربط حسابك في OpenRouter.'); await refreshModels(); paint(); } catch (e) { toast(e.message, true); } }; card.append(b); }
        const saved = !!P.keys()[id];
        const ins = (pv.fields || [['key', 'مفتاح API']]).map(([, lb]) => h('input', { class: 'input', type: 'password', dir: 'ltr', placeholder: saved ? lb + ' •••• (محفوظ)' : (pv.fields ? lb : 'الصق مفتاح API هنا'), autocomplete: 'off' }));
        const inp = ins.length > 1 ? h('div', { class: 'row', style: { gap: '6px', flex: '1 1 100%' } }, ...ins) : ins[0];
        const save = h('button', { type: 'button', class: 'btn sm' }, 'حفظ واختبار');
        save.onclick = async () => { const vals = ins.map(x => x.value.trim()); if (vals.some(v => v.length < 10)) return toast(pv.fields ? 'أكمل الحقلين بشكل صحيح.' : 'المفتاح غير صحيح.', true); const v = vals.join('|'); P.setKey(id, v); save.disabled = true; const good = await P.testKey(id); save.disabled = false; toast(good ? 'تم الربط بنجاح.' : 'حُفظ المفتاح، لكن تعذّر التحقق منه الآن. تأكد من صحته.', !good); await refreshModels(); paint(); };
        const off = h('button', { type: 'button', class: 'btn ghost sm', disabled: !P.keys()[id] }, 'إلغاء الربط');
        off.onclick = () => { P.setKey(id, ''); refreshModels(); paint(); };
        card.append(h('div', { class: 'row', style: { gap: '6px', flexWrap: 'wrap' } }, inp, save, off, h('a', { href: pv.url, target: '_blank', rel: 'noopener', class: 'btn ghost sm' }, ico('external-link', 14), 'احصل على مفتاح')));
        box.append(card);
      }
    };
    paint();
    modal('الحسابات والنماذج', h('div', {}, h('p', { class: 'note info' }, 'اربط حسابك الخاص في أي مزوّد لتستخدم نماذجه برصيدك أنت. تُحفظ المفاتيح على هذا الجهاز فقط ولا تُرسل إلى موقعنا (إلا مرورًا مؤقتًا عند الحاجة دون حفظ). يمكن ربط أكثر من حساب والتنقل بينها في أي لحظة.'), box), { wide: true });
  }

  /* ---------- المشروع واللوحة ---------- */
  async function open(p) {
    proj = p; title.value = p.name; sel = p.nodes.filter(n => n.kind !== 'text').at(-1)?.id || null;
    // طلبات كانت جارية عند الإغلاق: تُستكمل أو تُعلَّم بأنها انقطعت
    for (const n of p.nodes.filter(n => n.status === 'running')) {
      if (n.job) resumeNode(n); else { n.status = 'failed'; n.error = 'انقطع الطلب قبل اكتماله. اختر نموذجًا للمتابعة.'; }
    }
    await S.saveProject(p); try { localStorage.setItem('itq-vz-last', p.id); } catch { }
    await drawGraph(); drawPreview();
    if (p.view && Number.isFinite(p.view.s)) { view = { ...p.view }; applyView(false); } else requestAnimationFrame(() => fitView(false));
  }
  async function ensureProject() { if (!proj) await open(await S.newProject('مشروع ' + new Date().toLocaleDateString('ar-SA-u-nu-latn'))); return proj; }

  async function addFiles(files) {
    for (const f of files) {
      if (/\.itqviz$/i.test(f.name)) { try { await open(await S.importProject(f)); toast('تم فتح المشروع.'); } catch (e) { toast(e.message, true); } continue; }
      if (!/^(image|video)\//.test(f.type)) continue;
      await ensureProject();
      const th = await S.thumbOf(f);
      const n = S.addNode(proj, { kind: 'source', media: await S.putMedia(f), thumb: th ? await S.putMedia(th.blob) : null, w: th?.w, h: th?.h, mime: f.type, label: 'المصدر', name: f.name });
      sel = n.id;
    }
    if (proj) { await S.saveProject(proj); await drawGraph(); drawPreview(); if (proj.nodes.length <= files.length) fitView(); else reveal(sel); }
  }
  fileIn.onchange = () => { addFiles([...fileIn.files]); fileIn.value = ''; };
  canvas.ondragover = (e) => { e.preventDefault(); canvas.classList.add('drag'); };
  canvas.ondragleave = () => canvas.classList.remove('drag');
  canvas.ondrop = (e) => { e.preventDefault(); canvas.classList.remove('drag'); addFiles([...e.dataTransfer.files]); };

  /* ---------- لوحة لانهائية: تحريك وتكبير وتصغير ----------
     الإحداثيات من اليسار إلى اليمين (المصدر على اليمين ونتائجه إلى يساره كما في الواجهة العربية)،
     ويمكن وضع البطاقات في أي مكان، حتى بإحداثيات سالبة. */
  const W = 230, CARD_H = 250, GX = 70, GY = 34;
  const MIN_Z = 0.1, MAX_Z = 2.5;
  let pos = {}, view = { tx: 0, ty: 0, s: 1 }, viewTm = 0;
  const zoomLbl = h('button', { type: 'button', class: 'vs-zl', title: 'العودة إلى 100%' }, '100%');
  function applyView(save = true) {
    graph.style.transform = `translate(${view.tx}px, ${view.ty}px) scale(${view.s})`;
    const g = 24 * view.s; canvas.style.backgroundSize = `${g}px ${g}px`; canvas.style.backgroundPosition = `${view.tx}px ${view.ty}px`;
    zoomLbl.textContent = Math.round(view.s * 100) + '%';
    if (save && proj) { clearTimeout(viewTm); viewTm = setTimeout(() => { proj.view = { ...view }; S.saveProject(proj); }, 700); }
  }
  // تكبير حول نقطة محددة من الشاشة (مكان المؤشر أو منتصف اللوحة)
  function zoomAt(f, cx, cy) {
    const r = canvas.getBoundingClientRect(); if (cx == null) { cx = r.width / 2; cy = r.height / 2; }
    const s2 = Math.min(MAX_Z, Math.max(MIN_Z, view.s * f)); if (s2 === view.s) return;
    view.tx = cx - (cx - view.tx) * s2 / view.s; view.ty = cy - (cy - view.ty) * s2 / view.s; view.s = s2; applyView();
  }
  function fitView(save = true) {
    const ps = Object.values(pos); if (!ps.length) { view = { tx: 0, ty: 0, s: 1 }; applyView(save); return; }
    const r = canvas.getBoundingClientRect(), pad = 50;
    const x0 = Math.min(...ps.map(p => p.x)), y0 = Math.min(...ps.map(p => p.y)), x1 = Math.max(...ps.map(p => p.x)) + W, y1 = Math.max(...ps.map(p => p.y)) + CARD_H;
    const s2 = Math.min(1, Math.max(MIN_Z, Math.min((r.width - pad * 2) / (x1 - x0), (r.height - pad * 2) / (y1 - y0))));
    view = { s: s2, tx: (r.width - (x1 - x0) * s2) / 2 - x0 * s2, ty: (r.height - (y1 - y0) * s2) / 2 - y0 * s2 }; applyView(save);
  }
  canvas.addEventListener('wheel', (e) => {
    if (!(proj?.nodes?.length)) return;
    e.preventDefault();
    const r = canvas.getBoundingClientRect();
    // عجلة الفأرة = تكبير وتصغير حول المؤشر، Shift + العجلة = تحريك أفقي، السحب بإصبعين على لوحة اللمس = تحريك
    if (e.ctrlKey || (!e.shiftKey && Math.abs(e.deltaX) < 1)) zoomAt(Math.exp(-e.deltaY * (e.ctrlKey ? 0.01 : 0.0015)), e.clientX - r.left, e.clientY - r.top);
    else if (e.shiftKey) { view.tx -= e.deltaY || e.deltaX; applyView(); }
    else { view.tx -= e.deltaX; view.ty -= e.deltaY; applyView(); }
  }, { passive: false });

  // تخطيط شجري تلقائي، ومن تسحب بطاقته تبقى حيث وضعتها
  async function drawGraph() {
    graph.querySelectorAll('.vs-node').forEach(x => x.remove());
    svg.innerHTML = '';
    const nodes = proj?.nodes || [];
    empty.classList.toggle('hidden', nodes.length > 0);
    if (!nodes.length) return;
    const grid = {}; let row = 0;
    const place = (n, d) => { const kids = S.children(proj, n.id); if (!kids.length) { grid[n.id] = { x: d, y: row++ }; return; } kids.forEach(k => place(k, d + 1)); const ys = kids.map(k => grid[k.id].y); grid[n.id] = { x: d, y: (Math.min(...ys) + Math.max(...ys)) / 2 }; };
    nodes.filter(n => !n.parent || !S.nodeOf(proj, n.parent)).forEach(n => { place(n, 0); row += 0.25; });
    pos = {};
    for (const n of nodes) { const g = grid[n.id]; if (!g) continue; pos[n.id] = n.p && Number.isFinite(n.p.x) ? { x: n.p.x, y: n.p.y } : { x: -g.x * (W + GX), y: g.y * (CARD_H + GY) }; }
    for (const n of nodes) {
      const p = pos[n.id]; if (!p) continue;
      const card = await nodeCard(n);
      card.style.left = p.x + 'px'; card.style.top = p.y + 'px';
      makeDraggable(card, n);
      graph.append(card);
    }
    redrawWires();
  }
  function redrawWires() {
    svg.innerHTML = '';
    for (const n of proj.nodes) {
      const p = pos[n.id], a = n.parent && pos[n.parent]; if (!p || !a) continue;
      // يخرج السلك من جانب الأصل المواجه للنتيجة
      let x1, x2;
      if (p.x + W / 2 < a.x + W / 2) { x1 = a.x; x2 = p.x + W; } else { x1 = a.x + W; x2 = p.x; }
      const y1 = a.y + 110, y2 = p.y + 110, c = (x2 > x1 ? 1 : -1) * Math.max(35, Math.abs(x2 - x1) / 2);
      const path = document.createElementNS('http://www.w3.org/2000/svg', 'path'); path.setAttribute('d', `M${x1},${y1} C${x1 + c},${y1} ${x2 - c},${y2} ${x2},${y2}`); svg.append(path);
    }
  }
  // سحب البطاقات بحرية (مع مراعاة نسبة التكبير)، والنقرة دون سحب تبقى تحديدًا عاديًا
  let justDragged = false;
  function makeDraggable(card, n) {
    card.addEventListener('pointerdown', (e) => {
      if (e.button !== 0 || e.target.closest('select,button,input,textarea,a')) return;
      e.preventDefault(); e.stopPropagation();
      const sx = e.clientX, sy = e.clientY, start = { ...pos[n.id] };
      let moved = false;
      const mv = (ev) => {
        const dx = (ev.clientX - sx) / view.s, dy = (ev.clientY - sy) / view.s;
        if (!moved && Math.hypot(ev.clientX - sx, ev.clientY - sy) < 5) return;
        if (!moved) { moved = true; card.classList.add('dragging'); }
        pos[n.id] = { x: Math.round(start.x + dx), y: Math.round(start.y + dy) };
        card.style.left = pos[n.id].x + 'px'; card.style.top = pos[n.id].y + 'px';
        redrawWires();
      };
      const up = async () => {
        window.removeEventListener('pointermove', mv); window.removeEventListener('pointerup', up);
        if (!moved) return;
        card.classList.remove('dragging'); justDragged = true; setTimeout(() => { justDragged = false; }, 0);
        n.p = { ...pos[n.id] }; delete n.pos; await S.saveProject(proj);
      };
      window.addEventListener('pointermove', mv); window.addEventListener('pointerup', up);
    });
  }
  // تحريك اللوحة: سحب المساحة الفارغة بالزر الأيسر، أو بالزر الأوسط من أي مكان
  canvas.addEventListener('pointerdown', (e) => {
    if (!(proj?.nodes?.length) || e.target.closest('.vs-cvtools')) return;
    if (!(e.button === 1 || (e.button === 0 && !e.target.closest('.vs-node')))) return;
    e.preventDefault();
    const sx = e.clientX, sy = e.clientY, t0 = { ...view };
    canvas.classList.add('panning');
    const mv = (ev) => { view.tx = t0.tx + ev.clientX - sx; view.ty = t0.ty + ev.clientY - sy; applyView(); };
    const up = () => { canvas.classList.remove('panning'); window.removeEventListener('pointermove', mv); window.removeEventListener('pointerup', up); };
    window.addEventListener('pointermove', mv); window.addEventListener('pointerup', up);
  });
  // اختصارات: + و - للتكبير، 0 للعودة إلى 100%، F لعرض كل البطاقات
  canvas.tabIndex = 0;
  canvas.addEventListener('keydown', (e) => {
    if (e.target.closest('input,textarea,select')) return;
    if (e.key === '+' || e.key === '=') zoomAt(1.2); else if (e.key === '-') zoomAt(1 / 1.2);
    else if (e.key === '0') zoomAt(1 / view.s); else if (e.key.toLowerCase() === 'f' || e.key === 'ب') fitView(); else return;
    e.preventDefault();
  });
  canvas.addEventListener('pointerenter', () => { if (!document.activeElement?.closest?.('input,textarea,select')) canvas.focus({ preventScroll: true }); });
  async function autoArrange() {
    if (!proj?.nodes?.length) return;
    proj.nodes.forEach(n => { delete n.p; delete n.pos; }); await S.saveProject(proj); await drawGraph(); fitView();
    toast('أُعيد ترتيب البطاقات تلقائيًا.');
  }
  zoomLbl.onclick = () => zoomAt(1 / view.s);
  // إظهار بطاقة جديدة إن كانت خارج الجزء الظاهر من اللوحة
  function reveal(id) {
    const p = pos[id]; if (!p) return;
    const r = canvas.getBoundingClientRect(), x = p.x * view.s + view.tx, y = p.y * view.s + view.ty, w = W * view.s, hh = CARD_H * view.s;
    if (x >= 0 && y >= 0 && x + w <= r.width && y + hh <= r.height) return;
    view.tx += r.width / 2 - (x + w / 2); view.ty += r.height / 2 - (y + hh / 2); applyView();
  }
  const arrangeBtn = h('div', { class: 'vs-cvtools' },
    h('button', { type: 'button', title: 'تصغير (-)', onclick: () => zoomAt(1 / 1.2) }, ico('minus', 16)), zoomLbl,
    h('button', { type: 'button', title: 'تكبير (+)', onclick: () => zoomAt(1.2) }, ico('plus', 16)),
    h('button', { type: 'button', title: 'عرض كل البطاقات (F)', onclick: () => fitView() }, ico('maximize', 16)),
    h('button', { type: 'button', title: 'إعادة ترتيب كل البطاقات تلقائيًا (يلغي الترتيب اليدوي)', onclick: autoArrange }, ico('layout-grid', 15), h('span', {}, 'ترتيب تلقائي')));
  async function nodeCard(n) {
    const isVid = (n.mime || '').startsWith('video/') || n.kind === 'video';
    const thumb = n.thumb ? h('img', { src: await mediaUrl(n.thumb), alt: '' }) : h('div', { class: 'vs-ph' }, n.status === 'running' ? h('span', { class: 'spin' }) : ico(n.kind === '3d' ? 'box' : n.kind === 'video' ? 'video' : 'image', 30));
    const card = h('div', { class: 'vs-node' + (n.id === sel ? ' on' : '') + (n.status === 'failed' ? ' bad' : '') + (n.status === 'running' ? ' run' : ''), onclick: () => { if (justDragged) return; sel = n.id; graph.querySelectorAll('.vs-node').forEach(x => x.classList.toggle('on', x === card)); drawPreview(); } },
      h('div', { class: 'vs-thumb' }, thumb, isVid && n.status === 'ok' ? h('span', { class: 'vs-play' }, ico('play', 22)) : null),
      h('b', {}, n.kind === 'source' ? 'المصدر' : n.model?.name || ''), n.toolName ? h('small', { class: 'muted' }, n.toolName) : null,
      n.status === 'running' ? h('small', { class: 'vs-st' }, n.progress || 'جارٍ التنفيذ…') : null);
    if (n.status === 'failed') card.append(continueBox(n));
    return card;
  }
  // «تابع بـ…»: قائمة منسدلة بالنماذج المتاحة لإكمال نفس الخطوة بالمدخلات نفسها
  function continueBox(n) {
    const s = h('select', { class: 'input', onclick: (e) => e.stopPropagation() });
    // النماذج المجانية أولًا عند توقف نموذج بسبب الحد
    const list = P.allModels(n.tool === 'v2v' ? 'v2v' : n.kind).filter(m => P.usable(m)).sort((a, b) => (n.errCode === 'quota' ? (b.badges?.includes('مجاني') ? 1 : 0) - (a.badges?.includes('مجاني') ? 1 : 0) : 0));
    for (const m of list) s.append(h('option', { value: m.id }, m.name + (m.id === n.model?.id ? ' (نفسه)' : '')));
    s.value = (list.find(m => m.id !== n.model?.id) || list[0])?.id || '';
    const b = h('button', { type: 'button', class: 'btn sm', onclick: (e) => { e.stopPropagation(); retry(n, s.value); } }, 'تابع');
    return h('div', { class: 'vs-cont', onclick: (e) => e.stopPropagation() }, h('small', { class: 'no-t' }, n.error || 'تعذّر التنفيذ'), h('small', {}, 'تابع بـ:'), h('div', { class: 'row', style: { gap: '4px' } }, s, b));
  }

  async function drawPreview() {
    preview.innerHTML = ''; pvBar.innerHTML = '';
    const n = proj && S.nodeOf(proj, sel);
    if (!n || !n.media) { preview.append(h('p', { class: 'muted center' }, n?.status === 'running' ? 'جارٍ التنفيذ…' : 'اختر صورة من اللوحة')); return; }
    const u = await mediaUrl(n.media), par = n.parent && S.nodeOf(proj, n.parent);
    const isVid = (n.mime || '').startsWith('video/');
    if (compare && par?.media && !isVid) {
      const pu = await mediaUrl(par.media), cut = h('div', { class: 'vs-cmpcut' }, h('img', { src: pu })), rng = h('input', { type: 'range', min: 0, max: 100, value: 50 });
      rng.oninput = () => { cut.style.width = rng.value + '%'; };
      preview.append(h('div', { class: 'vs-cmp' }, h('img', { src: u }), cut), rng);
    } else preview.append(isVid ? h('video', { src: u, controls: true, loop: true }) : n.kind === '3d' ? h('div', { class: 'muted center' }, ico('box', 40), h('p', {}, 'موديل ثلاثي الأبعاد — نزّله وافتحه في ماكس')) : h('img', { src: u }));
    const dl = h('button', { type: 'button', class: 'btn ghost sm' }, ico('download', 14), 'تنزيل');
    dl.onclick = async () => { const b = await S.getMedia(n.media); download(b, `ITQAN_Viz_${(proj.name || 'p').replace(/\s+/g, '_')}_${n.id}.${extOf(b, n)}`); };
    cmpBtn.classList.toggle('on', compare); cmpBtn.onclick = () => { compare = !compare; drawPreview(); };
    const del = h('button', { type: 'button', class: 'btn ghost sm' }, ico('trash-2', 14), 'حذف');
    del.onclick = async () => { if (!confirm('حذف هذه الصورة وما تفرع منها؟')) return; await S.removeNode(proj, n.id); sel = null; await S.saveProject(proj); await drawGraph(); drawPreview(); };
    const cp = n.prompt ? h('button', { type: 'button', class: 'btn ghost sm', onclick: () => { navigator.clipboard?.writeText(n.prompt); toast('نُسخ البرومبت.'); } }, 'نسخ البرومبت') : null;
    const toMax = n.kind === '3d' ? h('button', { type: 'button', class: 'btn ghost sm' }, ico('box', 14), 'تنزيل لماكس (OBJ)') : null;
    if (toMax) toMax.onclick = async () => {
      toMax.disabled = true;
      try {
        const md = await import('../render/models.js'), b = await S.getMedia(n.media), key = 'ITQAN_3D_' + n.id;
        const conv = await md.gltfZipToObj(new File([b], 'model.glb'), key, (m) => { toMax.lastChild.textContent = m; });
        const JSZip = await (await import('../ui.js')).libs.jszip(), z = new JSZip();
        conv.files.forEach(([p, bl]) => z.file(`${key}/${p}`, bl));
        z.file(`${key}/Import_${key}.ms`, '\uFEFF' + md.objImportScript({ name: key, url: '', author: '', licSlug: '' }, key, conv.table, conv.size).replace(/\r?\n/g, '\r\n'));
        z.file(`${key}/${key}.glb`, b);
        download(await z.generateAsync({ type: 'blob' }), key + '.zip');
        toast('تم التنزيل: فك الضغط وشغّل ملف Import داخل ماكس.');
      } catch (e) { toast('تعذّر التحويل: ' + e.message, true); }
      toMax.disabled = false; toMax.lastChild.textContent = 'تنزيل لماكس (OBJ)';
    };
    const isImg = n.kind !== '3d' && !isVid;
    const pbr = isImg ? h('button', { type: 'button', class: 'btn ghost sm', title: 'استخراج خامة PBR لماكس من جزء في الصورة' }, ico('layers', 14), 'خامة PBR') : null;
    if (pbr) pbr.onclick = async () => X.extractMaterialDialog({ blob: await S.getMedia(n.media), modal, runImage, models: imageModels(), defaultModel: defImageModel() });
    const psd = isImg ? h('button', { type: 'button', class: 'btn ghost sm', title: 'تفكيك الصورة إلى طبقات Photoshop' }, ico('image', 14), 'طبقات PSD') : null;
    if (psd) psd.onclick = async () => {
      const ms = imageModels(); if (!ms.length) return toast('لا يوجد نموذج صور متاح.', true);
      if (!confirm(`سيُحلَّل المشهد بالنموذج «${ms.find(m => m.id === defImageModel())?.name}» (عملية واحدة) ثم يُنشأ ملف PSD بطبقات منفصلة. متابعة؟`)) return;
      psd.disabled = true;
      try {
        const r = await X.psdLayers({ blob: await S.getMedia(n.media), runImage, modelId: defImageModel(), onStep: (m) => { psd.lastChild.textContent = m; } });
        download(r.psd, `ITQAN_Viz_${n.id}_layers.psd`);
        toast(`تم: ${r.count} طبقات + الصورة الأصلية. افتح الملف في Photoshop.`, false, 7000);
      } catch (e) { toast('تعذّر إنشاء الطبقات: ' + e.message, true); }
      psd.disabled = false; psd.lastChild.textContent = 'طبقات PSD';
    };
    pvBar.append(dl, toMax || '', pbr || '', psd || '', par?.media ? cmpBtn : '', cp || '', del);
  }
  const extOf = (b, n) => n.kind === '3d' ? (n.ext || 'glb') : (b.type.split('/')[1] || 'png').replace('jpeg', 'jpg').replace('quicktime', 'mov');

  /* ---------- التنفيذ ---------- */
  async function inputBlob() { const n = proj && S.nodeOf(proj, sel); return n?.media && !(n.mime || '').startsWith('video/') && n.kind !== '3d' ? S.getMedia(n.media) : null; }
  async function promptContent() {
    if (pmode === 'library') return libPick ? [libPick.en, libPick.extra].filter(Boolean).join('. ') : '';
    if (pmode === 'ai') return aiOut.value.trim();
    let txt = userTxt.value.trim();
    if (txt && refineChk.checked) {
      toast('جارٍ اقتراح تحسين للبرومبت…');
      let d; try { d = await P.aiPrompt({ action: 'refine', kind, tool: curTool()?.ar, level, prompt: txt, image: await inputBlob() }); } catch (e) { toast(e.message + ' — سيُستخدم برومبتك كما هو.', true); return txt; }
      txt = await new Promise((res) => {
        const mine = h('button', { type: 'button', class: 'vs-choice' }, h('b', {}, 'برومبتي كما كتبته'), h('p', {}, txt));
        const better = h('textarea', { class: 'input', rows: 6 }); better.value = d.prompt || '';
        const useB = h('button', { type: 'button', class: 'btn' }, 'استخدم المحسّن');
        const notes = h('ul', { class: 'vs-notes' }, ...[d.summary_ar, ...(d.notes_ar || [])].filter(Boolean).map(x => h('li', {}, x)));
        const dlg = modal('اقتراح تحسين البرومبت', h('div', { class: 'vs-choose' }, mine, h('div', { class: 'vs-choice best' }, h('b', {}, 'المقترح (يمكنك تعديله)'), better, notes, useB)), { wide: true });
        mine.onclick = () => { dlg.close(); res(txt); };
        useB.onclick = () => { dlg.close(); res(better.value.trim() || txt); };
        dlg.wrap.addEventListener('click', (e) => { if (e.target === dlg.wrap) res(txt); });
      });
      userTxt.value = txt;
    }
    return txt;
  }

  const pnode = () => proj && S.nodeOf(proj, sel);
  const isVideoNode = (n) => n && ((n.mime || '').startsWith('video/') || n.kind === 'video');
  make.onclick = async () => {
    const m = curModel(); if (!m) return accounts();
    const t = curTool(), cur = pnode();
    if (t.need === 'image' && !(cur?.media && !isVideoNode(cur) && cur.kind !== '3d')) return toast('اختر صورة من اللوحة أو أضف صورة أولًا.', true);
    if (t.need === 'video' && !isVideoNode(cur)) return toast('اختر فيديو من اللوحة أو أضف فيديو أولًا (من 3 إلى 10 ثوانٍ).', true);
    if (kind === 'image' && t.mask && !maskBlob) return toast('حدّد الجزء المراد تعديله بالفرشاة أولًا.', true);
    if (kind === 'image' && t.ref && !refs.length) return toast('أضف صورة مرجعية لهذه الأداة.', true);
    if (kind === 'video' && t.end && !vo.endNode && !vo.endBlob) return toast('اختر لقطة النهاية أولًا.', true);
    const content = kind === '3d' ? '' : await promptContent();
    if (!content && kind === 'image' && ['edit', 'create', 'inpaint'].includes(tool)) return toast('اكتب أو اختر وصفًا أولًا.', true);
    if (!content && kind === 'video' && vtool === 'v2v') return toast('اكتب أو اختر وصف التعديل على الفيديو.', true);
    await ensureProject();
    const parent = t.need ? sel : null, pn = parent && S.nodeOf(proj, parent);
    const base = { parent, status: 'running', model: { id: m.id, name: m.name, prov: m.prov }, level, userPrompt: content, pmode };
    if (kind === 'image') {
      const prompt = L.assemble({ tool, level, content, hasMask: !!(t.mask && maskBlob), refs: refs.length });
      const inputs = { refs: await Promise.all(refs.map(b => S.putMedia(b))), mask: t.mask && maskBlob ? await S.putMedia(maskBlob) : null };
      const params = { res: resSel.value || '', aspect: arSel.value, n: +nSel.value, aspectAuto: pn?.w ? nearest(pn.w, pn.h) : null };
      const node = S.addNode(proj, { ...base, kind: 'image', tool, toolName: t.ar, prompt, inputs, params });
      await S.saveProject(proj); await drawGraph(); reveal(node.id); execute(node, m);
    } else if (kind === '3d') {
      const node = S.addNode(proj, { ...base, kind: '3d', tool: '3d', toolName: t.ar, prompt: '', inputs: {}, params: { pbr: o3.pbr, faces: +o3.faces || 0, quad: o3.quad } });
      await S.saveProject(proj); await drawGraph(); reveal(node.id); execute(node, m);
    } else {
      // الفيديو: العناصر الثابتة تُرفق بصورها المرجعية
      const els = vo.elements.filter(e => e.on);
      const elements = [];
      for (const e of els) if (e.lock && e.front) elements.push({ front: await S.putMedia(e.front) });
      const params = { duration: vo.duration, vres: vo.vres, aspect: vo.aspect, audio: vo.audio, cameraFixed: vo.camera === 'static' };
      const mk = (prompt, extra = {}) => S.addNode(proj, { ...base, kind: 'video', tool: vtool, toolName: t.ar, prompt, inputs: { refs: [], elements, ...extra.inputs }, params: { ...params, ...extra.params }, ...extra.node });
      const vopt = { tool: vtool, level, style: vo.style, lens: vo.lens, focus: vo.focus, speed: vo.speed, elements: els.map(e => ({ ...e, front: null })) };
      if (vtool === 'shots') {
        const shots = vo.shots.filter(x => x.prompt.trim() || x.camera !== 'auto');
        if (!shots.length) return toast('أضف لقطة واحدة على الأقل.', true);
        if (m.multishot && shots.length > 1) {
          // اللقطة الأولى تحمل الشروط الكاملة، وبقية اللقطات وصفها وحركتها فقط
          const camTxt = (k) => (V.CAMERA.find(c => c[0] === k) || [])[2] || '';
          const multi = shots.map((x, i) => ({ prompt: i === 0 ? V.assembleVideo({ ...vopt, content: [content, x.prompt].filter(Boolean).join('. '), camera: x.camera }) : [camTxt(x.camera), x.prompt].filter(Boolean).join('. ') || 'Continue the shot naturally.', duration: x.duration }));
          const total = Math.min(15, shots.reduce((a, x) => a + (+x.duration || 5), 0));
          const node = mk(multi.map((x, i) => `Shot ${i + 1}: ${x.prompt}`).join('\n'), { params: { duration: total, multi } });
          await S.saveProject(proj); await drawGraph(); reveal(node.id); execute(node, m);
        } else runShots(shots, content, vopt, mk, m, parent);
      } else {
        const prompt = V.assembleVideo({ ...vopt, content, camera: vo.camera, hasEnd: vtool === 'flf' });
        const endKey = vtool === 'flf' ? (vo.endBlob ? await S.putMedia(vo.endBlob) : S.nodeOf(proj, vo.endNode)?.media) : null;
        const node = mk(prompt, { inputs: { end: endKey } });
        await S.saveProject(proj); await drawGraph(); reveal(node.id); execute(node, m);
      }
    }
    const lid = libPick?.id || '';
    if (pmode === 'library' && lid.startsWith('c:')) fetch('/api/vzlib', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ action: 'used', kind: mkind(), tool: kind === 'image' ? tool : vtool, id: lid.slice(2), ok: true }) }).catch(() => { });
  };
  // سيناريو اللقطات بالتتابع: كل لقطة تبدأ من آخر إطار في اللقطة السابقة (اختياري)
  async function runShots(shots, content, vopt, mk, m, parent) {
    let start = null, prev = parent;
    for (const [i, x] of shots.entries()) {
      const prompt = V.assembleVideo({ ...vopt, content: [content, x.prompt].filter(Boolean).join('. '), camera: x.camera });
      const node = mk(prompt, { params: { duration: x.duration }, inputs: { start }, node: { parent: vo.chain ? prev : parent, toolName: `اللقطة ${i + 1}` } });
      await S.saveProject(proj); await drawGraph();
      await execute(node, m);
      if (node.status !== 'ok') { toast(`توقفت السلسلة عند اللقطة ${i + 1}. اختر نموذجًا من «تابع بـ» ثم أكمل بقية اللقطات.`, true, 8000); return; }
      if (vo.chain) { const f = await lastFrame(await S.getMedia(node.media)); start = f ? await S.putMedia(f) : null; prev = node.id; }
    }
  }
  function lastFrame(blob) {
    return new Promise((res) => {
      const v = document.createElement('video'), u = URL.createObjectURL(blob); v.muted = true; v.src = u; v.preload = 'auto';
      v.onloadedmetadata = () => { v.currentTime = Math.max(0, v.duration - 0.06); };
      v.onseeked = () => { const c = document.createElement('canvas'); c.width = v.videoWidth; c.height = v.videoHeight; c.getContext('2d').drawImage(v, 0, 0); c.toBlob(b => { URL.revokeObjectURL(u); res(b); }, 'image/jpeg', 0.95); };
      v.onerror = () => { URL.revokeObjectURL(u); res(null); };
    });
  }

  async function taskOf(node) {
    const pn = node.parent && S.nodeOf(proj, node.parent), I = node.inputs || {};
    const parentBlob = pn?.media ? await S.getMedia(pn.media) : null;
    const isVid = parentBlob && (parentBlob.type.startsWith('video/') || pn.kind === 'video');
    const els = [];
    for (const e of I.elements || []) { const f = await S.getMedia(e.front); if (f) els.push({ front: f, refs: [] }); }
    return { kind: node.kind, prompt: node.prompt, image: I.start ? await S.getMedia(I.start) : isVid ? null : parentBlob, video: isVid ? parentBlob : null,
      end: I.end ? await S.getMedia(I.end) : null, mask: I.mask ? await S.getMedia(I.mask) : null, elements: els,
      refs: (await Promise.all((I.refs || []).map(S.getMedia))).filter(Boolean), ...node.params, level: node.level };
  }
  async function execute(node, m) {
    busy++; paintBusy();
    const upd = (msg) => { node.progress = msg; const el = [...graph.querySelectorAll('.vs-node.run .vs-st')]; if (el.length) drawGraphSoon(); };
    try {
      const out = await P.run(m, await taskOf(node), { onStatus: upd, onJob: async (job) => { node.job = job; await S.saveProject(proj); } });
      if (m.prov === 'free') setTimeout(paintModelOpts, 300);
      await finish(node, out);
      if (node.pmode !== 'library' && node.userPrompt) L.share({ kind: node.tool === 'v2v' ? 'v2v' : node.kind, tool: node.tool, prompt: node.userPrompt, title: node.toolName, level: node.level, ok: true });
    } catch (e) {
      node.status = 'failed'; node.error = e.message; node.errCode = e.code; delete node.job;
      await S.saveProject(proj);
      toast(e.code === 'quota' ? 'توقف النموذج بسبب حد الاستخدام. كل ما وصلت إليه محفوظ؛ اختر من «تابع بـ» على البطاقة نموذجًا آخر، والنماذج المجانية في أول القائمة.' : e.message, true, 8000);
    }
    busy--; paintBusy(); await drawGraph(); drawPreview();
  }
  async function resumeNode(node) {
    busy++; paintBusy();
    try { await finish(node, await P.resume(node.job, { onStatus: (m) => { node.progress = m; drawGraphSoon(); } })); toast('اكتمل طلب كان جاريًا.'); }
    catch (e) { node.status = 'failed'; node.error = e.message; delete node.job; await S.saveProject(proj); }
    busy--; paintBusy(); await drawGraph(); drawPreview();
  }
  async function finish(node, out) {
    const blobs = out.images || (out.video ? [out.video] : out.mesh ? [out.mesh] : []);
    if (!blobs.length) throw new Error('لم يُرجع النموذج نتيجة.');
    const targets = [node];
    for (let i = 1; i < blobs.length; i++) { const c = structuredClone(node); delete c.id; delete c.job; targets.push(S.addNode(proj, c)); }
    for (let i = 0; i < blobs.length; i++) {
      const t = targets[i], b = blobs[i];
      t.media = await S.putMedia(b); t.mime = b.type || (out.mesh ? 'model/gltf-binary' : 'image/png'); if (out.ext) t.ext = out.ext;
      const th = out.mesh ? null : await S.thumbOf(b); if (th) { t.thumb = await S.putMedia(th.blob); t.w = th.w; t.h = th.h; }
      t.status = 'ok'; delete t.error; delete t.job; delete t.progress;
      autosave(t, b);
    }
    sel = node.id;
    await S.saveProject(proj);
  }
  // حفظ تلقائي للنتائج على الجهاز (في برنامج سطح المكتب)
  async function autosave(n, b) {
    if (!window.itqDesktop || !settings().autosave) return;
    try { await window.itqDesktop.save(`${n.id}.${extOf(b, n)}`, b, 'Viz/' + (proj.name || 'Project').replace(/[\\/:*?"<>|]+/g, ' ').trim()); } catch { }
  }
  async function retry(n, modelId) {
    const m = P.allModels(n.tool === 'v2v' ? 'v2v' : n.kind).find(x => x.id === modelId); if (!m) return;
    n.model = { id: m.id, name: m.name, prov: m.prov }; n.status = 'running'; delete n.error; n.progress = '';
    await S.saveProject(proj); await drawGraph();
    execute(n, m);
  }
  let soon = 0; function drawGraphSoon() { clearTimeout(soon); soon = setTimeout(() => drawGraph(), 400); }
  function paintBusy() { note.textContent = busy ? `جارٍ تنفيذ ${busy} طلب… يمكنك متابعة العمل، وكل نتيجة تُحفظ فور وصولها.` : ''; }

  /* ---------- قناع التعديل الجزئي ---------- */
  async function maskEditor() {
    const src = await inputBlob(); if (!src) return toast('اختر صورة أولًا.', true);
    const bmp = await createImageBitmap(src), k = Math.min(1, 1100 / Math.max(bmp.width, bmp.height));
    const view = h('canvas', { width: Math.round(bmp.width * k), height: Math.round(bmp.height * k), class: 'vs-maskc' });
    const vx = view.getContext('2d'), mk = document.createElement('canvas'); mk.width = view.width; mk.height = view.height;
    const mx = mk.getContext('2d'); mx.fillStyle = '#000'; mx.fillRect(0, 0, mk.width, mk.height);
    let size = 40, erase = false, down = false, last = null;
    const paint = () => { vx.drawImage(bmp, 0, 0, view.width, view.height); vx.globalAlpha = 0.45; vx.globalCompositeOperation = 'source-over'; const t = document.createElement('canvas'); t.width = mk.width; t.height = mk.height; const tx = t.getContext('2d'); tx.drawImage(mk, 0, 0); tx.globalCompositeOperation = 'source-in'; tx.fillStyle = '#ef4444'; tx.fillRect(0, 0, t.width, t.height); const d = mx.getImageData(0, 0, mk.width, mk.height); const o = tx.getImageData(0, 0, t.width, t.height); for (let i = 0; i < d.data.length; i += 4) o.data[i + 3] = d.data[i] > 127 ? 255 : 0; tx.putImageData(o, 0, 0); vx.drawImage(t, 0, 0); vx.globalAlpha = 1; };
    const pt = (e) => { const r = view.getBoundingClientRect(); return [(e.clientX - r.left) * view.width / r.width, (e.clientY - r.top) * view.height / r.height]; };
    const stroke = (a, b) => { mx.strokeStyle = mx.fillStyle = erase ? '#000' : '#fff'; mx.lineWidth = size; mx.lineCap = 'round'; mx.beginPath(); mx.moveTo(...a); mx.lineTo(...b); mx.stroke(); paint(); };
    view.onpointerdown = (e) => { down = true; last = pt(e); stroke(last, last); view.setPointerCapture(e.pointerId); };
    view.onpointermove = (e) => { if (!down) return; const p = pt(e); stroke(last, p); last = p; };
    view.onpointerup = () => { down = false; };
    const sz = h('input', { type: 'range', min: 5, max: 160, value: size, oninput: (e) => { size = +e.target.value; } });
    const brush = h('button', { type: 'button', class: 'btn sm' }, 'فرشاة'), er = h('button', { type: 'button', class: 'btn ghost sm' }, 'ممحاة');
    brush.onclick = () => { erase = false; brush.className = 'btn sm'; er.className = 'btn ghost sm'; };
    er.onclick = () => { erase = true; er.className = 'btn sm'; brush.className = 'btn ghost sm'; };
    const clr = h('button', { type: 'button', class: 'btn ghost sm', onclick: () => { mx.fillStyle = '#000'; mx.fillRect(0, 0, mk.width, mk.height); paint(); } }, 'مسح');
    const done = h('button', { type: 'button', class: 'btn' }, 'اعتماد التحديد');
    const dlg = modal('حدّد الجزء المراد تعديله', h('div', {}, h('div', { class: 'row', style: { gap: '8px', alignItems: 'center', flexWrap: 'wrap', marginBottom: '8px' } }, brush, er, h('label', {}, 'الحجم ', sz), clr, done), view), { wide: true });
    done.onclick = async () => {
      const full = document.createElement('canvas'); full.width = bmp.width; full.height = bmp.height; const fx = full.getContext('2d'); fx.imageSmoothingEnabled = false; fx.drawImage(mk, 0, 0, full.width, full.height);
      maskBlob = await new Promise(r => full.toBlob(r, 'image/png')); dlg.close(); paintMask(); toast('تم تحديد الجزء.');
    };
    paint();
  }
  function paintMask() {
    maskRow.innerHTML = ''; maskRow.classList.toggle('hidden', !L.TOOL_BY[tool]?.mask);
    const b = h('button', { type: 'button', class: 'btn light sm' }, ico('paintbrush', 14), maskBlob ? 'تعديل التحديد' : 'حدّد الجزء بالفرشاة');
    b.onclick = maskEditor; maskRow.append(b, maskBlob ? h('small', { class: 'ok-t' }, '✓ تم التحديد') : h('small', { class: 'muted' }, 'لم يُحدَّد بعد'));
  }

  /* ---------- أدوات إضافية: نموذج صور للمهام الداخلية ولوحة العرض ---------- */
  const imageModels = () => P.allModels('image').filter(m => P.usable(m) && !m.t2iOnly);
  const defImageModel = () => { const ms = imageModels(), cur = settings().model_image; return ms.some(m => m.id === cur) ? cur : (ms.find(m => m.prov === 'site') || ms[0])?.id; };
  async function runImage(modelId, task) {
    const m = P.allModels('image').find(x => x.id === modelId); if (!m) throw new Error('النموذج غير متاح.');
    return P.run(m, { kind: 'image', n: 1, ...task });
  }
  const safeName = (t) => (String(t || '').replace(/[\\/:*?"<>|]+/g, '-').trim() || 'Board');
  function boardDlg() {
    const imgs = (proj?.nodes || []).filter(n => n.media && n.kind !== '3d' && !isVideoNode(n));
    if (!imgs.length) return toast('لا توجد صور في المشروع بعد.', true);
    const res = imgs.filter(n => n.kind !== 'source'), picked = (res.length ? res : imgs).slice(-4).map(n => n.id);
    const list = h('div', { class: 'vs-bpick' }), prev = h('div', { class: 'vs-bprev' });
    const lay = h('select', { class: 'input' }, ...X.LAYOUTS.map(([v, t]) => h('option', { value: v }, t)));
    const pap = h('select', { class: 'input' }, ...X.PAPERS.map(([v, t]) => h('option', { value: v }, t)));
    const tt = h('input', { class: 'input', value: proj.name }), sub = h('input', { class: 'input', placeholder: 'وصف قصير: داخلي — فيلا سكنية — الرياض' }), foot = h('input', { class: 'input', placeholder: 'اسم المكتب أو المصمم' });
    const dark = h('input', { type: 'checkbox' });
    try { foot.value = localStorage.getItem('itq-vz-footer') || ''; } catch { }
    let cv = null, tm = 0;
    const draw = () => { clearTimeout(tm); tm = setTimeout(async () => {
      const blobs = await Promise.all(picked.map(id => S.getMedia(S.nodeOf(proj, id).media)));
      cv = await X.renderBoard({ blobs, layout: lay.value, paper: pap.value, title: tt.value, subtitle: sub.value, footer: foot.value, dark: dark.checked });
      prev.innerHTML = ''; const im = new Image(); im.src = cv.toDataURL('image/jpeg', 0.6); prev.append(im);
    }, 250); };
    const paintList = async () => {
      list.innerHTML = '';
      for (const n of imgs) { const i = picked.indexOf(n.id); list.append(h('button', { type: 'button', class: 'vs-bimg' + (i >= 0 ? ' on' : ''), onclick: () => { i >= 0 ? picked.splice(i, 1) : picked.push(n.id); paintList(); draw(); } }, h('img', { src: await mediaUrl(n.thumb || n.media) }), i >= 0 ? h('b', {}, i + 1) : '')); }
    };
    for (const el of [lay, pap, dark]) el.onchange = draw;
    for (const el of [tt, sub, foot]) el.oninput = () => { try { localStorage.setItem('itq-vz-footer', foot.value); } catch { } draw(); };
    const png = h('button', { type: 'button', class: 'btn' }, ico('download', 16), 'تنزيل PNG');
    const pdf = h('button', { type: 'button', class: 'btn light' }, ico('download', 16), 'تنزيل PDF للطباعة');
    png.onclick = async () => { if (!cv) return; download(await new Promise(r => cv.toBlob(r, 'image/png')), `${safeName(tt.value)}.png`); };
    pdf.onclick = async () => { if (!cv) return; download(await X.boardPdf(cv), `${safeName(tt.value)}.pdf`); };
    modal('لوحة عرض للمشروع', h('div', { class: 'vs-board' }, h('div', {}, h('p', { class: 'muted' }, 'اختر الصور بالترتيب (الأولى هي الرئيسية):'), list,
      h('div', { class: 'vs-2' }, h('label', { class: 'field' }, h('span', {}, 'التخطيط'), lay), h('label', { class: 'field' }, h('span', {}, 'المقاس'), pap)),
      h('label', { class: 'field' }, h('span', {}, 'العنوان'), tt), h('label', { class: 'field' }, h('span', {}, 'الوصف'), sub), h('label', { class: 'field' }, h('span', {}, 'التذييل'), foot),
      h('label', { class: 'check' }, dark, ' خلفية داكنة'), h('div', { class: 'row', style: { gap: '8px', marginTop: '8px' } }, png, pdf)), prev), { wide: true });
    paintList(); draw();
  }

  /* ---------- المشاريع والإعدادات ونافذة البداية ---------- */
  async function projectsDlg() {
    const list = h('div', { class: 'vs-projs' });
    const draw = async () => {
      list.innerHTML = '';
      const all = await S.listProjects();
      if (!all.length) list.append(h('p', { class: 'muted' }, 'لا توجد مشاريع بعد.'));
      for (const p of all) {
        const n = p.nodes.filter(x => x.media).length;
        const exp = h('button', { type: 'button', class: 'btn ghost sm' }, ico('download', 14), 'حفظ ملف');
        exp.onclick = async () => { download(await S.exportProject(p), `${p.name.replace(/[\\/:*?"<>|]+/g, ' ')}.itqviz`); };
        const del = h('button', { type: 'button', class: 'btn ghost sm' }, ico('trash-2', 14));
        del.onclick = async () => { if (!confirm(`حذف المشروع «${p.name}» نهائيًا من هذا الجهاز؟`)) return; await S.deleteProject(p); if (proj?.id === p.id) { proj = null; await drawGraph(); drawPreview(); } draw(); };
        list.append(h('div', { class: 'vs-proj' }, h('button', { type: 'button', class: 'vs-projopen', onclick: async () => { await open(await S.getProject(p.id)); dlg.close(); } }, h('b', {}, p.name), h('small', { class: 'muted' }, `${n} ملف · ${new Date(p.updated).toLocaleString('ar-SA-u-nu-latn')}`)), exp, del));
      }
    };
    const nw = h('button', { type: 'button', class: 'btn' }, ico('plus', 16), 'مشروع جديد');
    nw.onclick = async () => { await open(await S.newProject()); dlg.close(); };
    const imp = h('button', { type: 'button', class: 'btn light' }, ico('upload', 16), 'فتح ملف مشروع (.itqviz)');
    const ii = h('input', { type: 'file', accept: '.itqviz,.zip', class: 'hidden', onchange: async (e) => { const f = e.target.files[0]; if (!f) return; try { await open(await S.importProject(f)); dlg.close(); } catch (er) { toast(er.message, true); } } });
    imp.onclick = () => ii.click();
    const dlg = modal('المشاريع', h('div', {}, h('div', { class: 'row', style: { gap: '8px', marginBottom: '10px' } }, nw, imp, ii), h('p', { class: 'muted' }, 'المشاريع محفوظة على هذا الجهاز، وكل نتيجة تُحفظ فور وصولها. لنقل مشروع إلى جهاز آخر احفظه ملفًا ثم افتحه هناك.'), list), { wide: true });
    draw();
  }
  function settingsDlg() {
    const st = settings();
    const row = (k, label, hint) => { const c = h('input', { type: 'checkbox', checked: !!st[k], onchange: (e) => setSettings({ [k]: e.target.checked }) }); return h('label', { class: 'vs-setrow' }, c, h('span', {}, h('b', {}, label), h('small', { class: 'muted' }, hint))); };
    modal('الإعدادات', h('div', { class: 'vs-settings' },
      row('private', 'الوضع الخاص', 'لا تُرسل أي برومبت كتبته إلى مكتبة البرومبتات المشتركة.'),
      window.itqDesktop ? row('autosave', 'حفظ النتائج تلقائيًا على الجهاز', 'كل صورة أو فيديو يُحفظ في مجلد التنزيلات ← Viz ← اسم المشروع.') : '',
      row('startup', 'إظهار نافذة البداية', 'عرض القوالب والمشاريع الأخيرة عند فتح الأداة.')));
  }
  function startup() {
    const tpl = [['render', 'من الفيوبورت إلى ريندر', 'حوّل لقطة الفيوبورت أو الاسكتش إلى ريندر واقعي', 'wand-sparkles'], ['atmos', 'الوقت والجو', 'نهار، غروب، ليل، مطر، ضباب…', 'sun'], ['staging', 'تأثيث فراغ فارغ', 'أثاث وديكور بطراز تختاره', 'armchair'],
      ['plan', 'من المسقط إلى ريندر', 'منظور أيزومتري أو مسقط ملون', 'map'], ['create', 'إنشاء صورة من النص', 'صف التصميم فيُنشأ من الصفر', 'pencil'], ['mood', 'مطابقة الأجواء', 'انقل إضاءة صورة تعجبك إلى ريندرك', 'contrast']];
    const grid = h('div', { class: 'vs-tpls' });
    for (const [id, t, d, i] of tpl) grid.append(h('button', { type: 'button', class: 'vs-tpl', onclick: async () => { tool = id; kind = 'image'; await open(await S.newProject(t)); dlg.close(); paintAll(); if (id !== 'create') fileIn.click(); } }, ico(i, 26), h('b', {}, t), h('small', { class: 'muted' }, d)));
    const recent = h('div', { class: 'vs-projs' });
    S.listProjects().then(all => all.slice(0, 4).forEach(p => recent.append(h('button', { type: 'button', class: 'vs-projopen', onclick: async () => { await open(p); dlg.close(); } }, h('b', {}, p.name), h('small', { class: 'muted' }, new Date(p.updated).toLocaleDateString('ar-SA-u-nu-latn'))))));
    const hide = h('input', { type: 'checkbox', onchange: (e) => setSettings({ startup: !e.target.checked }) });
    const dlg = modal('ابدأ الإبداع', h('div', {}, h('p', { class: 'muted' }, 'اختر قالبًا، أو افتح مشروعًا سابقًا، أو ابدأ مشروعًا فارغًا.'), grid,
      h('button', { type: 'button', class: 'vs-tpl wide', onclick: async () => { await open(await S.newProject()); dlg.close(); } }, ico('plus', 22), h('b', {}, 'مشروع فارغ')),
      h('h4', {}, 'المشاريع الأخيرة'), recent, h('label', { class: 'check', style: { marginTop: '10px' } }, hide, ' لا تُظهر هذه النافذة مرة أخرى')), { wide: true });
  }

  /* ---------- الرسم العام ---------- */
  function paintAll() {
    paintKinds(); paintTools(); paintModels(); paintLevel(); paintRefs(); paintPrompt(); paintMask(); paintVideo(); paint3d();
    const t = curTool();
    imgOpts.classList.toggle('hidden', kind !== 'image'); vidOpts.classList.toggle('hidden', kind !== 'video'); d3Opts.classList.toggle('hidden', kind !== '3d');
    refField.classList.toggle('hidden', kind !== 'image'); promptField.classList.toggle('hidden', kind === '3d'); lvlField.classList.toggle('hidden', kind === '3d');
    arField.classList.toggle('hidden', tool === 'upscale');
    make.lastChild.textContent = kind === '3d' ? 'إنشاء الموديل' : kind === 'video' ? 'إنشاء الفيديو' : t?.need === 'image' ? 'تنفيذ على الصورة المحددة' : 'إنشاء';
  }
  /* ---------- خيارات الفيديو ---------- */
  const vidOpts = h('div', { class: 'vs-form hidden' });
  const sel_ = (list, val, on) => { const s = h('select', { class: 'input' }, ...list.map(([k, t]) => h('option', { value: k, selected: String(k) === String(val) }, t))); s.onchange = () => on(s.value); return s; };
  function paintVideo() {
    vidOpts.innerHTML = '';
    if (kind !== 'video') return;
    const m = curModel() || {};
    const durs = (m.durations || [5, 10]).map(d => [d, d + ' ثوانٍ']);
    if (!durs.some(d => d[0] === +vo.duration)) vo.duration = durs.reduce((a, d) => Math.abs(d[0] - vo.duration) < Math.abs(a - vo.duration) ? d[0] : a, durs[0][0]);
    if (m.vres && !m.vres.includes(vo.vres)) vo.vres = m.vres.at(-1);
    for (const x of vo.shots) if (!durs.some(d => d[0] === +x.duration)) x.duration = durs[0][0];
    if (vtool === 'flf') {
      const imgs = (proj?.nodes || []).filter(n => n.media && !isVideoNode(n) && n.kind !== '3d' && n.id !== sel);
      const endSel = sel_([['', imgs.length ? 'اختر من اللوحة…' : 'لا توجد صور أخرى في المشروع'], ...imgs.map((n, i) => [n.id, `${i + 1}. ${n.kind === 'source' ? 'مصدر' : n.model?.name || ''} — ${n.toolName || ''}`])], vo.endNode, v => { vo.endNode = v; vo.endBlob = null; paintVideo(); });
      const up = h('input', { type: 'file', accept: 'image/*', class: 'hidden', onchange: (e) => { vo.endBlob = e.target.files[0] || null; vo.endNode = ''; paintVideo(); } });
      vidOpts.append(h('div', { class: 'field' }, h('span', {}, 'لقطة النهاية'), endSel, h('div', { class: 'row', style: { gap: '6px', alignItems: 'center' } }, h('button', { type: 'button', class: 'btn ghost sm', onclick: () => up.click() }, ico('upload', 14), 'أو ارفع صورة'), up, vo.endBlob ? h('small', { class: 'ok-t' }, '✓ ' + vo.endBlob.name) : '')));
      if (!m.endFrame) vidOpts.append(h('p', { class: 'no-t', style: { margin: 0, fontSize: '13px' } }, 'هذا النموذج لا يدعم لقطة النهاية. اختر نموذجًا عليه شارة «بداية ونهاية».'));
    }
    if (vtool === 'shots') {
      const box = h('div', { class: 'vs-shots' });
      vo.shots.forEach((x, i) => {
        const p = h('input', { class: 'input', value: x.prompt, placeholder: `وصف اللقطة ${i + 1} (اختياري)`, oninput: (e) => { x.prompt = e.target.value; } });
        box.append(h('div', { class: 'vs-shot' }, h('b', {}, i + 1), p, sel_(V.CAMERA, x.camera, v => { x.camera = v; }), sel_(durs, x.duration, v => { x.duration = +v; }),
          h('button', { type: 'button', class: 'btn ghost sm', 'aria-label': 'حذف', onclick: () => { vo.shots.splice(i, 1); paintVideo(); } }, '×')));
      });
      const add = h('button', { type: 'button', class: 'btn ghost sm', onclick: () => { if (vo.shots.length < 8) vo.shots.push({ prompt: '', camera: 'auto', duration: durs[0][0] }); paintVideo(); } }, ico('plus', 14), 'لقطة');
      const chain = h('input', { type: 'checkbox', checked: vo.chain, onchange: (e) => { vo.chain = e.target.checked; } });
      vidOpts.append(h('div', { class: 'field' }, h('span', {}, 'اللقطات وزمن كل لقطة'), box, h('div', { class: 'row', style: { gap: '8px', alignItems: 'center', flexWrap: 'wrap' } }, add, h('label', { class: 'check' }, chain, ' كل لقطة تبدأ من آخر إطار في السابقة'))),
        m.multishot ? h('small', { class: 'muted' }, 'هذا النموذج يولّد اللقطات كلها في فيديو واحد متصل (حتى 15 ثانية).') : h('small', { class: 'muted' }, 'تُولَّد اللقطات بالتتابع، وكل لقطة عقدة مستقلة في اللوحة.'));
    } else if (vtool !== 'v2v') {
      vidOpts.append(h('div', { class: 'vs-2' }, h('label', { class: 'field' }, h('span', {}, 'حركة الكاميرا'), sel_(V.CAMERA, vo.camera, v => { vo.camera = v; })), h('label', { class: 'field' }, h('span', {}, 'المدة'), sel_(durs, vo.duration, v => { vo.duration = +v; }))));
    }
    if (vtool !== 'v2v') vidOpts.append(
      h('div', { class: 'vs-2' }, h('label', { class: 'field' }, h('span', {}, 'أسلوب التصوير'), sel_(V.STYLE, vo.style, v => { vo.style = v; })), h('label', { class: 'field' }, h('span', {}, 'العدسة'), sel_(V.LENS, vo.lens, v => { vo.lens = v; }))),
      h('div', { class: 'vs-2' }, h('label', { class: 'field' }, h('span', {}, 'التركيز'), sel_(V.FOCUS, vo.focus, v => { vo.focus = v; })), h('label', { class: 'field' }, h('span', {}, 'سرعة الحركة'), sel_(V.SPEED, vo.speed, v => { vo.speed = v; }))),
      h('div', { class: 'vs-2' }, h('label', { class: 'field' }, h('span', {}, 'نسبة الأبعاد'), sel_([['16:9', '16:9 أفقي'], ['9:16', '9:16 رأسي'], ['1:1', '1:1'], ['21:9', '21:9 سينمائي']], vo.aspect, v => { vo.aspect = v; })),
        m.vres ? h('label', { class: 'field' }, h('span', {}, 'الدقة'), sel_(m.vres.map(r => [r, r]), vo.vres || m.vres.at(-1), v => { vo.vres = v; })) : ''));
    if ((m.badges || []).includes('صوت')) vidOpts.append(h('label', { class: 'check' }, h('input', { type: 'checkbox', checked: vo.audio, onchange: (e) => { vo.audio = e.target.checked; } }), ' صوت طبيعي مع الفيديو'));
    // العناصر المتحركة: تُضاف أو لا، وعددها، وتثبيت شكلها بصورة مرجعية
    const elBox = h('div', { class: 'vs-els' });
    for (const [k, ar] of V.ELEMENTS) {
      const e = vo.elements.find(x => x.k === k);
      const up = h('input', { type: 'file', accept: 'image/*', class: 'hidden', onchange: (ev) => { e.front = ev.target.files[0] || null; e.lock = !!e.front || e.lock; paintVideo(); } });
      elBox.append(h('div', { class: 'vs-el' + (e.on ? ' on' : '') },
        h('label', { class: 'check' }, h('input', { type: 'checkbox', checked: e.on, onchange: (ev) => { e.on = ev.target.checked; paintVideo(); } }), ' ' + ar),
        e.on ? sel_(V.COUNTS, e.count, v => { e.count = v; }) : '',
        e.on ? h('label', { class: 'check', title: 'نفس الشكل في كل اللقطات' }, h('input', { type: 'checkbox', checked: e.lock, onchange: (ev) => { e.lock = ev.target.checked; } }), ' ثابت') : '',
        e.on && e.lock && m.elements ? h('button', { type: 'button', class: 'btn ghost sm', onclick: () => up.click() }, e.front ? '✓ صورته' : 'صورة مرجعية') : '', up));
    }
    vidOpts.append(h('div', { class: 'field' }, h('span', {}, 'العناصر المتحركة'), elBox,
      h('small', { class: 'muted' }, m.elements ? 'لتثبيت شخص أو سيارة بنفس الشكل في كل اللقطات أرفق صورة أمامية له.' : 'تثبيت العناصر بصورة مرجعية متاح مع النماذج التي عليها شارة «عناصر ثابتة»؛ هنا يُثبَّت بالوصف فقط.')));
    if (vtool === 'v2v') vidOpts.append(h('p', { class: 'muted', style: { margin: 0, fontSize: '13px' } }, 'اختر فيديو من اللوحة (أو أضف فيديو من 3 إلى 10 ثوانٍ). «محافظ» = نفس حركة الكاميرا والعناصر مع إعادة الرندر فقط، «متوسط» = يعدّل بعض العناصر، «إبداعي» = زوايا وعناصر جديدة على نفس الفكرة (يفضَّل نموذج «لقطة جديدة من الفيديو»).'));
  }
  /* ---------- خيارات الـ 3D ---------- */
  const d3Opts = h('div', { class: 'vs-form hidden' });
  function paint3d() {
    d3Opts.innerHTML = '';
    if (kind !== '3d') return;
    d3Opts.append(
      h('label', { class: 'check' }, h('input', { type: 'checkbox', checked: o3.pbr, onchange: (e) => { o3.pbr = e.target.checked; } }), ' خامات PBR (لون، خشونة، معدنية، Normal)'),
      h('label', { class: 'field' }, h('span', {}, 'عدد المضلعات'), sel_([['', 'تلقائي'], ['10000', 'خفيف (10 آلاف)'], ['50000', 'متوسط (50 ألف)'], ['150000', 'عالٍ (150 ألف)'], ['500000', 'عالٍ جدًا (500 ألف)']], o3.faces, v => { o3.faces = v; })),
      h('label', { class: 'check' }, h('input', { type: 'checkbox', checked: o3.quad, onchange: (e) => { o3.quad = e.target.checked; } }), ' شبكة رباعية (Quad) أسهل للتعديل في ماكس'),
      h('p', { class: 'muted', style: { margin: 0, fontSize: '13px' } }, 'اختر صورة لعنصر واحد واضح (كرسي، مزهرية، تمثال، سيارة) بخلفية بسيطة. تُنزَّل النتيجة GLB، ويمكن تحويلها إلى OBJ بخاماتها مع سكربت استيراد لماكس من زر «تنزيل لماكس».'));
  }
  const arField = h('label', { class: 'field' }, h('span', {}, 'نسبة الأبعاد'), arSel);
  const imgOpts = h('div', { class: 'vs-form' }, h('div', { class: 'vs-2' }, h('label', { class: 'field' }, h('span', {}, 'الدقة'), resSel), arField), h('label', { class: 'field' }, h('span', {}, 'عدد النسخ'), nSel), maskRow);
  const lvlField = h('div', { class: 'field' }, h('span', {}, 'مستوى الإبداع'), lvlSeg, lvlHint);
  const refField = h('div', { class: 'field' }, h('span', {}, 'صور مرجعية (اختياري)'), refBox, refIn);
  const promptField = h('div', { class: 'field' }, h('span', {}, 'البرومبت'), pSeg, pArea);
  const imgPanel = h('div', { class: 'vs-form' },
    h('label', { class: 'field' }, h('span', {}, 'الأداة'), toolSel),
    h('label', { class: 'field' }, h('span', {}, 'النموذج'), modelSel), modelInfo,
    imgOpts, vidOpts, d3Opts, lvlField, refField, promptField, make, note);

  const projBtn = h('button', { type: 'button', class: 'btn light sm' }, ico('folder-open', 15), 'المشاريع');
  projBtn.onclick = projectsDlg;
  const saveBtn = h('button', { type: 'button', class: 'btn light sm' }, ico('save', 15), 'حفظ ملف');
  saveBtn.onclick = async () => { if (!proj) return toast('لا يوجد مشروع مفتوح.', true); download(await S.exportProject(proj), `${proj.name.replace(/[\\/:*?"<>|]+/g, ' ')}.itqviz`); };
  const setBtn = h('button', { type: 'button', class: 'btn ghost sm', 'aria-label': 'الإعدادات' }, ico('settings', 16));
  setBtn.onclick = settingsDlg;
  const boardBtn = h('button', { type: 'button', class: 'btn light sm' }, ico('layout-grid', 15), 'لوحة عرض');
  boardBtn.onclick = () => proj ? boardDlg() : toast('افتح مشروعًا أولًا.', true);
  const addSm = h('button', { type: 'button', class: 'btn light sm' }, ico('upload', 15), 'إضافة صورة');
  addSm.onclick = () => fileIn.click();

  root.append(h('div', { class: 'vs-app' },
    h('div', { class: 'vs-top' }, ico('sparkles', 20), title, h('div', { class: 'vs-topbtns' }, addSm, projBtn, saveBtn, boardBtn, accBtn, setBtn), fileIn),
    h('div', { class: 'vs-main' },
      h('div', { class: 'vs-left' }, canvas, arrangeBtn),
      h('aside', { class: 'vs-side' }, h('div', { class: 'vs-pv' }, preview, pvBar), kindTabs, imgPanel))));

  paintAll();
  refreshModels();
  // فتح آخر مشروع أو نافذة البداية
  let last = null; try { last = localStorage.getItem('itq-vz-last'); } catch { }
  const lp = last && await S.getProject(last);
  if (lp) await open(lp); else drawPreview();
  // لقطات قادمة من 3ds Max عبر «أرسل اللقطة إلى Viz» (برنامج سطح المكتب 1.2 فأحدث)
  const dk = window.itqDesktop;
  if (dk?.takeInbox) {
    const MIME = { png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg', webp: 'image/webp', bmp: 'image/bmp' };
    const pull = async () => {
      if (!root.isConnected) return;
      const got = await dk.takeInbox().catch(() => []); if (!got.length) return;
      await addFiles(got.map(f => new File([f.data], f.name, { type: MIME[f.name.split('.').pop().toLowerCase()] || 'image/png' })));
      toast(got.length > 1 ? `وصلت ${got.length} لقطات من 3ds Max.` : 'وصلت لقطة من 3ds Max — اختر الأداة واضغط «إنشاء».', false, 6000);
    };
    const off = dk.onInbox(() => { if (!root.isConnected) return off?.(); pull(); });
    pull();
  }
  if (settings().startup && !lp?.nodes?.length && !dk?.takeInbox) startup();
  else if (settings().startup && !lp?.nodes?.length) setTimeout(() => { if (!proj?.nodes?.length && root.isConnected) startup(); }, 600);
}
