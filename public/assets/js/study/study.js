// أداة «دراسة المبنى من الصور»: تحلل صور مبنى من زاوية أو أكثر، وتفككه إلى كتل بمقاساتها الحقيقية،
// وتعرض نسبة التطابق وما ينقصها من صور، ثم تُخرج ملف ‎.itqb‎ يبنيه ITQ Building داخل 3ds Max من أول مرة.
import { h, ico, toast, download, trackUse, field, select } from '../ui.js';
import { aiPicker, canvasToPayload, AiError, aiStatus } from '../ai-tools.js';
import { fuse, refine, projectModel, cornerNames, mergeCoplanar, unshareEdges } from './geom.js';
import { STUDY_PROMPT } from './prompt.js';
import { estimateDepth, analyzeDepth } from './depth.js';
import { rectify, faceAreaPx, detectZones, detectRhythm, sameColor } from './facade.js';

const SK = 'itq-study';
const STYLES = [['Modern', 'حديث'], ['Classic', 'كلاسيكي'], ['Islamic / Arabic', 'إسلامي / عربي'], ['Mediterranean', 'متوسطي'], ['Roman', 'روماني'], ['Pharaonic (Ancient Egyptian)', 'فرعوني'], ['Brutalist', 'وحشي (بروتالي)'], ['High-tech', 'هاي تك'], ['Neo-futurist', 'مستقبلي'], ['Japanese', 'ياباني'], ['East Asian (Thai / Chinese)', 'شرق آسيوي'], ['Tropical', 'استوائي'], ['Scandinavian', 'إسكندنافي']];
const TYPES = [['General', 'عام'], ['Villa', 'فيلا'], ['Residential block', 'عمارة سكنية'], ['Office tower', 'برج مكاتب'], ['Commercial', 'تجاري'], ['Hotel', 'فندق'], ['Mosque', 'مسجد'], ['Church', 'كنيسة'], ['Temple', 'معبد'], ['University', 'جامعة'], ['Hospital', 'مستشفى'], ['School', 'مدرسة'], ['Museum', 'متحف'], ['Library', 'مكتبة'], ['Theatre / cultural centre', 'مسرح / مركز ثقافي'], ['Government building', 'مبنى حكومي'], ['Mall', 'مول'], ['Station', 'محطة'], ['Sports centre', 'مركز رياضي'], ['Restaurant / cafe', 'مطعم / مقهى'], ['Bank', 'بنك'], ['Warehouse', 'مستودع']];
const KINDS = [['block', 'كتلة (أي مسقط)'], ['cylinder', 'أسطوانة'], ['dome', 'قبة'], ['cone', 'مخروط'], ['pyramid', 'هرم'], ['vault', 'قبو (نصف أسطوانة)']];
const ROOFS = [['flat', 'مسطح'], ['terrace', 'تراس'], ['green', 'أخضر'], ['gable', 'جملون'], ['hip', 'جمالوني رباعي'], ['shed', 'مائل باتجاه واحد'], ['pyramid', 'هرمي'], ['dome', 'قبة'], ['vault', 'قبو']];
const FACADES = [[1, 'نوافذ منفصلة'], [2, 'شرائط أفقية'], [3, 'حائط ستائري زجاجي'], [4, 'فتحات رأسية ضيقة'], [5, 'شطرنجية'], [6, 'عشوائية'], [7, 'مصمتة'], [8, 'نوافذ مقوسة'], [9, 'زجاج من الأرض للسقف'], [10, 'نوافذ فرنسية طويلة']];
const VIEWS = [['front', 'أمامية'], ['front-right', 'ركن: أمامية + يمين'], ['front-left', 'ركن: يسار + أمامية'], ['right', 'جانبية يمنى'], ['left', 'جانبية يسرى'], ['back', 'خلفية'], ['back-right', 'ركن: يمنى + خلفية'], ['back-left', 'ركن: خلفية + يسرى'], ['aerial', 'علوية / مرتفعة'], ['detail', 'تفصيلة قريبة']];
const VIEW_FACES = { front: ['front'], 'front-right': ['front', 'right'], 'front-left': ['left', 'front'], right: ['right'], left: ['left'], back: ['back'], 'back-right': ['right', 'back'], 'back-left': ['back', 'left'], aerial: ['front', 'right'], detail: [] };
const FACE_AR = { front: 'أمامي', right: 'يمين', back: 'خلفي', left: 'يسار' };
const WHAT = [['h', 'الارتفاع'], ['w', 'العرض (الواجهة الأمامية)'], ['d', 'العمق (الواجهة الجانبية)']];
const COLORS = ['#e11d48', '#2563eb', '#16a34a', '#d97706', '#7c3aed', '#0891b2', '#db2777', '#65a30d', '#ea580c', '#4f46e5'];
const BLOCKISH = ['block', 'cylinder'];

let uid = 1;
const nid = (p) => p + (uid++).toString(36) + Math.random().toString(36).slice(2, 5);

export async function renderStudy(root) {
  trackUse('building-study');
  const S = { photos: [], parts: [], known: [], style: 'Modern', type: 'General', sub: '', settings: {}, requests: [], ai: null, res: null };
  let cur = null, curPart = null, tool = 'edge';

  /* ---------- البنية ---------- */
  const steps = h('div', { class: 'bs-steps' });
  const body = h('div', { class: 'bs-body' });
  root.append(h('div', { class: 'bs-app' }, h('div', { class: 'bs-intro' },
    h('b', {}, 'كيف تعمل؟ '), 'ارفع صورة أو أكثر للمبنى (كل زاوية جديدة تزيد الدقة). يقترح الذكاء الاصطناعي تفكيكه إلى كتل وأماكن أركانها، فتضبط النقاط بالسحب، ثم تحسب الأداة المقاسات الحقيقية من المنظور وتدمج الزوايا، وتعرض نسبة التطابق وما ينقصها، وتُخرج ملفًا يُبنى في 3ds Max كما هو.'), steps, body));
  const STEP = [['photos', 'الصور', 'images'], ['parts', 'الكتل', 'boxes'], ['mark', 'تحديد الأركان', 'crosshair'], ['result', 'النتيجة والتطابق', 'gauge'], ['facades', 'الواجهات والكسوة', 'layers'], ['export', 'التصدير إلى الماكس', 'download']];
  let step = 'photos';
  const go = (s) => { step = s; paintSteps(); paint(); };
  function paintSteps() {
    steps.innerHTML = '';
    STEP.forEach(([id, t, ic], i) => steps.append(h('button', { type: 'button', class: 'bs-step' + (id === step ? ' on' : ''), onclick: () => go(id) }, h('span', { class: 'n' }, String(i + 1)), ico(ic, 16), t)));
  }
  function paint() {
    body.innerHTML = '';
    try { ({ photos: pPhotos, parts: pParts, mark: pMark, result: pResult, facades: pFacades, export: pExport })[step](); }
    catch (e) {
      // خطأ في خطوة لا يترك الصفحة فارغة: رسالته ظاهرة، وما سبقه محفوظ
      console.error(e);
      body.append(h('div', { class: 'note' }, h('b', {}, 'تعذّر عرض هذه الخطوة بسبب خطأ في الحساب. '), 'بياناتك محفوظة؛ ارجع إلى «تحديد الأركان» وراجع النقاط، أو أرسل هذه الرسالة لإصلاحها:',
        h('pre', { class: 'bs-pre' }, String(e && e.stack || e).split('\n').slice(0, 4).join('\n'))),
        h('div', { class: 'bs-row' }, h('button', { class: 'btn light', onclick: () => go('mark') }, ico('arrow-right', 16), 'تحديد الأركان')));
    }
  }

  /* ---------- ١) الصور ---------- */
  const picker = aiPicker('building-study', { note: 'الصور تُرسل للتحليل فقط ولا تُحفظ.' });
  function pPhotos() {
    const inp = h('input', { type: 'file', accept: 'image/*', multiple: true, class: 'hidden' });
    inp.onchange = async () => { for (const f of inp.files) await addPhoto(f); inp.value = ''; paint(); };
    const dz = h('div', { class: 'dropzone' }, h('button', { type: 'button', class: 'big', onclick: () => inp.click() }, ico('upload', 22), 'أضف صور المبنى'), h('p', {}, 'صورة واحدة تكفي للبداية، وصورة من كل ركن تعطي أعلى دقة. أفضلها: صورة لركن يظهر فيها وجهان، وأخرى للركن المقابل، وصورة مرتفعة للسقف، وصور قريبة للمدخل والنوافذ والزخارف.'), inp);
    dz.ondragover = (e) => { e.preventDefault(); dz.classList.add('drag'); }; dz.ondragleave = () => dz.classList.remove('drag');
    dz.ondrop = async (e) => { e.preventDefault(); dz.classList.remove('drag'); for (const f of e.dataTransfer.files) if (f.type.startsWith('image/')) await addPhoto(f); paint(); };
    const grid = h('div', { class: 'bs-ph-grid' });
    for (const p of S.photos) {
      const v = select(VIEWS, p.view); v.onchange = () => { p.view = v.value; for (const m of p.marks) if (kindOf(m.part) === 'block') m.faces = facesFor(p, m.edges.length); };
      const det = h('input', { class: 'input', placeholder: 'تفصيلة ماذا؟ (المدخل، النوافذ، القبة…)', value: p.detail || '' }); det.oninput = () => p.detail = det.value;
      // المبنى المطلوب: نقرة على الصورة تحدده، فيُستبعد ما حوله من مبانٍ متلاصقة
      const pic = h('div', { class: 'bs-ph-pic', title: 'اضغط على المبنى المطلوب' }, h('img', { src: p.url }));
      if (p.target) pic.append(h('span', { class: 'bs-ph-tg', style: `left:${p.target[0] / p.w * 100}%;top:${p.target[1] / p.h * 100}%` }));
      pic.onclick = (e) => { const r = pic.getBoundingClientRect(), im = pic.querySelector('img'); const k = Math.max(r.width / p.w, r.height / p.h), ox = (r.width - p.w * k) / 2, oy = (r.height - p.h * k) / 2; p.target = [Math.round((e.clientX - r.left - ox) / k), Math.round((e.clientY - r.top - oy) / k)]; save(); paint(); };
      grid.append(h('div', { class: 'bs-ph' }, pic, h('div', { class: 'bs-ph-ctl' }, v, p.view === 'detail' ? det : null,
        h('small', { class: 'muted' }, p.target ? 'حُدد المبنى المطلوب ✓ (انقر لتغييره)' : 'اختياري: انقر على المبنى المطلوب إن كان بجواره مبانٍ أخرى'),
        h('small', { class: 'muted' }, `${p.w}×${p.h} · ${p.marks.reduce((s, m) => s + m.edges.length, 0)} ركنًا محددًا`),
        h('button', { class: 'btn ghost sm', onclick: () => { S.photos = S.photos.filter(x => x !== p); paint(); } }, ico('trash-2', 14), 'حذف'))));
    }
    const aiBtn = h('button', { class: 'btn primary', disabled: !S.photos.length }, ico('wand-sparkles', 18), 'حلّل الصور وفكّك المبنى');
    aiBtn.onclick = () => analyse(aiBtn);
    const ld = h('input', { type: 'file', accept: '.json,application/json', class: 'hidden' });
    ld.onchange = async () => { const f = ld.files[0]; ld.value = ''; if (!f) return; try { const d = JSON.parse(await f.text()); loadDump(d); toast('فُتحت الدراسة: أضف صورها نفسها (بالأسماء نفسها) لتعود عليها علاماتها.'); paint(); } catch (e) { toast('ملف دراسة غير صالح.', true); } };
    const open = h('button', { class: 'btn ghost sm', onclick: () => ld.click() }, ico('folder-open', 16), 'افتح دراسة محفوظة');
    const cp = h('button', { class: 'btn light', onclick: async () => { try { await navigator.clipboard.writeText(STUDY_PROMPT); toast('نُسخ البرومت: الصقه في ChatGPT أو غيره مع صور المبنى، ثم انسخ الرد كاملًا والصقه في «ألصق تحليلًا جاهزًا».'); } catch { download(STUDY_PROMPT, 'ITQ_building_prompt.txt', 'text/plain'); } } }, ico('copy', 16), 'انسخ البرومت');
    const paste = h('button', { class: 'btn light', disabled: !S.photos.length, onclick: pasteDialog }, ico('clipboard-list', 16), 'ألصق تحليلًا جاهزًا (من ChatGPT مثلًا)');
    const manual = h('button', { class: 'btn light', disabled: !S.photos.length, onclick: () => { if (!S.parts.length) addPart({ main: true, name: 'الكتلة الرئيسية' }); go('parts'); } }, ico('pencil', 16), 'أكمل يدويًا دون ذكاء اصطناعي');
    const local = h('button', { class: 'btn light', disabled: !S.photos.length, title: 'يقدّر عمق كل صورة على جهازك (يُحمَّل نموذج صغير مرة واحدة)، ثم يفصل الكتل ويحدد أركانها لتراجعها.' }, ico('cpu', 16), 'حلّل على جهازي دون اشتراك');
    local.onclick = () => analyseLocal(local);
    // طرق التحليل كلها في مكان واحد؛ كل طريقة تنتهي إلى الكتل وأركانها، ثم المراجعة والتعديل اليدوي
    const method = (icn, title, desc, ...ctl) => h('div', { class: 'bs-method' }, h('div', { class: 'bs-method-h' }, ico(icn, 20), h('b', {}, title)), h('p', { class: 'muted' }, desc), ...ctl);
    const methods = S.photos.length ? h('div', { class: 'bs-card' }, h('b', {}, 'اختر طريقة التحليل'), h('div', { class: 'bs-methods' },
      method('wand-sparkles', 'ذكاء اصطناعي في الموقع', 'أدق تفكيك للطراز والكتل والسقوف من الصور، ويقترح المقاسات. يحتاج رصيد التحليل في الموقع.', picker.el, h('div', { class: 'bs-row' }, aiBtn)),
      method('cpu', 'على جهازي دون اشتراك', 'يقدّر عمق كل صورة داخل متصفحك (نموذج صغير يُحمَّل مرة واحدة)، ثم يفصل الكتل ويحدد أركانها. الأنسب لصورة واضحة يظهر فيها المبنى كاملًا أمام السماء.', h('div', { class: 'bs-row' }, local)),
      method('clipboard-list', 'محرك خارجي (ChatGPT وغيره)', 'لمن عنده اشتراك في محرك آخر.', h('ol', { class: 'bs-steps-list' }, h('li', {}, 'اضغط «انسخ البرومت».'), h('li', {}, 'في المحرك: أرفق صور المبنى نفسه، والصق البرومت، وأرسله.'), h('li', {}, 'انسخ الرد كاملًا، ثم اضغط «ألصق تحليلًا جاهزًا» هنا والصور نفسها مرفوعة بالترتيب نفسه.')), h('div', { class: 'bs-row' }, cp, paste)),
      method('box', 'مولّد ثلاثي الأبعاد على جهازك (Hunyuan3D)', 'لمن عنده كرت شاشة NVIDIA بذاكرة 8 جيجابايت: يصنع مجسمًا كاملًا من صورة، ويحوّله البلجن إلى كتل ITQ مباشرة.', h('ol', { class: 'bs-steps-list' }, h('li', {}, 'شغّل ', h('bdi', { dir: 'ltr' }, 'Hunyuan3D'), ' بوضع ', h('bdi', { dir: 'ltr' }, 'API 2.0'), '.'), h('li', {}, 'في الماكس افتح أداة ', h('bdi', { dir: 'ltr' }, 'Building from a description file'), '، واكتب الارتفاع الحقيقي للمبنى، ثم اضغط ', h('bdi', { dir: 'ltr' }, 'A photo into a building'), '.'), h('li', {}, 'أو صدّر المجسم من أي مولّد (GLB أو OBJ) واضغط ', h('bdi', { dir: 'ltr' }, 'Import a mesh file and rebuild'), '.'))),
      method('pencil', 'يدويًا', 'تحدد الكتل وأركانها بنفسك على الصور.', h('div', { class: 'bs-row' }, manual)))) : null;
    body.append(...[h('div', { class: 'bs-row' }, h('span', { class: 'spacer' }), open, ld), S.pending?.length ? h('div', { class: 'note' }, 'بانتظار صور الدراسة المحفوظة: ' + S.pending.map(p => p.name).join('، ')) : null, dz, grid, methods, S.ai?.notes ? h('div', { class: 'note' }, S.ai.notes) : null].filter(Boolean));
  }
  // البعد البؤري من بيانات الكاميرا (EXIF) إن وُجد: FocalLengthIn35mmFilm، فيصبح المنظور مقيسًا لا مقدّرًا. صورة لواجهة واحدة
  // لا يُحسب بعدها البؤري من نقاط التلاشي، فبدونه تتمدد العروض أو تنكمش.
  async function exifF35(file) {
    try {
      const b = new DataView(await file.slice(0, 131072).arrayBuffer());
      if (b.getUint16(0) !== 0xFFD8) return null;
      let o = 2;
      while (o + 4 < b.byteLength) {
        const mk = b.getUint16(o), len = b.getUint16(o + 2);
        if (mk === 0xFFE1 && b.getUint32(o + 4) === 0x45786966) {
          const t = o + 10, le = b.getUint16(t) === 0x4949, u16 = (x) => b.getUint16(x, le), u32 = (x) => b.getUint32(x, le);
          const ifd = (start) => { const n = u16(start), out = {}; for (let i = 0; i < n; i++) { const e = start + 2 + i * 12; out[u16(e)] = e; } return out; };
          const i0 = ifd(t + u32(t + 4)); if (!i0[0x8769]) return null;
          const ex = ifd(t + u32(i0[0x8769] + 8));
          if (ex[0xA405]) { const v = u16(ex[0xA405] + 8); if (v > 8 && v < 400) return v; }
          return null;
        }
        if ((mk & 0xFF00) !== 0xFF00) break; o += 2 + len;
      }
    } catch { }
    return null;
  }
  async function addPhoto(file) {
    const f35 = await exifF35(file);
    const url = URL.createObjectURL(file);
    const img = await new Promise((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = rej; i.src = url; });
    const p = { id: nid('p'), url, img, w: img.naturalWidth, h: img.naturalHeight, focal: f35 ? Math.max(img.naturalWidth, img.naturalHeight) * f35 / 36 : undefined, view: S.photos.length ? 'front-left' : 'front-right', marks: [], name: file.name };
    // صورة من دراسة محفوظة: تعود إليها زاويتها وعلاماتها
    const pd = S.pending?.find(q => q.name === file.name);
    if (pd) { p.view = pd.view; p.detail = pd.detail; if (pd.target) p.target = [pd.target[0] * p.w / (pd.w || p.w), pd.target[1] * p.w / (pd.w || p.w)]; if (pd.extent) p.extent = pd.extent.map(x => x * p.w / (pd.w || p.w)); const k = p.w / (pd.w || p.w); p.marks = (pd.marks || []).map(m => ({ ...m, edges: (m.edges || []).map(e => ({ b: e.b && [e.b[0] * k, e.b[1] * k], t: e.t && [e.t[0] * k, e.t[1] * k] })), pts: (m.pts || []).map(q => [q[0] * k, q[1] * k]) })); S.pending = S.pending.filter(q => q !== pd); }
    S.photos.push(p);
  }

  /* ---------- التحليل بالذكاء الاصطناعي ---------- */
  async function analyse(btn) {
    if (!picker.isAi) { toast('اختر Gemini أو Claude من «طريقة المعالجة»، أو أكمل يدويًا.', true); return; }
    btn.disabled = true; const old = btn.innerHTML; btn.innerHTML = 'جارٍ التحليل… (قد يستغرق دقيقة)';
    try {
      const images = [];
      for (const p of S.photos.slice(0, 6)) { const c = document.createElement('canvas'); c.width = p.w; c.height = p.h; c.getContext('2d').drawImage(p.img, 0, 0); images.push(await canvasToPayload(c, 1400, 0.82)); }
      const r = await fetch('/api/vision', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ task: 'building', provider: picker.value, params: { n: images.length, views: S.photos.slice(0, 6).map(p => p.view), targets: S.photos.slice(0, 6).map(p => p.target ? [Math.round(p.target[0] / p.w * 1000), Math.round(p.target[1] / p.h * 1000)] : null) }, image: images[0], images }) });
      const d = await r.json().catch(() => ({}));
      if (!r.ok) { if (d.unavailable || d.limit) aiStatus(true); throw new AiError(d.error || 'تعذّر التحليل.'); }
      applyAi(d.data || {});
      toast('تم التحليل: راجع الكتل ثم اضبط الأركان على الصور.');
      go('parts');
    } catch (e) { toast(e.message, true); }
    finally { btn.disabled = false; btn.innerHTML = old; }
  }
  /* التحليل المحلي: عمق كل صورة على الجهاز، ثم الكتل وأركانها منه (depth.js). الكتل من الصورة التي ظهر فيها أكثرها،
     ثم تُطابق كتل الصور الأخرى بها بترتيبها: الطبقة (ما تقف عليه) ثم المساحة. */
  async function analyseLocal(btn) {
    const used = S.photos.filter(p => p.view !== 'detail');
    if (!used.length) { toast('أضف صورة للمبنى (غير التفصيلات القريبة).', true); return; }
    if (S.parts.length && S.photos.some(p => p.marks.length) && !confirm('سيحل التحليل المحلي محل الكتل والعلامات الحالية. أتابع؟')) return;
    btn.disabled = true; const old = btn.innerHTML;
    try {
      const res = [];
      for (const [i, p] of used.entries()) {
        btn.textContent = `تقدير العمق: الصورة ${i + 1} من ${used.length}…`;
        const d = await estimateDepth(p.url, (f) => { btn.textContent = `تحميل نموذج العمق (مرة واحدة)… ${Math.round(f * 100)}٪`; });
        const a = analyzeDepth(d.D, d.W, d.H);
        const kx = p.w / d.W, ky = p.h / d.H;
        const lv = (q, seen = 0) => q.on < 0 || seen > 8 ? 0 : 1 + lv(a.parts[q.on], seen + 1);
        const ps = a.parts.map((q, j) => ({ j, on: q.on, level: lv(q), area: q.area, edges: q.edges.map(e => ({ b: [e.b[0] * kx, e.b[1] * ky], t: [e.t[0] * kx, e.t[1] * ky] })) }));
        ps.sort((x, y) => x.level - y.level || y.area - x.area);
        res.push({ p, ps });
      }
      const ref = res.reduce((m, r) => r.ps.length > m.ps.length ? r : m, res[0]);
      if (!ref.ps.length) throw new Error('لم يُعثر على مبنى واضح في الصور: جرّب صورة يظهر فيها المبنى كاملًا أمام السماء، أو حدّد يدويًا.');
      S.parts = []; S.known = []; S.res = null;
      const ids = {};
      ref.ps.forEach((q, i) => { const pt = addPart({ name: i === 0 ? 'الكتلة الرئيسية' : 'كتلة ' + (i + 1), main: i === 0 }); ids[q.j] = pt.id; });
      ref.ps.forEach((q) => { if (q.on >= 0 && ids[q.on]) S.parts.find(x => x.id === ids[q.j]).on = ids[q.on]; });
      const order = ref.ps.map(q => ids[q.j]);
      for (const r of res) {
        r.p.marks = [];
        r.ps.forEach((q, i) => {
          // the same layer and rank as in the reference photo
          const same = ref.ps.filter(x => x.level === q.level), mine = r.ps.filter(x => x.level === q.level), k = mine.indexOf(q);
          const pid = r === ref ? order[i] : (same[k] ? ids[same[k].j] : null);
          if (!pid) return;
          const mk = { part: pid, edges: q.edges.slice(0, 3), faces: facesFor(r.p, Math.min(3, q.edges.length)), occB: q.on >= 0 };
          sanitizeMark(mk, r.p); r.p.marks.push(mk);
        });
      }
      save();
      toast(`وُجدت ${S.parts.length} كتلة. راجعها، ثم في «تحديد الأركان» اضغط «التقط الأركان لكل النقاط» واسحب ما يلزم، وأدخل مقاسًا حقيقيًا واحدًا على الأقل (ارتفاع المبنى مثلًا).`);
      go('parts');
    } catch (e) { toast((e && e.message) || 'تعذّر التحليل المحلي.', true); }
    finally { btn.disabled = false; btn.innerHTML = old; }
  }
  // تحليل جاهز من خارج الموقع: يُلصق نصه (يُنظَّف مما يضيفه النسخ من المحررات)
  function pasteDialog() {
    const ta = h('textarea', { class: 'input', rows: 12, dir: 'ltr', placeholder: '{ "style": ..., "parts": [...], "photos": [...] }' });
    const ok = h('button', { class: 'btn primary' }, 'طبّق التحليل'), no = h('button', { class: 'btn ghost' }, 'إلغاء');
    const box = h('div', { class: 'bs-card' }, h('b', {}, 'ألصق هنا رد التحليل (JSON) لهذه الصور نفسها وبترتيبها نفسه'), ta, h('div', { class: 'bs-row' }, ok, no));
    body.prepend(box); ta.focus();
    no.onclick = () => box.remove();
    ok.onclick = () => {
      try { applyAi(parseLoose(ta.value)); toast('طُبّق التحليل: راجع الكتل ثم اضبط الأركان على الصور.'); go('parts'); }
      catch (e) { toast('لم أفهم النص: ' + e.message, true); }
    };
  }
  function parseLoose(t) {
    let s = String(t).replace(/&#x20;/g, ' ').replace(/&nbsp;/g, ' ').replace(/\\\r?\n/g, '\n').replace(/\\$/gm, '');
    s = s.replace(/```(json)?/g, '');
    const i = s.indexOf('{'), j = s.lastIndexOf('}');
    if (i < 0 || j < i) throw new Error('لا يوجد JSON');
    s = s.slice(i, j + 1).replace(/[\u201c\u201d]/g, '"').replace(/,\s*([}\]])/g, '$1');
    return JSON.parse(s);
  }
  // صورة واحدة لا يظهر فيها من الكتلة المتعامدة أكثر من وجهين متجاورين (ثلاثة أركان)
  const PAIRS = [['left', 'front'], ['front', 'right'], ['right', 'back'], ['back', 'left']];
  function sanitizeMark(mk, ph) {
    if (mk.edges.length > 3) mk.edges = mk.edges.slice(0, 3);
    const n = mk.edges.length - 1;
    let f = (mk.faces || []).slice(0, n);
    const okPair = n < 2 || PAIRS.some(([a, b]) => f[0] === a && f[1] === b);
    if (f.length !== n || !okPair || f.some(x => !FACE_AR[x])) f = facesFor(ph, mk.edges.length);
    mk.faces = f;
    // الحافة: الأعلى فوق الأسفل
    for (const e of mk.edges) if (e.b && e.t && e.t[1] > e.b[1]) { const q = e.b; e.b = e.t; e.t = q; }
    // وجهان على خط أقدام واحد هما واجهة واحدة، لا ركن
    mergeCoplanar(mk, ph);
    return mk;
  }
  /* حافة خارج حدود المبنى المطلوب (دخل فيها مبنى مجاور): تُنقل إلى حد المبنى على خطّي أسفل الوجه وأعلاه، وتُحذف حافة
     صارت مكررة. هكذا لا يُقاس المبنى بعرض جيرانه. */
  function clampToExtent(mk, ext) {
    const [x0, x1] = ext, tol = 0.01 * (x1 - x0);
    const at = (a, b, x) => (b[0] === a[0] ? a[1] : a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]));
    const E = mk.edges;
    for (let i = 0; i < E.length; i++) {
      const e = E[i], x = e.b[0];
      if (x >= x0 - tol && x <= x1 + tol) continue;
      const lim = x < x0 ? x0 : x1, n = E[i + (i + 1 < E.length ? 1 : -1)]; if (!n) continue;
      E[i] = { b: [lim, at(e.b, n.b, lim)], t: [lim, at(e.t, n.t, lim)] };
    }
    for (let i = E.length - 1; i > 0; i--) if (Math.abs(E[i].b[0] - E[i - 1].b[0]) < tol) { E.splice(i, 1); if (mk.faces?.length) mk.faces.splice(Math.min(i - 1, mk.faces.length - 1), 1); }
    return mk;
  }
  function applyAi(a) {
    S.ai = a;
    const pickName = (list, v) => { if (!v) return null; const t = String(v).toLowerCase(); const m = list.find(([k, ar]) => k.toLowerCase() === t || ar === v) || list.find(([k]) => k.toLowerCase().startsWith(t) || t.startsWith(k.toLowerCase().split(' ')[0])); return m ? m[0] : null; };
    S.style = pickName(STYLES, a.style) || S.style; S.type = pickName(TYPES, a.type) || S.type; S.sub = a.sub || '';
    S.parts = [];
    const idMap = {};
    for (const q of a.parts || []) {
      const p = addPart({ name: q.name || ('كتلة ' + (S.parts.length + 1)), kind: KINDS.some(k => k[0] === q.kind) ? q.kind : 'block', main: !!q.main, roof: ROOFS.some(r => r[0] === q.roof) ? q.roof : 'flat', pitch: +q.pitch || '', floors: +q.floors || '', facade: +q.facade || '', bays: +q.bays || '', winw: +q.winw || '', est: { w: +q.w || null, d: +q.d || null, h: +q.h || null, r: +q.r || null, cx: q.cx != null ? +q.cx : null, cy: q.cy != null ? +q.cy : null, z0: +q.z0 || 0 } });
      idMap[q.id ?? p.id] = p.id;
    }
    (a.parts || []).forEach((q, i) => { if (q.on != null && idMap[q.on]) S.parts[i].on = idMap[q.on]; });
    if (S.parts.length && !S.parts.some(p => p.main)) S.parts[0].main = true;
    for (const ph of a.photos || []) {
      const p = S.photos[ph.index]; if (!p) continue;
      if (VIEWS.some(v => v[0] === ph.view)) p.view = ph.view;
      p.extent = Array.isArray(ph.extent) && ph.extent.length === 2 && +ph.extent[1] > +ph.extent[0] ? [ph.extent[0] / 1000 * p.w, ph.extent[1] / 1000 * p.w] : null;
      p.marks = [];
      for (const m of ph.marks || []) {
        const pid = idMap[m.part]; if (!pid) continue;
        const sc = (q) => Array.isArray(q) && q.length >= 2 ? [q[0] / 1000 * p.w, q[1] / 1000 * p.h] : null;
        const k = kindOf(pid);
        if (BLOCKISH.includes(k)) {
          const edges = (m.edges || []).map(e => ({ b: sc(e.b), t: sc(e.t) })).filter(e => e.b && e.t);
          if (edges.length) {
            const mk = { part: pid, edges, faces: k === 'block' ? (m.faces || []).filter(f => FACE_AR[f]) : [] };
            if (k === 'block' && p.extent) clampToExtent(mk, p.extent);
            if (k === 'block') sanitizeMark(mk, p); else mk.edges = mk.edges.slice(0, 2);
            p.marks.push(mk);
          }
        } else {
          const pts = (m.pts || []).map(sc).filter(Boolean).slice(0, 3);
          if (pts.length) p.marks.push({ part: pid, pts, edges: [] });
        }
      }
    }
    S.known = (a.known_guess || []).filter(k => idMap[k.part] && ['w', 'd', 'h'].includes(k.what) && +k.value > 0).map(k => ({ part: idMap[k.part], what: k.what, value: +k.value, why: k.why || '', guess: true }));
    S.settings = a.settings || {};
    S.requests = (a.requests || []).map(r => ({ what: r.what, why: r.why, ai: true }));
    save();
  }

  /* ---------- ٢) الكتل ---------- */
  function addPart(o = {}) {
    const p = { id: nid('k'), name: o.name || ('كتلة ' + (S.parts.length + 1)), kind: 'block', main: false, on: '', roof: 'flat', pitch: '', floors: '', facade: '', est: {}, color: COLORS[S.parts.length % COLORS.length], ...o };
    if (p.main) S.parts.forEach(q => q.main = false);
    S.parts.push(p); return p;
  }
  const kindOf = (id) => S.parts.find(p => p.id === id)?.kind || 'block';
  function pParts() {
    const top = h('div', { class: 'bs-card bs-grid3' });
    const st = select(STYLES.map(([k, a]) => [k, a]), S.style); st.onchange = () => S.style = st.value;
    const ty = select(TYPES.map(([k, a]) => [k, a]), S.type); ty.onchange = () => S.type = ty.value;
    const sb = h('input', { class: 'input', value: S.sub, placeholder: 'اختياري' }); sb.oninput = () => S.sub = sb.value;
    top.append(field('الطراز', st), field('نوع المبنى', ty), field('الطراز الفرعي', sb));
    const list = h('div', { class: 'bs-parts' });
    for (const p of S.parts) list.append(partCard(p));
    body.append(top, list, h('div', { class: 'bs-row' }, h('button', { class: 'btn light', onclick: () => { addPart(); paint(); } }, ico('plus', 16), 'أضف كتلة'),
      h('span', { class: 'spacer' }), h('button', { class: 'btn primary', onclick: () => go('mark') }, 'التالي: تحديد الأركان على الصور', ico('arrow-left', 16))),
      h('p', { class: 'muted' }, 'الكتلة الرئيسية تقف على الأرض وفيها المدخل، والواجهة الأمامية هي واجهة المدخل. الكتلة التي تقف فوق أخرى اختر لها «تقف على». القيم التقديرية تُستخدم فقط إن لم تُقَس الكتلة من الصور.'));
  }
  function partCard(p) {
    const num = (k, ph, obj = p) => { const i = h('input', { class: 'input', type: 'number', step: 'any', value: obj[k] ?? '', placeholder: ph }); i.oninput = () => { obj[k] = i.value === '' ? null : +i.value; if (obj === p && (k === 'floors' || k === 'bays')) p.userSet = true; save(); }; return i; };
    const kind = select(KINDS, p.kind); kind.onchange = () => { p.kind = kind.value; save(); paint(); };
    const roof = select(ROOFS, p.roof); roof.onchange = () => { p.roof = roof.value; save(); paint(); };
    const fac = select([['', 'حسب الطراز'], ...FACADES], p.facade); fac.onchange = () => { p.facade = fac.value ? +fac.value : ''; save(); };
    const above = (q, d = 0) => d < 12 && !!q?.on && (q.on === p.id || above(S.parts.find(x => x.id === q.on), d + 1));
    const on = select([['', 'الأرض'], ...S.parts.filter(q => q.id !== p.id && !above(q)).map(q => [q.id, q.name])], p.on || ''); on.onchange = () => { p.on = on.value; save(); };
    const nm = h('input', { class: 'input bs-name', value: p.name }); nm.oninput = () => { p.name = nm.value; save(); };
    const mainR = h('input', { type: 'radio', name: 'bs-main', checked: p.main }); mainR.onchange = () => { S.parts.forEach(q => q.main = q === p); save(); };
    const isB = BLOCKISH.includes(p.kind);
    return h('div', { class: 'bs-part', style: { borderInlineStartColor: p.color } },
      h('div', { class: 'bs-row' }, h('span', { class: 'bs-dot', style: { background: p.color } }), nm, h('label', { class: 'check' }, mainR, 'رئيسية'),
        h('span', { class: 'spacer' }), h('button', { class: 'btn ghost sm', onclick: () => { S.parts = S.parts.filter(q => q !== p); S.photos.forEach(ph => ph.marks = ph.marks.filter(m => m.part !== p.id)); save(); paint(); } }, ico('trash-2', 14))),
      h('div', { class: 'bs-grid4' }, field('النوع', kind), field('تقف على', on),
        isB ? field('السقف', roof) : null, isB ? field('عدد الأدوار', num('floors', 'تلقائي')) : null,
        isB ? field('نوع الواجهة', fac) : null, isB ? field('عدد الفتحات في الواجهة الأمامية', num('bays', 'حسب الطراز')) : null,
        isB ? field('عرض النافذة ٪ من الفتحة', num('winw', 'حسب الطراز')) : null, ['gable', 'hip', 'shed', 'pyramid'].includes(p.roof) && isB ? field('ميل السقف (درجة)', num('pitch', '25')) : null,
        p.kind === 'dome' || p.roof === 'dome' ? field('شكل القبة', (() => { const s = select([[1, 'نصف كروية'], [2, 'بصلية'], [3, 'مدببة'], [4, 'عثمانية منخفضة']], p.shape || 1); s.onchange = () => { p.shape = +s.value; save(); }; return s; })()) : null,
        p.kind === 'dome' || p.roof === 'dome' ? field('ارتفاع رقبة القبة (م)', num('drum', '0')) : null),
      h('details', {}, h('summary', {}, 'قيم تقديرية (تُستخدم إن لم تُقَس)'),
        h('div', { class: 'bs-grid4' }, field('العرض م', num('w', '', p.est)), field('العمق م', num('d', '', p.est)), field('الارتفاع م', num('h', '', p.est)), field('نصف القطر م', num('r', '', p.est)),
          field('الإزاحة x م', num('cx', '', p.est)), field('الإزاحة y م', num('cy', '', p.est)), field('الدوران°', num('rot', '0')))));
  }

  /* ---------- التقاط الأركان: أقرب ركن حقيقي في الصورة حول النقطة ---------- */
  const grayCache = new Map();
  function grayOf(p) {
    if (grayCache.has(p.id)) return grayCache.get(p.id);
    const k = Math.min(1, 1600 / Math.max(p.w, p.h)), W = Math.round(p.w * k), H = Math.round(p.h * k);
    const c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d'); g.drawImage(p.img, 0, 0, W, H);
    const d = g.getImageData(0, 0, W, H).data, a = new Float32Array(W * H);
    for (let i = 0; i < W * H; i++) a[i] = 0.299 * d[4 * i] + 0.587 * d[4 * i + 1] + 0.114 * d[4 * i + 2];
    const o = { a, W, H, k }; grayCache.set(p.id, o); return o;
  }
  function snapCorner(p, q, radius) {
    const G = grayOf(p), { a, W, H, k } = G, cx = Math.round(q[0] * k), cy = Math.round(q[1] * k), R = Math.max(3, Math.round(radius * k));
    let best = 0, bx = cx, by = cy;
    const I = (x, y) => a[Math.min(H - 1, Math.max(0, y)) * W + Math.min(W - 1, Math.max(0, x))];
    for (let y = cy - R; y <= cy + R; y++) for (let x = cx - R; x <= cx + R; x++) {
      if (x < 2 || y < 2 || x > W - 3 || y > H - 3) continue;
      let sxx = 0, syy = 0, sxy = 0;
      for (let v = -2; v <= 2; v++) for (let u = -2; u <= 2; u++) { const gx = I(x + u + 1, y + v) - I(x + u - 1, y + v), gy = I(x + u, y + v + 1) - I(x + u, y + v - 1); sxx += gx * gx; syy += gy * gy; sxy += gx * gy; }
      const det = sxx * syy - sxy * sxy, tr = sxx + syy, r = det - 0.05 * tr * tr;
      const wgt = 1 - 0.35 * Math.hypot(x - cx, y - cy) / R;   // الأقرب أولى
      if (r * wgt > best) { best = r * wgt; bx = x; by = y; }
    }
    return best > 1e6 ? [bx / k, by / k] : q;
  }
  let snapOn = true;

  /* ---------- ٣) تحديد الأركان ---------- */
  const facesFor = (p, nEdges) => { const f = VIEW_FACES[p.view] || ['front']; return f.slice(0, Math.max(0, nEdges - 1)).concat(Array(Math.max(0, nEdges - 1 - f.length)).fill(f[f.length - 1] || 'front')); };
  function pMark() {
    if (!S.photos.length) { body.append(h('p', { class: 'note' }, 'أضف الصور أولًا.')); return; }
    if (!S.parts.length) addPart({ main: true, name: 'الكتلة الرئيسية' });
    cur = S.photos.includes(cur) ? cur : S.photos[0];
    curPart = S.parts.find(p => p.id === curPart?.id) || S.parts.find(p => p.main) || S.parts[0];
    const phSel = h('div', { class: 'bs-thumbs' });
    S.photos.forEach((p, i) => phSel.append(h('button', { class: 'bs-thumb' + (p === cur ? ' on' : ''), onclick: () => { cur = p; paint(); } }, h('img', { src: p.url }), h('small', {}, (i + 1) + ' · ' + (VIEWS.find(v => v[0] === p.view)?.[1] || '')))));
    const ptSel = h('div', { class: 'bs-chips' });
    S.parts.forEach(p => ptSel.append(cssVars(h('button', { class: 'bs-chip' + (p === curPart ? ' on' : ''), onclick: () => { curPart = p; paint(); } }, h('span', { class: 'bs-dot', style: { background: p.color } }), p.name), { '--c': p.color })));
    const wrap = h('div', { class: 'bs-canvas' }), cv = h('canvas'); wrap.append(cv);
    const help = h('div', { class: 'bs-help' });
    const mk = () => cur.marks.find(m => m.part === curPart.id);
    const snapShot = () => JSON.stringify(cur.marks);
    function pushHist() { cur.hist.push(snapShot()); if (cur.hist.length > 150) cur.hist.shift(); cur.redo = []; updHist(); }
    function stepHist(dir) {
      const from = dir < 0 ? cur.hist : cur.redo, to = dir < 0 ? cur.redo : cur.hist;
      if (!from.length) return;
      to.push(snapShot()); cur.marks = JSON.parse(from.pop());
      drag = null; draw(); paintFaces(); save(); updHist();
    }
    const isB = () => BLOCKISH.includes(curPart.kind);
    const setHelp = () => help.innerHTML = isB()
      ? '<b>الكتلة:</b> انقر <b>أسفل</b> ثم <b>أعلى</b> كل ركن رأسي ظاهر، من اليسار إلى اليمين. الركن المخفي خلف شيء: ضع نقطته حيث يقع امتداده. اسحب أي نقطة لضبطها (نقطة أي كتلة: تصير كتلتها هي المختارة)، والعجلة للتكبير، والزر الأيمن أو المسافة + السحب للتحريك.'
      : '<b>' + (KINDS.find(k => k[0] === curPart.kind)?.[1] || '') + ':</b> انقر ثلاث نقاط: طرف القاعدة الأيسر، ثم الأيمن، ثم القمة.';
    setHelp();
    const faceRow = h('div', { class: 'bs-faces' });
    const paintFaces = () => {
      faceRow.innerHTML = ''; const m = mk(); if (!m || curPart.kind !== 'block' || m.edges.length < 2) return;
      faceRow.append(h('span', { class: 'muted' }, 'الأوجه بين الأركان (من اليسار):'));
      m.faces.forEach((f, i) => { const s = select(Object.entries(FACE_AR), f); s.onchange = () => { pushHist(); m.faces[i] = s.value; draw(); save(); }; faceRow.append(s); });
    };
    const clr = h('button', { class: 'btn ghost sm', onclick: () => { pushHist(); cur.marks = cur.marks.filter(m => m.part !== curPart.id); draw(); paintFaces(); save(); } }, ico('eraser', 14), 'امسح أركان هذه الكتلة في هذه الصورة');
    const snapChk = h('input', { type: 'checkbox', checked: snapOn }); snapChk.onchange = () => snapOn = snapChk.checked;
    const snapAll = h('button', { class: 'btn ghost sm', title: 'ينقل كل نقطة في هذه الصورة إلى أقرب ركن حقيقي حولها (مفيد بعد التحليل الآلي)', onclick: () => {
      const rad = Math.max(cur.w, cur.h) * 0.02;
      pushHist();
      for (const m of cur.marks) { for (const e of m.edges) for (const k of ['b', 't']) if (e[k]) e[k] = snapCorner(cur, e[k], rad); m.pts = (m.pts || []).map(q => snapCorner(cur, q, rad)); }
      draw(); save(); toast('نُقلت النقاط إلى أقرب الأركان؛ راجع أي نقطة انتقلت إلى غير مكانها.');
    } }, ico('crosshair', 14), 'التقط الأركان لكل النقاط');
    // التراجع والتقدّم: كل تغيير في علامات الصورة يُحفظ قبله
    cur.hist = cur.hist || []; cur.redo = cur.redo || [];
    const undo = h('button', { class: 'btn ghost sm', title: 'Ctrl+Z', onclick: () => stepHist(-1) }, ico('undo-2', 14), 'تراجع');
    const redo = h('button', { class: 'btn ghost sm', title: 'Ctrl+Y', onclick: () => stepHist(1) }, h('span', { class: 'bs-flip' }, ico('undo-2', 14)), 'تقدّم');
    const updHist = () => { undo.disabled = !cur.hist.length; redo.disabled = !cur.redo.length; };
    body.append(h('div', { class: 'bs-card' }, phSel, ptSel), help, wrap, h('div', { class: 'bs-row' }, faceRow, h('span', { class: 'spacer' }), h('label', { class: 'check', title: 'النقطة تقفز إلى أقرب ركن حقيقي في الصورة (اضغط Alt مع النقر لإيقافه مؤقتًا)' }, snapChk, 'التقاط الأركان'), snapAll, undo, redo, clr),
      h('div', { class: 'bs-row' }, h('span', { class: 'spacer' }), h('button', { class: 'btn primary', onclick: () => go('result') }, 'احسب المقاسات والتطابق', ico('arrow-left', 16))));
    // الرسم والتفاعل
    const ctx = cv.getContext('2d');
    let Z = 1, OX = 0, OY = 0, drag = null, pan = null, space = false, hover = null;
    const fit = () => { const W = wrap.clientWidth, Hh = Math.min(window.innerHeight * 0.72, W * cur.h / cur.w + 4); cv.width = W * devicePixelRatio; cv.height = Hh * devicePixelRatio; cv.style.height = Hh + 'px'; Z = Math.min(W / cur.w, Hh / cur.h); OX = (W - cur.w * Z) / 2; OY = (Hh - cur.h * Z) / 2; };
    const toImg = (e) => { const r = cv.getBoundingClientRect(); return [(e.clientX - r.left - OX) / Z, (e.clientY - r.top - OY) / Z]; };
    const toScr = (p) => [p[0] * Z + OX, p[1] * Z + OY];
    function draw() {
      const d = devicePixelRatio; ctx.setTransform(d, 0, 0, d, 0, 0); ctx.clearRect(0, 0, cv.width, cv.height);
      ctx.drawImage(cur.img, OX, OY, cur.w * Z, cur.h * Z);
      // النموذج المحسوب فوق الصورة
      const pi = S.res?.photos?.findIndex(x => x.ph === cur);
      if (S.res && pi >= 0) drawModel(ctx, S.res, pi, toScr);
      for (const m of cur.marks) {
        const p = S.parts.find(q => q.id === m.part); if (!p) continue;
        const on = p === curPart, bad = S.res?.badParts?.[p.id]?.includes(cur.id); ctx.lineWidth = on ? 2.2 : 1.4; ctx.strokeStyle = bad ? '#ef4444' : p.color; ctx.fillStyle = bad ? '#ef4444' : p.color; ctx.globalAlpha = on ? 1 : 0.55;
        if (BLOCKISH.includes(p.kind)) {
          const names = p.kind === 'block' ? cornerNames(m.faces, m.edges.length) : [];
          m.edges.forEach((e, i) => {
            if (e.b && e.t) line(toScr(e.b), toScr(e.t));
            const n = m.edges[i + 1]; if (n) { if (e.b && n.b) line(toScr(e.b), toScr(n.b)); if (e.t && n.t) line(toScr(e.t), toScr(n.t)); }
            for (const q of [e.b, e.t]) if (q) dot(toScr(q), on);
            if (on && names[i] && e.b) label(toScr(e.b), names[i]);
          });
          if (on) m.faces.forEach((f, i) => { const a = m.edges[i], b = m.edges[i + 1]; if (a?.b && b?.b && a.t && b.t) { const c = toScr([(a.b[0] + b.b[0] + a.t[0] + b.t[0]) / 4, (a.b[1] + b.b[1] + a.t[1] + b.t[1]) / 4]); label(c, FACE_AR[f], true); } });
        } else {
          m.pts.forEach((q, i) => { dot(toScr(q), on); if (on) label(toScr(q), ['يسار', 'يمين', 'قمة'][i]); });
          if (m.pts.length >= 2) line(toScr(m.pts[0]), toScr(m.pts[1]));
          if (m.pts.length === 3) { line(toScr(m.pts[0]), toScr(m.pts[2])); line(toScr(m.pts[1]), toScr(m.pts[2])); }
        }
      }
      ctx.globalAlpha = 1;
      if (hover) { ctx.strokeStyle = '#fff'; ctx.lineWidth = 2; const s = toScr(hover); ctx.beginPath(); ctx.arc(s[0], s[1], 9, 0, 7); ctx.stroke(); }
    }
    const line = (a, b) => { ctx.beginPath(); ctx.moveTo(a[0], a[1]); ctx.lineTo(b[0], b[1]); ctx.stroke(); };
    const dot = (a, big) => { ctx.beginPath(); ctx.arc(a[0], a[1], big ? 5 : 3.5, 0, 7); ctx.fill(); ctx.save(); ctx.strokeStyle = '#fff'; ctx.lineWidth = 1.2; ctx.stroke(); ctx.restore(); };
    const label = (a, t, mid) => { ctx.save(); ctx.direction = 'ltr'; ctx.textAlign = 'left'; ctx.font = '600 12px Cairo, sans-serif'; const w = ctx.measureText(t).width + 8; ctx.fillStyle = 'rgba(15,23,42,.78)'; ctx.fillRect(a[0] + (mid ? -w / 2 : 7), a[1] - (mid ? 9 : 22), w, 18); ctx.fillStyle = '#fff'; ctx.fillText(t, a[0] + (mid ? -w / 2 + 4 : 11), a[1] - (mid ? -4 : 9)); ctx.restore(); };
    // أقرب نقطة: نقاط الكتلة المختارة أولًا، ثم نقاط أي كتلة أخرى (فتصير هي المختارة)
    let hitPart = null;
    const near = (q, any) => {
      let best = null, bd = 12 / Z; hitPart = null;
      for (const pass of any ? [0, 1] : [0]) {
        for (const m of cur.marks) {
          if ((m.part === curPart.id) !== (pass === 0)) continue;
          const L = BLOCKISH.includes(kindOf(m.part)) ? m.edges.flatMap(e => [e.b, e.t]) : m.pts;
          for (const p of L) if (p && Math.hypot(p[0] - q[0], p[1] - q[1]) < bd) { bd = Math.hypot(p[0] - q[0], p[1] - q[1]); best = p; hitPart = m.part; }
        }
        if (best) break;
      }
      return best;
    };
    const selectPart = (id) => {
      curPart = S.parts.find(p => p.id === id) || curPart;
      ptSel.querySelectorAll('.bs-chip').forEach((b, i) => b.classList.toggle('on', S.parts[i] === curPart));
      paintFaces(); setHelp();
    };
    cv.oncontextmenu = (e) => e.preventDefault();
    cv.onpointerdown = (e) => {
      cv.setPointerCapture(e.pointerId);
      if (e.button === 2 || e.button === 1 || space) { pan = [e.clientX, e.clientY, OX, OY]; return; }
      const q = toImg(e), hit = near(q, true);
      if (hit) { if (hitPart && hitPart !== curPart.id) selectPart(hitPart); pushHist(); drag = hit; draw(); return; }
      if (q[0] < 0 || q[1] < 0 || q[0] > cur.w || q[1] > cur.h) return;
      if (snapOn && !e.altKey) { const s2 = snapCorner(cur, q, 10 / Z); q[0] = s2[0]; q[1] = s2[1]; }
      pushHist();
      let m = mk();
      if (!m) { m = { part: curPart.id, edges: [], faces: [], pts: [] }; cur.marks.push(m); }
      if (isB()) {
        const last = m.edges[m.edges.length - 1];
        if (last && !last.t) { if (q[1] > last.b[1]) { last.t = last.b; last.b = q; } else last.t = q; }
        else m.edges.push({ b: q, t: null });
        m.faces = curPart.kind !== 'block' ? [] : (m.faces.length === m.edges.length - 1 ? m.faces : facesFor(cur, m.edges.length));
      } else if (m.pts.length < 3) m.pts.push(q);
      draw(); paintFaces(); save();
    };
    cv.onpointermove = (e) => {
      if (pan) { OX = pan[2] + e.clientX - pan[0]; OY = pan[3] + e.clientY - pan[1]; draw(); return; }
      const q = toImg(e);
      if (drag) { drag[0] = q[0]; drag[1] = q[1]; draw(); return; }
      const hv = near(q, true); if (hv !== hover) { hover = hv; cv.style.cursor = hv ? 'grab' : 'crosshair'; draw(); }
    };
    cv.onpointerup = (e) => { if (drag) { if (snapOn && !e.altKey) { const s2 = snapCorner(cur, drag, 8 / Z); drag[0] = s2[0]; drag[1] = s2[1]; draw(); } save(); } drag = null; pan = null; };
    cv.onwheel = (e) => { e.preventDefault(); const r = cv.getBoundingClientRect(), mx = e.clientX - r.left, my = e.clientY - r.top, k = e.deltaY < 0 ? 1.2 : 1 / 1.2; OX = mx - (mx - OX) * k; OY = my - (my - OY) * k; Z *= k; draw(); };
    const kd = (e) => {
      if (!cv.isConnected) { window.removeEventListener('keydown', kd); return; }
      if (e.code === 'Space' && document.activeElement === document.body) { space = true; e.preventDefault(); }
      const inField = /INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName || '');
      if (!inField && (e.ctrlKey || e.metaKey) && (e.key === 'z' || e.key === 'Z')) { e.preventDefault(); stepHist(e.shiftKey ? 1 : -1); }
      if (!inField && (e.ctrlKey || e.metaKey) && (e.key === 'y' || e.key === 'Y')) { e.preventDefault(); stepHist(1); }
    }, ku = (e) => { if (e.code === 'Space') space = false; };
    window.addEventListener('keydown', kd); window.addEventListener('keyup', ku);
    requestAnimationFrame(() => { fit(); draw(); paintFaces(); });
    const ro = new ResizeObserver(() => { fit(); draw(); }); ro.observe(wrap);
  }
  function drawModel(ctx, F, pi, toScr) {
    for (const r of F.parts) {
      const p = S.parts.find(q => q.id === r.id); if (!p || r.w == null && r.r == null) continue;
      ctx.strokeStyle = p.color; ctx.setLineDash([6, 4]); ctx.lineWidth = 1.6; ctx.globalAlpha = 0.95;
      const z0 = r.z0 || 0, z1 = z0 + (r.h || 0), seg = (a, b) => { const A = projectModel(F, pi, a), B = projectModel(F, pi, b); if (A && B) { const s = toScr(A), t = toScr(B); ctx.beginPath(); ctx.moveTo(s[0], s[1]); ctx.lineTo(t[0], t[1]); ctx.stroke(); } };
      if (r.kind === 'block' || r.kind === 'tower') {
        const c = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([a, b]) => [r.cx + a * r.w / 2, r.cy + b * (r.d || 0) / 2]);
        for (let i = 0; i < 4; i++) { const a = c[i], b = c[(i + 1) % 4]; seg([...a, z0], [...b, z0]); seg([...a, z1], [...b, z1]); seg([...a, z0], [...a, z1]); }
      } else if (r.r) {
        const n = 24, R = r.r;
        for (let i = 0; i < n; i++) { const a = i / n * 2 * Math.PI, b = (i + 1) / n * 2 * Math.PI; seg([r.cx + R * Math.cos(a), r.cy + R * Math.sin(a), z0], [r.cx + R * Math.cos(b), r.cy + R * Math.sin(b), z0]); if (r.kind === 'cylinder') seg([r.cx + R * Math.cos(a), r.cy + R * Math.sin(a), z1], [r.cx + R * Math.cos(b), r.cy + R * Math.sin(b), z1]); }
        if (r.kind !== 'cylinder') for (let i = 0; i < 4; i++) { const a = i / 4 * 2 * Math.PI; seg([r.cx + R * Math.cos(a), r.cy + R * Math.sin(a), z0], [r.cx, r.cy, z1]); }
      }
      ctx.setLineDash([]);
    }
  }

  /* ---------- ٤) النتيجة ---------- */
  function compute() {
    const parts = S.parts.map(p => ({ id: p.id, kind: p.kind, main: p.main, on: p.on || null, est: { ...p.est } }));
    const photos = S.photos.filter(p => p.view !== 'detail').map(p => ({ id: p.id, w: p.w, h: p.h, focal: p.focal, marks: p.marks.filter(m => (BLOCKISH.includes(kindOf(m.part)) ? m.edges.filter(e => e.b && e.t).length >= 2 : m.pts?.length === 3)).map(m => ({ part: m.part, kind: kindOf(m.part), edges: m.edges.filter(e => e.b && e.t).map(e => ({ ...e })), faces: (m.faces || []).slice(), pts: m.pts, occB: !!m.occB || !!S.parts.find(q => q.id === m.part)?.on })) })).map(ph => { unshareEdges(ph.marks.filter(m => BLOCKISH.includes(m.kind)), ph, S.parts.find(q => q.main)?.id); ph.marks.forEach(m => mergeCoplanar(m, ph)); return ph; });
    // (a size of a mass no longer in the study does not count)
    const st = { parts, photos, known: S.known.filter(k => k.value > 0 && S.parts.some(p => p.id === k.part)) };
    let F = fuse(st);
    if (F.parts.length) { try { refine(st, F); } catch (e) { console.warn(e); } }
    // خطأ كل كتلة في كل صورة: النقاط التي لا تتفق مع بقية النقاط
    F.badParts = {};
    F.photos.forEach((x, pi) => {
      for (const m of x.ph.marks) {
        const r = F.parts.find(q => q.id === m.part); if (!r || r.w == null || !m.edges?.length || !m.faces?.length) continue;
        const names = cornerNames(m.faces, m.edges.length), Sg = { FL: [-1, -1], FR: [1, -1], BR: [1, 1], BL: [-1, 1] };
        let e = 0, n = 0;
        m.edges.forEach((ed, i) => { const nm = names[i]; if (!Sg[nm]) return; for (const [pt, z] of [[ed.b, r.z0 || 0], [ed.t, (r.z0 || 0) + (r.h || 0)]]) { const q = projectModel(F, pi, [r.cx + Sg[nm][0] * r.w / 2, r.cy + Sg[nm][1] * (r.d || 0) / 2, z]); if (q) { e += Math.hypot(q[0] - pt[0], q[1] - pt[1]); n++; } } });
        if (n && x.ext && e / n / x.ext > 0.03) (F.badParts[m.part] = F.badParts[m.part] || []).push(x.ph.id);
      }
    });
    F.photos.forEach(x => { x.ph = S.photos.find(p => p.id === x.ph.id); });
    // no size known and none estimated: the floors of the tallest mass (the rhythm of its facade, about 3.3 m a floor)
    // give the size; the whole model (masses and cameras) is scaled so the photos still match
    if (!st.known.length && !S.parts.find(p => p.main)?.est?.h) { try { floorScale(F); } catch (e) { console.warn(e); } }
    S.res = F;
    S.requests = S.requests.filter(r => r.ai).concat(needs(F));
    return F;
  }
  function floorScale(F) {
    const tall = F.parts.filter(r => r.kind === 'block' && r.w && r.h).sort((a, b) => (b.h || 0) - (a.h || 0))[0];
    if (!tall) return;
    let best = null;
    for (const face of ['front', 'right', 'left', 'back']) {
      const info = faceInfo(F, tall, face); if (!info) continue;
      const R = rectify(F, info.pi, imgDataOf(info.ph), tall, face); if (!R || R.cover < 0.5) continue;
      const rh = detectRhythm(R, true); if (rh.floors >= 2 && rh.floorConf > (best?.floorConf || 0)) best = rh;
    }
    if (!best || best.floorConf < 0.2) return;
    const k = best.floors * 3.3 / tall.h; if (!(k > 0) || !isFinite(k)) return;
    for (const r of F.parts) for (const key of ['w', 'd', 'h', 'r', 'cx', 'cy', 'z0', 'dr']) if (typeof r[key] === 'number') r[key] *= k;
    F.photos.forEach(x => { if (x.s) x.s *= k; });
    (F.camX || []).forEach(cm => { if (cm?.C) cm.C = cm.C.map(v => v * k); });
    F.floorScale = { floors: best.floors, part: tall.id };
    F.notes = (F.notes || []).map(n => n.need === 'known' ? { ...n, msg: `لا يوجد مقاس معروف: المقاسات تقديرية من عدد أدوار الكتلة الأعلى (${best.floors === 2 ? 'دوران' : best.floors + (best.floors <= 10 ? ' أدوار' : ' دورًا')}، 3.3 م للدور)، أدخل مقاسًا واحدًا لتصبح حقيقية` } : n);
  }
  function needs(F) {
    const out = [], main = S.parts.find(p => p.main);
    const used = S.photos.filter(p => p.view !== 'detail');
    const faces = new Set(); used.forEach(p => p.marks.forEach(m => m.part === main?.id && m.faces.forEach(f => faces.add(f))));
    if (!used.length) out.push({ what: 'صورة للمبنى كاملًا', why: 'لا توجد صورة يظهر فيها المبنى للقياس.' });
    if (main && !faces.has('right') && !faces.has('left')) out.push({ what: 'صورة لركن المبنى يظهر فيها الجانب', why: 'العمق الآن تقديري: صورة من الركن (الأمامية مع جانب) تقيسه.', key: 'depth' });
    if (main && !faces.has('front') && !faces.has('back')) out.push({ what: 'صورة يظهر فيها الواجهة الأمامية', why: 'العرض الآن تقديري.' });
    if (!S.known.some(k => !k.guess)) out.push({ what: 'مقاس واحد حقيقي', why: 'أدخل في «المقاسات المعروفة» ارتفاع المبنى أو عرض واجهته أو ارتفاع دور (من المخطط أو بالتقريب: الدور السكني نحو ٣٫٢ م، والباب نحو ٢٫٢ م). المقاسات الآن ' + (S.known.length ? 'من تقدير الذكاء الاصطناعي.' : 'نسبية.'), key: 'known' });
    for (const r of F.parts) {
      const p = S.parts.find(q => q.id === r.id); if (!p) continue;
      if (F.badParts?.[r.id]) out.push({ what: `راجع أركان «${p.name}»`, why: 'نقاطها لا تتفق مع بقية المبنى: غالبًا ركن في غير مكانه، أو وجه باسم خاطئ، أو حافة لا تخص هذه الكتلة.' });
      if (r.nPh === 0) out.push({ what: `حدّد أركان «${p.name}» في صورة يظهر فيها`, why: 'مقاساتها الآن تقديرية.' });
      else if (r.nPh === 1 && BLOCKISH.includes(p.kind) && S.photos.length > 1) out.push({ what: `حدّد «${p.name}» في صورة ثانية أيضًا`, why: 'كل صورة إضافية تحسّن دقة موقعها وأبعادها.' });
      if ((p.roof === 'dome' || p.kind === 'dome' || ['gable', 'hip', 'pyramid'].includes(p.roof)) && !S.photos.some(x => x.view === 'aerial')) out.push({ what: `صورة مرتفعة تُظهر سقف «${p.name}»`, why: 'لضبط شكل السقف أو القبة وارتفاعه.' });
    }
    F.photos.forEach((x, i) => { if (x.err != null && x.ext && x.err / x.ext > 0.03) out.push({ what: `راجع النقاط في الصورة ${S.photos.indexOf(x.ph) + 1}`, why: `الفرق بين النموذج وعلاماتك نحو ${x.err.toFixed(0)} بكسل: ربما ركن في غير مكانه أو وجه باسم خاطئ.` }); });
    if (!S.photos.some(p => p.view === 'detail')) out.push({ what: 'صور قريبة للمدخل والنوافذ والزخارف (اختياري)', why: 'تحدد نوع الواجهة والفتحات والتفاصيل بدقة أعلى.' });
    const seen = new Set(); return out.filter(r => !seen.has(r.what) && seen.add(r.what));
  }
  function pResult() {
    const F = compute();
    const kn = h('div', { class: 'bs-card' }, h('b', {}, 'المقاسات المعروفة (مقاس واحد يكفي ليصبح كل شيء بالمتر)'));
    const kl = h('div', { class: 'bs-known' });
    S.known.forEach((k, i) => {
      const pt = select(S.parts.map(p => [p.id, p.name]), k.part); pt.onchange = () => { k.part = pt.value; save(); };
      const wt = select(WHAT, k.what); wt.onchange = () => { k.what = wt.value; save(); };
      const v = h('input', { class: 'input', type: 'number', step: 'any', value: k.value }); v.oninput = () => { k.value = +v.value; k.guess = false; save(); };
      kl.append(h('div', { class: 'bs-row' }, pt, wt, v, h('span', {}, 'م'), k.guess ? h('small', { class: 'muted' }, 'تقدير: ' + (k.why || '')) : null, h('button', { class: 'btn ghost sm', onclick: () => { S.known.splice(i, 1); save(); paint(); } }, ico('x', 14))));
    });
    kn.append(kl, h('div', { class: 'bs-row' }, h('button', { class: 'btn light sm', onclick: () => { S.known.push({ part: (S.parts.find(p => p.main) || S.parts[0])?.id, what: 'h', value: '' }); paint(); } }, ico('plus', 14), 'أضف مقاسًا'), h('button', { class: 'btn primary sm', onclick: () => paint() }, ico('refresh-cw', 14), 'أعد الحساب')));
    const acc = F.accuracy, real = S.known.some(k => !k.guess && k.value > 0);
    const gauge = h('div', { class: 'bs-gauges' },
      gaugeEl('مطابقة النموذج للصور', acc, acc == null ? 'حدّد أركان الكتلة الرئيسية' : (F.rmsPx != null ? `متوسط الخطأ ${F.rmsPx.toFixed(1)} بكسل` : '')),
      gaugeEl('اكتمال القياس', completeness(F), 'نسبة الأبعاد المقيسة من الصور لا المقدّرة'),
      gaugeEl('المقياس الحقيقي', real ? 100 : (S.known.length ? 60 : 0), real ? 'من مقاس أدخلته' : S.known.length ? 'من تقدير الذكاء الاصطناعي' : 'نسبي: أدخل مقاسًا'));
    const tb = h('table', { class: 'bs-table' }, h('tr', {}, ...['الكتلة', 'النوع', 'العرض', 'العمق', 'الارتفاع', 'نصف القطر', 'يبدأ من', 'الموقع x , y', 'صور'].map(t => h('th', {}, t))));
    const cell = (v, src) => h('td', { class: src === 'قيس' ? 'ok' : src === 'تقدير' ? 'est' : 'miss', title: src || '' }, v == null ? '—' : (+v).toFixed(2));
    for (const r of F.parts) { const p = S.parts.find(q => q.id === r.id); tb.append(h('tr', {}, h('td', {}, h('span', { class: 'bs-dot', style: { background: p?.color } }), ' ', p?.name), h('td', {}, KINDS.find(k => k[0] === r.kind)?.[1] || r.kind), cell(r.w, r.src.w), cell(r.d, r.src.d), cell(r.h, r.src.h), cell(r.r, r.src.r), h('td', {}, (r.z0 || 0).toFixed(2)), h('td', { class: r.src.pos === 'قيس' ? 'ok' : 'est' }, r.cx == null ? '—' : `${(+r.cx).toFixed(2)} , ${(+r.cy).toFixed(2)}`), h('td', {}, String(r.nPh)))); }
    const req = h('div', { class: 'bs-card bs-req' }, h('b', {}, ico('clipboard-list', 16), ' ما ينقص للوصول إلى أعلى تطابق'));
    if (!S.requests.length) req.append(h('p', { class: 'ok' }, 'لا ينقص شيء أساسي.'));
    for (const r of S.requests) req.append(h('div', { class: 'bs-reqi' }, ico(r.key === 'known' ? 'ruler' : 'camera', 16), h('div', {}, h('b', {}, r.what), h('small', {}, r.why)),
      r.key === 'known' ? h('button', { class: 'btn light sm', onclick: () => { S.known.push({ part: (S.parts.find(p => p.main) || S.parts[0])?.id, what: 'h', value: '' }); paint(); } }, 'أدخل مقاسًا') : !/راجع|حدّد/.test(r.what) ? h('button', { class: 'btn light sm', onclick: () => go('photos') }, 'أضف صورة') : h('button', { class: 'btn light sm', onclick: () => go('mark') }, 'افتح التحديد')));
    const prev = h('div', { class: 'bs-overlays' });
    F.photos.forEach((x, i) => { const c = h('canvas'); const W = 360, Hh = Math.round(W * x.ph.h / x.ph.w); c.width = W * devicePixelRatio; c.height = Hh * devicePixelRatio; c.style.width = W + 'px'; const g = c.getContext('2d'); g.scale(devicePixelRatio, devicePixelRatio); g.drawImage(x.ph.img, 0, 0, W, Hh); const z = W / x.ph.w; drawModel(g, F, i, (p) => [p[0] * z, p[1] * z]); prev.append(h('figure', {}, c, h('figcaption', {}, `الصورة ${S.photos.indexOf(x.ph) + 1}` + (x.err != null ? ` · خطأ ${x.err.toFixed(1)} بكسل` : '') + (x.estScale ? ' · مقياس تقديري' : '')))); });
    const notes = F.notes.length ? h('div', { class: 'note' }, F.notes.map(n => h('div', {}, n.msg))) : null;
    const view3d = h('div', { class: 'bs-3d' });
    body.append(...[gauge, kn, notes, req].filter(Boolean), h('div', { class: 'bs-card' }, h('b', {}, 'مقاسات الكتل (بالمتر) — الأخضر مقيس من الصور، والبرتقالي تقديري'), h('div', { class: 'bs-scroll' }, tb)),
      h('div', { class: 'bs-card' }, h('b', {}, 'النموذج فوق الصور (الخطوط المتقطعة)'), prev), h('div', { class: 'bs-card' }, h('b', {}, 'المعاينة ثلاثية الأبعاد'), view3d),
      h('div', { class: 'bs-row' }, h('button', { class: 'btn light', onclick: () => go('mark') }, ico('arrow-right', 16), 'عُد لضبط الأركان'), h('span', { class: 'spacer' }), h('button', { class: 'btn primary', onclick: () => go('facades') }, 'التالي: الواجهات والكسوة', ico('arrow-left', 16))));
    preview3d(view3d, F).catch(e => { view3d.textContent = 'تعذّرت المعاينة: ' + e.message; });
  }
  const cssVars = (el, o) => { for (const k in o) el.style.setProperty(k, o[k]); return el; };
  const gaugeEl = (t, v, sub) => h('div', { class: 'bs-gauge' }, cssVars(h('div', { class: 'bs-gv' }, v == null ? '—' : Math.round(v) + '٪'), { '--v': (v ?? 0) + '%', '--c': v == null ? '#94a3b8' : v >= 85 ? '#16a34a' : v >= 60 ? '#d97706' : '#dc2626' }), h('b', {}, t), h('small', {}, sub || ''));
  function completeness(F) { let a = 0, n = 0; for (const r of F.parts) { const ks = r.kind === 'block' || r.kind === 'tower' ? ['w', 'd', 'h', 'pos'] : r.kind === 'cylinder' ? ['r', 'h', 'pos'] : ['r', 'h', 'pos']; for (const k of ks) { n++; if (r.src[k] === 'قيس') a++; else if (r.src[k] === 'تقدير') a += 0.3; } } return n ? 100 * a / n : null; }

  async function preview3d(el, F) {
    const V3 = '/vendor/three/';
    const [T, { OrbitControls }] = await Promise.all([import(V3 + 'three.module.min.js'), import(V3 + 'OrbitControls.js')]);
    const W = el.clientWidth || 700, Hh = 380;
    const rn = new T.WebGLRenderer({ antialias: true }); rn.setPixelRatio(Math.min(2, devicePixelRatio)); rn.setSize(W, Hh); el.append(rn.domElement);
    const sc = new T.Scene(); sc.background = new T.Color('#e8eef4');
    sc.add(new T.HemisphereLight(0xffffff, 0xb9a98f, 1.2)); const sun = new T.DirectionalLight(0xffffff, 1.6); sun.position.set(40, 80, 60); sc.add(sun);
    const g = new T.Group(); sc.add(g);
    let ext = 10;
    for (const r of F.parts) {
      const p = S.parts.find(q => q.id === r.id); if (!p) continue;
      const mat = new T.MeshStandardMaterial({ color: p.color, roughness: 0.8 }), z0 = r.z0 || 0, H = r.h || 3;
      let m = null;
      if (r.kind === 'block' || r.kind === 'tower') { m = new T.Mesh(new T.BoxGeometry(r.w || 5, H, r.d || r.w || 5), mat); m.position.set(r.cx || 0, z0 + H / 2, -(r.cy || 0)); }
      else if (r.kind === 'cylinder') { m = new T.Mesh(new T.CylinderGeometry(r.r || 2, r.r || 2, H, 32), mat); m.position.set(r.cx || 0, z0 + H / 2, -(r.cy || 0)); }
      else if (r.kind === 'dome') { m = new T.Mesh(new T.SphereGeometry(r.r || 4, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2), mat); m.scale.y = (r.h || r.r || 4) / (r.r || 4); m.position.set(r.cx || 0, z0, -(r.cy || 0)); }
      else if (r.kind === 'cone' || r.kind === 'pyramid') { m = new T.Mesh(new T.ConeGeometry(r.r || (r.w || 6) / 2, H, r.kind === 'pyramid' ? 4 : 32), mat); if (r.kind === 'pyramid') m.rotation.y = Math.PI / 4; m.position.set(r.cx || 0, z0 + H / 2, -(r.cy || 0)); }
      if (m) { g.add(m); ext = Math.max(ext, Math.abs(r.cx || 0) + (r.w || r.r * 2 || 5), z0 + H); }
    }
    const cam = new T.PerspectiveCamera(40, W / Hh, 0.1, 5000); cam.position.set(ext * 1.6, ext * 1.1, ext * 1.9);
    const oc = new OrbitControls(cam, rn.domElement); oc.target.set(0, ext * 0.25, 0); oc.update();
    sc.add(new T.GridHelper(ext * 6, 30, 0x94a3b8, 0xcbd5e1));
    const loop = () => { if (!el.isConnected) { rn.dispose(); return; } oc.update(); rn.render(sc, cam); requestAnimationFrame(loop); }; loop();
  }

  /* ---------- ٥) الواجهات والكسوة: قراءة آلية ثم تعديل يدوي ---------- */
  const FACE_NAMES = { front: 'الأمامي', right: 'الأيمن', back: 'الخلفي', left: 'الأيسر' };
  const ZONE_FAC = [[7, 'مصمتة (ألواح)'], [4, 'ألواح بفتحات رأسية ضيقة'], [3, 'زجاج'], [2, 'شرائط أفقية'], [1, 'نوافذ منفصلة']];
  const imgCache = new Map();
  function imgDataOf(p) {
    if (imgCache.has(p.id)) return imgCache.get(p.id);
    const k = Math.min(1, 1800 / Math.max(p.w, p.h)), c = document.createElement('canvas'); c.width = Math.round(p.w * k); c.height = Math.round(p.h * k);
    const g = c.getContext('2d'); g.drawImage(p.img, 0, 0, c.width, c.height);
    const d = g.getImageData(0, 0, c.width, c.height); d.k = k; imgCache.set(p.id, d); return d;
  }
  S.zones = S.zones || {};
  function faceInfo(F, r, face) {
    // أوضح صورة يظهر فيها هذا الوجه (بأسماء الأوجه المحددة على الكتلة)
    let best = null;
    F.photos.forEach((x, pi) => {
      const m = x.ph.marks.find(q => q.part === r.id); if (!m || !(m.faces || []).includes(face)) return;
      const a = faceAreaPx(F, pi, r, face); if (a > (best?.a || 0)) best = { pi, a, ph: x.ph };
    });
    return best;
  }
  function pFacades() {
    const F = S.res || compute();
    const blocks = F.parts.filter(r => r.kind === 'block' && r.w && r.h);
    if (!blocks.length) { body.append(h('p', { class: 'note' }, 'احسب المقاسات أولًا (خطوة «النتيجة»).')); return; }
    body.append(h('div', { class: 'bs-intro' }, 'تفرد الأداة كل وجه مقيس من كل كتلة إلى واجهة مستوية بالمتر، وتكتشف وحدها مناطق الكسوة المختلفة وتعدّ الأدوار والفتحات. راجع ما اكتشفته: اسحب نقاط الحدود، والنقر على الحد مع الضغط على Shift يضيف نقطة، والنقر بالزر الأيمن على نقطة يحذفها، و«ارسم منطقة» لرسم منطقة جديدة (انقر النقاط ثم انقر النقطة الأولى لإغلاقها). الوجه غير الظاهر في الصور يُرسم يدويًا على شبكته.'));
    for (const r of blocks) {
      const p = S.parts.find(q => q.id === r.id); if (!p) continue;
      const card = h('div', { class: 'bs-card' }, h('b', {}, h('span', { class: 'bs-dot', style: { background: p.color } }), ' ', p.name));
      const grid = h('div', { class: 'bs-faces-grid' });
      let rh = null;
      const RS = {}, DZ = {};
      for (const face of ['front', 'right', 'back', 'left']) {
        const info = faceInfo(F, r, face);
        if (info) { try { RS[face] = rectify(F, info.pi, imgDataOf(info.ph), r, face); } catch (e) { console.warn(e); } }
        if (RS[face]) DZ[face] = detectZones(RS[face], S.zones[r.id + ':' + face]?.bias || 0);
      }
      // الوجه الموحّد اللون: كسوة كاملة إن كان لونه لون الكسوة في وجه آخر من الكتلة
      const zc = Object.values(DZ).map(z => z.zoneColor).filter(Boolean);
      for (const face of ['front', 'right', 'back', 'left']) {
        const key = r.id + ':' + face, R = RS[face], z = DZ[face];
        const st = S.zones[key] = S.zones[key] || { zones: [], bias: 0, edited: false, auto: false };
        if (R && !st.auto && !st.edited) {
          let zs = z.zones;
          if (z.uniform && zc.some(c => sameColor(c, z.color))) zs = [[[0, 0], [R.L, 0], [R.L, R.Hm], [0, R.Hm]]];
          // منطقة تغطي معظم الوجه ليست كسوة مختلفة بل الواجهة نفسها: يكسوها نوع واجهة الكتلة لا منطقة فوقها. وما بقي من
          // مناطق (كسوة مختلفة على جزء من الوجه) مصمت افتراضيًا حتى يختار المستخدم نوعها
          const area = (q) => Math.abs(q.reduce((a, v, i) => { const w = q[(i + 1) % q.length]; return a + v[0] * w[1] - w[0] * v[1]; }, 0)) / 2;
          zs = zs.filter(q => area(q) < 0.6 * R.L * R.Hm);
          st.zones = zs.map(pts => ({ pts, facade: 7, depth: 0.3 })); st.auto = true;
        }
        if (R && !rh) { rh = detectRhythm(R); rh.face = face; }
        grid.append(faceCard(p, r, face, R, st));
      }
      card.append(grid);
      // إيقاع واضح ومعقول من الصورة نفسها يملأ ما لم يقدّره الذكاء الاصطناعي ولم يدخله المستخدم (الدور 2.8–6 م،
      // والفتحة 1.8–7 م)؛ وما سواه يبقى اقتراحًا بزر «طبّق»، لأن تكرار الزخارف أو الألواح قد يُقرأ فتحاتٍ أو أدوارًا
      if (rh && !p.userSet) {
        let ch = false;
        if (!p.bays && rh.bays && rh.bayConf >= 0.25 && rh.bay >= 1.8 && rh.bay <= 7) { p.bays = rh.bays; ch = true; }
        if (!p.floors && rh.floors && rh.floorConf >= 0.35 && rh.floorH >= 2.8 && rh.floorH <= 6) { p.floors = rh.floors; ch = true; }
        if (ch) { p.fromPhoto = true; save(); }
      }
      if (rh) {
        const row = h('div', { class: 'bs-row' }, h('span', {}, 'اكتُشف من الواجهة ' + FACE_NAMES[rh.face] + ': '));
        if (rh.floors) row.append(h('b', {}, `${rh.floors} أدوار (الدور نحو ${rh.floorH.toFixed(2)} م)`), h('button', { class: 'btn light sm', onclick: () => { p.floors = rh.floors; save(); toast('طُبّق عدد الأدوار على الكتلة.'); } }, 'طبّق'));
        if (rh.bays) row.append(h('span', {}, ' · '), h('b', {}, `${rh.bays} فتحات على عرضها (كل ${rh.bay.toFixed(2)} م)`), h('button', { class: 'btn light sm', onclick: () => { p.bays = rh.bays; save(); toast('طُبّق عدد الفتحات على الكتلة.'); } }, 'طبّق'));
        if (!rh.floors && !rh.bays) row.append(h('span', { class: 'muted' }, 'لم يظهر تكرار واضح للأدوار أو الفتحات.'));
        card.append(row);
      }
      body.append(card);
    }
    body.append(h('div', { class: 'bs-row' }, h('button', { class: 'btn light', onclick: () => go('result') }, ico('arrow-right', 16), 'النتيجة'), h('span', { class: 'spacer' }), h('button', { class: 'btn primary', onclick: () => go('export') }, 'التالي: التصدير إلى الماكس', ico('arrow-left', 16))));
  }
  function faceCard(p, r, face, R, st) {
    const L = R ? R.L : ((face === 'front' || face === 'back') ? r.w : (r.d || r.w)), Hm = R ? R.Hm : r.h;
    const dispW = 300, sc = Math.min(dispW / L, 460 / Hm), cw = Math.max(60, L * sc), ch = Math.max(60, Hm * sc);
    const cv = h('canvas'); cv.width = cw * devicePixelRatio; cv.height = ch * devicePixelRatio; cv.style.width = cw + 'px'; cv.style.height = ch + 'px';
    const g = cv.getContext('2d');
    let bg = null;
    if (R) { const c = document.createElement('canvas'); c.width = R.W; c.height = R.H; c.getContext('2d').putImageData(R.img, 0, 0); bg = c; }
    const toS = (q) => [q[0] * sc, (Hm - q[1]) * sc], toM = (x, y) => [Math.max(0, Math.min(L, x / sc)), Math.max(0, Math.min(Hm, Hm - y / sc))];
    let drawing = null, drag = null;
    function draw() {
      g.setTransform(devicePixelRatio, 0, 0, devicePixelRatio, 0, 0); g.clearRect(0, 0, cw, ch);
      if (bg) g.drawImage(bg, 0, 0, cw, ch); else { g.fillStyle = '#e2e8f0'; g.fillRect(0, 0, cw, ch); g.strokeStyle = '#cbd5e1'; for (let u = 0; u <= L; u += 3) { g.beginPath(); g.moveTo(u * sc, 0); g.lineTo(u * sc, ch); g.stroke(); } for (let v = 0; v <= Hm; v += 3) { g.beginPath(); g.moveTo(0, (Hm - v) * sc); g.lineTo(cw, (Hm - v) * sc); g.stroke(); } }
      const all = st.zones.map(z => z.pts).concat(drawing ? [drawing] : []);
      all.forEach((pts, zi) => {
        if (!pts.length) return; const open = drawing && zi === all.length - 1;
        g.beginPath(); pts.forEach((q, i) => { const s2 = toS(q); i ? g.lineTo(s2[0], s2[1]) : g.moveTo(s2[0], s2[1]); }); if (!open) g.closePath();
        if (!open) { g.fillStyle = 'rgba(234,88,12,.28)'; g.fill(); }
        g.strokeStyle = '#ea580c'; g.lineWidth = 2; g.stroke();
        for (const q of pts) { const s2 = toS(q); g.beginPath(); g.arc(s2[0], s2[1], 4, 0, 7); g.fillStyle = '#fff'; g.fill(); g.strokeStyle = '#ea580c'; g.stroke(); }
      });
    }
    const pos = (e) => { const b = cv.getBoundingClientRect(); return [e.clientX - b.left, e.clientY - b.top]; };
    const hitPt = (x, y) => { for (const z of st.zones) for (const q of z.pts) { const s2 = toS(q); if (Math.hypot(s2[0] - x, s2[1] - y) < 8) return { z, q }; } return null; };
    cv.oncontextmenu = (e) => { e.preventDefault(); const [x, y] = pos(e), hp = hitPt(x, y); if (hp && hp.z.pts.length > 3) { hp.z.pts.splice(hp.z.pts.indexOf(hp.q), 1); st.edited = true; save(); draw(); } };
    cv.onpointerdown = (e) => {
      if (e.button !== 0) return;
      const [x, y] = pos(e);
      if (drawing) {
        if (drawing.length >= 3) { const s0 = toS(drawing[0]); if (Math.hypot(s0[0] - x, s0[1] - y) < 9) { st.zones.push({ pts: drawing, facade: 4, depth: 0.3 }); drawing = null; st.edited = true; save(); draw(); list(); return; } }
        drawing.push(toM(x, y)); draw(); return;
      }
      const hp = hitPt(x, y);
      if (hp) { drag = hp.q; cv.setPointerCapture(e.pointerId); return; }
      if (e.shiftKey) {
        // نقطة جديدة على أقرب حد
        let best = null;
        for (const z of st.zones) z.pts.forEach((a, i) => { const b = z.pts[(i + 1) % z.pts.length], A = toS(a), B = toS(b), dx = B[0] - A[0], dy = B[1] - A[1], L2 = dx * dx + dy * dy || 1, t = Math.max(0, Math.min(1, ((x - A[0]) * dx + (y - A[1]) * dy) / L2)), d = Math.hypot(A[0] + t * dx - x, A[1] + t * dy - y); if (d < 10 && (!best || d < best.d)) best = { z, i, d }; });
        if (best) { best.z.pts.splice(best.i + 1, 0, toM(x, y)); st.edited = true; save(); draw(); }
      }
    };
    cv.onpointermove = (e) => { if (!drag) return; const [x, y] = pos(e), m = toM(x, y); drag[0] = m[0]; drag[1] = m[1]; draw(); };
    cv.onpointerup = () => { if (drag) { st.edited = true; save(); } drag = null; };
    const zl = h('div', { class: 'bs-zlist' });
    function list() {
      zl.innerHTML = '';
      st.zones.forEach((z, i) => {
        const f = select(ZONE_FAC, z.facade); f.onchange = () => { z.facade = +f.value; save(); };
        const dp = h('input', { class: 'input', type: 'number', step: '0.05', min: '0', value: z.depth }); dp.oninput = () => { z.depth = +dp.value || 0; save(); };
        zl.append(h('div', { class: 'bs-row' }, h('span', { class: 'bs-zn' }, String(i + 1)), f, h('label', { class: 'muted' }, 'بروز (م)'), dp, h('button', { class: 'btn ghost sm', onclick: () => { st.zones.splice(i, 1); st.edited = true; save(); draw(); list(); } }, ico('trash-2', 14))));
      });
    }
    const sens = h('input', { type: 'range', min: '-0.6', max: '0.6', step: '0.05', value: st.bias, disabled: !R });
    const redetect = () => { if (!R) return; const z = detectZones(R, st.bias); const ar = (q) => Math.abs(q.reduce((a, v, i) => { const w = q[(i + 1) % q.length]; return a + v[0] * w[1] - w[0] * v[1]; }, 0)) / 2; st.zones = z.zones.filter(q => ar(q) < 0.6 * R.L * R.Hm).map(pts => ({ pts, facade: 7, depth: 0.3 })); st.edited = false; st.auto = true; save(); draw(); list(); };
    sens.onchange = () => { st.bias = +sens.value; if (st.edited && !confirm('سيُستبدل ما عدّلته يدويًا على هذا الوجه بنتيجة الاكتشاف الجديد. هل تتابع؟')) { sens.value = st.bias; return; } redetect(); };
    const btnDraw = h('button', { class: 'btn light sm', onclick: () => { drawing = []; toast('انقر نقاط حدود المنطقة، ثم انقر النقطة الأولى لإغلاقها.'); } }, ico('pen-tool', 14), 'ارسم منطقة');
    const btnRe = h('button', { class: 'btn ghost sm', disabled: !R, onclick: () => { if (st.edited && !confirm('سيُستبدل ما عدّلته يدويًا. هل تتابع؟')) return; redetect(); } }, ico('rotate-ccw', 14), 'اكتشف من جديد');
    draw(); list();
    return h('div', { class: 'bs-face' }, h('div', { class: 'bs-row' }, h('b', {}, 'الوجه ' + FACE_NAMES[face]), h('small', { class: 'muted' }, `${L.toFixed(1)} × ${Hm.toFixed(1)} م` + (R ? '' : ' · غير ظاهر في الصور: ارسم يدويًا'))),
      cv, h('div', { class: 'bs-row' }, h('label', { class: 'muted' }, 'الحساسية'), sens, btnRe, btnDraw), zl);
  }

  /* ---------- ٦) التصدير ---------- */
  function itqb() {
    const F = S.res || compute();
    const L = ['# ITQAN building description — from the Building Study tool (photos)', 'itqb = 1', 'name = ' + (S.name || 'Study_Building'), 'style = ' + S.style];
    if (S.sub) L.push('sub = ' + S.sub);
    L.push('type = ' + S.type);
    // مكونات الطراز الدينية تأتي من الكتل نفسها
    if (S.parts.some(p => p.kind === 'dome' || p.roof === 'dome')) L.push('bDomeOn = false');
    if (S.type === 'Mosque') L.push('bMinN = 0');
    if (S.type === 'Church') L.push('bBellN = 0');
    for (const [k, v] of Object.entries(S.settings || {})) if (/^b[A-Z][A-Za-z0-9]*$/.test(k) && (typeof v === 'number' || typeof v === 'boolean')) L.push(`${k} = ${v}`);
    L.push('', '# the parts at their real sizes (metres): built exactly, the style dresses them');
    const n2 = (v) => (Math.round(v * 100) / 100).toString();
    for (const r of F.parts) {
      const p = S.parts.find(q => q.id === r.id); if (!p) continue;
      const f = [p.kind === 'block' ? 'block' : p.kind];
      const pid = 'P' + (S.parts.indexOf(p) + 1);
      if (p.kind === 'block') f.push('id=' + pid);
      if (p.main) f.push('main=1');
      f.push(`at=${n2(r.cx ?? 0)},${n2(r.cy ?? 0)}`);
      if (p.est?.rot) f.push('rot=' + n2(+p.est.rot));
      if (r.z0 > 0.01) f.push('z0=' + n2(r.z0));
      if (p.kind === 'block') { f.push('w=' + n2(r.w || 10), 'd=' + n2(r.d || r.w || 10), 'h=' + n2(r.h || 6)); }
      else if (p.kind === 'cylinder') { f.push('r=' + n2(r.r || 3), 'h=' + n2(r.h || 6)); }
      else if (p.kind === 'dome') { f.push('r=' + n2(r.r || 4)); if (p.drum) f.push('drum=' + n2(+p.drum)); f.push('shape=' + (p.shape || 1)); }
      else if (p.kind === 'cone') f.push('r=' + n2(r.r || 2), 'h=' + n2(r.h || 4));
      else if (p.kind === 'pyramid') f.push('w=' + n2(r.w || (r.r || 5) * 2), 'd=' + n2(r.d || r.w || (r.r || 5) * 2), 'h=' + n2(r.h || 5));
      else if (p.kind === 'vault') f.push('w=' + n2(r.w || 10), 'd=' + n2(r.d || 6));
      if (BLOCKISH.includes(p.kind)) {
        if (p.floors) f.push('floors=' + (+p.floors));
        f.push('roof=' + (p.roof || 'flat'));
        if (p.pitch) f.push('pitch=' + (+p.pitch));
        if (p.facade) f.push('facade=' + (+p.facade));
        if (p.bays) f.push('bays=' + Math.round(+p.bays));
        if (p.winw) f.push('winw=' + Math.round(+p.winw));
        if (p.roof === 'dome') { if (p.drum) f.push('drum=' + n2(+p.drum)); f.push('shape=' + (p.shape || 1)); }
      }
      L.push('part = ' + f.join(' | '));
      // مناطق الكسوة على أوجهها
      if (p.kind === 'block') for (const face of ['front', 'right', 'back', 'left']) {
        const st = S.zones?.[p.id + ':' + face]; if (!st) continue;
        for (const z of st.zones) if (z.pts.length >= 3) L.push(`zone = id=${pid} | face=${face} | pts=${z.pts.map(q => n2(q[0]) + ',' + n2(q[1])).join(' ')} | facade=${z.facade || 7} | depth=${n2(z.depth ?? 0.3)}`);
      }
    }
    return L.join('\n') + '\n';
  }
  function pExport() {
    const nm = h('input', { class: 'input', value: S.name || 'Study_Building' }); nm.oninput = () => { S.name = nm.value.replace(/[^\w\-]+/g, '_'); };
    const pre = h('pre', { class: 'bs-pre' }, itqb());
    nm.onchange = () => pre.textContent = itqb();
    // الواجهات لم تُكتشف بعد: الملف يأخذ الأدوار والفتحات من التقدير لا من الصورة
    if (!Object.values(S.zones || {}).some(z => z.auto || z.edited)) body.append(h('div', { class: 'note' }, h('b', {}, 'الواجهات لم تُقرأ من الصور بعد. '), 'افتح «الواجهات والكسوة» مرة واحدة قبل التصدير، فتُقاس الأدوار والفتحات ومناطق الكسوة من الصورة نفسها.', h('div', { class: 'bs-row' }, h('button', { class: 'btn light', onclick: () => go('facades') }, ico('layers', 16), 'الواجهات والكسوة'))));
    body.append(h('div', { class: 'bs-card' }, field('اسم المبنى (بالإنجليزية)', nm),
      h('p', {}, 'في 3ds Max: افتح ITQ Building ← «وصف المبنى» ← «ابنِ من ملف» واختر هذا الملف. تُبنى الكتل بمقاساتها ومواقعها كما هي، ويكسوها الطراز. ويمكنك تعديل أي كتلة بعدها من خانة «Building study» في لوحة Plan & Floors.'),
      h('div', { class: 'bs-row' }, h('button', { class: 'btn primary', onclick: () => download(itqb(), (S.name || 'Study_Building') + '.itqb', 'text/plain') }, ico('download', 16), 'نزّل ملف ‎.itqb‎'),
        h('button', { class: 'btn light', onclick: () => { navigator.clipboard?.writeText(itqb()); toast('نُسخ'); } }, ico('copy', 16), 'انسخ النص'),
        h('button', { class: 'btn light', onclick: () => download(JSON.stringify(dump(), null, 1), (S.name || 'study') + '.itqstudy.json', 'application/json') }, ico('save', 16), 'احفظ الدراسة لإكمالها لاحقًا'))), pre);
  }
  const dump = () => ({ v: 1, style: S.style, type: S.type, sub: S.sub, name: S.name, settings: S.settings, known: S.known, parts: S.parts, zones: S.zones, photos: S.photos.map(p => ({ name: p.name, w: p.w, h: p.h, view: p.view, detail: p.detail, target: p.target, extent: p.extent, marks: p.marks })) });
  function loadDump(d) {
    if (!d || !Array.isArray(d.parts)) throw new Error('bad');
    Object.assign(S, { style: d.style || S.style, type: d.type || S.type, sub: d.sub || '', name: d.name, settings: d.settings || {}, known: d.known || [], parts: d.parts, zones: d.zones || {}, pending: d.photos || [] });
  }
  function save() { try { localStorage.setItem(SK, JSON.stringify(dump())); } catch { } }

  // آخر دراسة على هذا الجهاز: تعود كتلها ومقاساتها، وعلامات صورها حين تُضاف الصور نفسها
  try { const d = JSON.parse(localStorage.getItem(SK) || 'null'); if (d?.parts?.length) loadDump(d); } catch { }
  paintSteps(); paint();
}
