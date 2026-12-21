// أداة «عارض البانوراما ٣٦٠° والجولات الافتراضية»
// - عرض محلي دون رفع: الصورة لا تغادر الجهاز إلا إذا أنشأ المالك رابط مشاركة.
// - جولة بعدة مشاهد، ونقاط انتقال وملاحظات، واتجاه بداية لكل مشهد.
// - تحويل مخرجات Corona و V-Ray المكعّبة والمجسّمة وبانوراما الجوال الجزئية إلى كروية.
// - تصدير الجولة ملف HTML واحدًا يعمل دون إنترنت، وروابط مشاركة يديرها المالك.
import { h, ico, toast, download, trackUse, field, select, seg, dropzone, progressBar } from '../ui.js';
import { mountPlayer } from './viewer.js';
import { decodeFile, detectLayout, toEquirect, toJpeg, thumb, isCube, FACE_ORDERS, LAYOUTS } from './convert.js';

const API = '/api/pano';
const validId = (s) => /^[A-Za-z0-9_-]{32}$/.test(s || '');
const hashParams = () => new URLSearchParams((location.hash.split('?')[1]) || '');
const shareUrl = (id) => `${location.origin}/#/tool/panorama?p=${id}`;
const deg = (r) => Math.round(r * 180 / Math.PI);
const safeName = (s) => String(s || 'panorama').replace(/[\\/:*?"<>|]+/g, '-').slice(0, 80);

export async function renderPanorama(body) {
  body.classList.add('pano-tool');
  const p = hashParams().get('p');
  if (p !== null) return renderShared(body, p);
  return renderEditor(body);
}

/* ================= عرض رابط مشترك (للزائر دون حساب) ================= */
async function renderShared(body, id) {
  const msg = h('p', { class: 'muted center' }, 'جارٍ تحميل الجولة…');
  body.append(msg);
  const own = h('a', { class: 'btn light sm', href: '#/tool/panorama' }, ico('image-plus', 16), 'اعرض بانوراما من جهازك');
  if (!validId(id)) { msg.replaceWith(h('div', { class: 'note err' }, 'الرابط غير صحيح.'), own); return; }
  let m;
  try {
    const r = await fetch(`${API}?t=${encodeURIComponent(id)}`, { credentials: 'omit', referrerPolicy: 'no-referrer' });
    if (!r.ok) throw new Error(r.status === 404 ? 'gone' : 'net');
    m = await r.json();
  } catch (e) {
    msg.replaceWith(h('div', { class: 'note err' }, e.message === 'gone' ? 'هذه الجولة غير متاحة؛ ربما أوقف صاحبها الرابط.' : 'تعذّر الوصول إلى الجولة. تحقق من اتصال الإنترنت ثم أعد المحاولة.'), own);
    return;
  }
  trackUse('panorama');
  const tour = { title: m.title, start: m.start || 0, scenes: m.scenes.map((s, i) => ({ ...s, src: `${API}?t=${encodeURIComponent(id)}&s=${i}` })) };
  msg.remove();
  const holder = h('div', { class: 'panel pano-stage' });
  body.append(holder, h('div', { class: 'row', style: { marginTop: '12px' } }, own, shareBtn(shareUrl(id), tour.title)));
  // يفتح الرابط مباشرة بملء الشاشة دون أزرار؛ لمسة على الشاشة تُظهر سهم التحكم
  const pl = mountPlayer(holder, tour, { immersive: true, onError: () => toast('تعذّر تحميل صورة هذا المشهد. ربما أوقف صاحبها الرابط.', true) });
  pl.go(tour.start);
}

function shareBtn(url, title) {
  const b = h('button', { class: 'btn light sm', type: 'button' }, ico('send', 16), 'مشاركة الرابط');
  b.onclick = async () => {
    if (navigator.share) { try { await navigator.share({ title: title || 'جولة بانوراما ٣٦٠°', url }); return; } catch (e) { if (e?.name === 'AbortError') return; } }
    try { await navigator.clipboard.writeText(url); toast('نُسخ الرابط.'); } catch { prompt('انسخ الرابط:', url); }
  };
  return b;
}

/* ================= المحرّر ================= */
function renderEditor(body) {
  const tour = { title: '', start: 0, scenes: [] };
  let player = null, mode = 'browse', isOwner = false;

  const intro = h('div', { class: 'note info' },
    'اعرض صور البانوراما الكروية من Corona و V-Ray أو من الجوال والكاميرات ٣٦٠°، واجمع عدة غرف في جولة واحدة بنقاط انتقال بينها. ',
    'تبقى الصور على جهازك ولا تُرفع إلى أي مكان إلا إذا أنشأ مالك الموقع رابط مشاركة.');
  const dz = dropzone({
    accept: 'image/jpeg,image/png,image/webp,.jpg,.jpeg,.png,.webp', multiple: true,
    label: 'اختر صور البانوراما (مشهد أو أكثر)',
    hint: 'كروية 2:1، أو مكعّب 6×1 / 3×2 / صليب، أو مجسّمة، أو بانوراما جوال أفقية — JPG أو PNG أو WebP',
    onFiles: addFiles,
  });
  const stageWrap = h('div', { class: 'panel pano-stage', hidden: true });
  const modeHint = h('p', { class: 'muted pano-mode-hint' });
  const modeSeg = seg([['browse', 'تصفّح'], ['go', 'إضافة نقطة انتقال'], ['info', 'إضافة ملاحظة']], 'browse', (v) => { mode = v; updateModeHint(); });
  const scenePanel = h('div', { class: 'panel', hidden: true });
  const outPanel = h('div', { class: 'panel', hidden: true });
  body.append(intro, h('div', { style: { marginTop: '14px' } }, dz), stageWrap, scenePanel, outPanel);

  try { if (localStorage.getItem('itq-admin') === '1') fetch(API + '?list=1', { credentials: 'same-origin' }).then(r => { isOwner = r.ok; if (tour.scenes.length) renderOut(); }).catch(() => { }); } catch { }

  function updateModeHint() {
    modeHint.textContent = {
      browse: 'اسحب للدوران، وانقر نقرًا مزدوجًا للتقريب نحو نقطة. النقاط التفاعلية تعمل كما ستظهر للمشاهد.',
      go: tour.scenes.length < 2 ? 'أضف مشهدًا ثانيًا على الأقل لتربط بينهما. ' : 'انقر على مكان الباب أو الممر في الصورة لإضافة نقطة انتقال إلى مشهد آخر.',
      info: 'انقر على أي عنصر في الصورة (خامة، قطعة أثاث، مساحة) لإضافة ملاحظة عنه.',
    }[mode];
  }

  async function addFiles(files) {
    const prog = progressBar(); dz.after(prog.el);
    let added = 0;
    for (let i = 0; i < files.length; i++) {
      const f = files[i];
      prog.set(i / files.length, `جارٍ تجهيز ${f.name}…`);
      try {
        const raw = await decodeFile(f);
        const w = raw.width || raw.naturalWidth, hh = raw.height || raw.naturalHeight;
        const layout = detectLayout(w, hh);
        const sc = { name: f.name.replace(/\.[^.]+$/, '').slice(0, 80), raw, file: f, layout, order: 'RLUDFB', udRot: 0, hfov: 360, view: { yaw: 0, pitch: 0, fov: 80 }, hotspots: [] };
        await convertScene(sc);
        tour.scenes.push(sc); added++;
      } catch (e) { toast(`${f.name}: ${e.message}`, true, 7000); }
    }
    prog.el.remove();
    if (!added) return;
    trackUse('panorama');
    if (!player) {
      stageWrap.hidden = false;
      player = mountPlayer(stageWrap, tour, {
        alwaysShowScenes: true,
        onScene: () => renderScene(),
        onHotspot: (hs, idx) => { if (mode !== 'browse') { editHotspot(idx); return false; } },
        onError: () => toast('تعذّر عرض هذا المشهد.', true),
      });
      stageWrap.prepend(h('div', { class: 'pano-modes' }, modeSeg, modeHint));
      updateModeHint();
      player.viewer.on('tap', onTap);
      player.go(tour.scenes.length - added);
    } else { player.refresh(); player.go(tour.scenes.length - added); }
    renderOut();
  }

  async function convertScene(sc) {
    const out = await toEquirect(sc.raw, { layout: sc.layout, order: sc.order, udRot: sc.udRot, hfov: sc.hfov });
    sc.image = out.canvas; sc.src = out.canvas; sc.w = out.w; sc.h = out.h; sc.same = !!out.same;
    sc.thumb = await thumb(out.canvas);
  }

  function onTap(d) {
    const i = player.index, sc = tour.scenes[i]; if (!sc || mode === 'browse') return;
    if (mode === 'go') {
      if (tour.scenes.length < 2) { toast('أضف مشهدًا آخر أولًا لتربط بينهما.', true); return; }
      const to = (i + 1) % tour.scenes.length;
      sc.hotspots.push({ type: 'go', yaw: d.yaw, pitch: d.pitch, to, label: tour.scenes[to].name });
    } else sc.hotspots.push({ type: 'info', yaw: d.yaw, pitch: d.pitch, label: 'ملاحظة', text: '' });
    player.refresh(); renderScene();
    editHotspot(sc.hotspots.length - 1);
  }

  function editHotspot(idx) {
    const el = scenePanel.querySelector(`[data-hs="${idx}"]`);
    if (el) { el.scrollIntoView({ block: 'nearest', behavior: 'smooth' }); el.querySelector('input,select,textarea')?.focus(); }
  }

  /* ---- لوحة المشهد الحالي ---- */
  function renderScene() {
    const i = player.index, sc = tour.scenes[i];
    scenePanel.innerHTML = ''; scenePanel.hidden = !sc; if (!sc) return;
    const name = h('input', { class: 'input', value: sc.name, maxlength: 80 });
    name.oninput = () => { sc.name = name.value; };
    name.onchange = () => { player.refresh(); };
    const info = h('p', { class: 'muted' }, `النوع: ${LAYOUTS[sc.layout] || '—'} — الدقة الكروية: ${sc.w}×${sc.h}`);

    const conv = h('div');
    if (isCube(sc.layout) || sc.layout === 'partial' || sc.layout === 'stereo-tb' || !sc.same) {
      const lay = select(Object.entries(LAYOUTS), sc.layout);
      const order = select([...FACE_ORDERS, ['custom', 'ترتيب آخر…']], FACE_ORDERS.some(o => o[0] === sc.order) ? sc.order : 'custom');
      const custom = h('input', { class: 'input', dir: 'ltr', value: sc.order, maxlength: 6, placeholder: 'RLUDFB' });
      const ud = select([[0, 'دون تدوير'], [90, '90°'], [180, '180°'], [270, '270°']], sc.udRot);
      const hfov = h('input', { class: 'input', type: 'number', min: 30, max: 360, step: 5, value: sc.hfov });
      const apply = h('button', { class: 'btn sm', type: 'button' }, ico('refresh-cw', 16), 'إعادة التحويل');
      const sync = () => { const cube = /^cube|^cross/.test(lay.value); oF.hidden = !/^cube/.test(lay.value); custom.hidden = order.value !== 'custom' || oF.hidden; uF.hidden = !cube; hF.hidden = lay.value !== 'partial'; };
      const oF = field('ترتيب الوجوه في الشريط', h('div', {}, order, custom), 'R يمين، L يسار، U أعلى، D أسفل، F أمام، B خلف. إن ظهرت الحواف غير متصلة فجرّب ترتيبًا آخر.');
      const uF = field('تدوير وجهي الأعلى والأسفل', ud, 'إن ظهر السقف أو الأرضية مقلوبًا أو مُزاحًا.');
      const hF = field('التغطية الأفقية (درجة)', hfov, '360 لبانوراما الدورة الكاملة، أو أقل للجزئية.');
      lay.onchange = order.onchange = sync; sync();
      apply.onclick = async () => {
        apply.disabled = true;
        try {
          sc.layout = lay.value; sc.order = order.value === 'custom' ? custom.value.trim().toUpperCase() : order.value; sc.udRot = Number(ud.value); sc.hfov = Number(hfov.value);
          await convertScene(sc); await player.go(i); toast('أُعيد تحويل المشهد.');
        } catch (e) { toast(e.message, true, 6000); }
        apply.disabled = false;
      };
      conv.append(h('h4', {}, 'إعدادات التحويل'), h('div', { class: 'opts' }, field('نوع الملف', lay), oF, uF, hF), h('div', { class: 'row', style: { marginTop: '10px' } }, apply,
        h('button', { class: 'btn light sm', type: 'button', onclick: async () => { const { blob } = await toJpeg(sc.image, 16384, 0.93); download(blob, safeName(sc.name) + '-equirect.jpg'); } }, ico('download', 16), 'تنزيل الصورة الكروية الناتجة')));
    }

    const setStart = h('button', { class: 'btn light sm', type: 'button' }, ico('locate-fixed', 16), 'اجعل الاتجاه الحالي بداية المشهد');
    setStart.onclick = () => { sc.view = player.viewer.getView(); if (player.viewer.mode === 'planet') sc.view = { yaw: sc.view.yaw, pitch: 0, fov: 80 }; toast(`اتجاه البداية: ${deg(sc.view.yaw)}° أفقيًا، ${deg(sc.view.pitch)}° رأسيًا.`); };
    const first = h('button', { class: 'btn light sm', type: 'button', disabled: tour.start === i }, ico('home', 16), tour.start === i ? 'هذا مشهد البداية' : 'اجعله مشهد بداية الجولة');
    first.onclick = () => { tour.start = i; renderScene(); };
    const mv = (d) => {
      const j = i + d; if (j < 0 || j >= tour.scenes.length) return;
      const map = (k) => k === i ? j : k === j ? i : k;
      [tour.scenes[i], tour.scenes[j]] = [tour.scenes[j], tour.scenes[i]];
      for (const s of tour.scenes) for (const hs of s.hotspots) if (hs.type === 'go') hs.to = map(hs.to);
      tour.start = map(tour.start); player.go(j);
    };
    const del = h('button', { class: 'btn light sm', type: 'button' }, ico('trash-2', 16), 'حذف المشهد');
    del.onclick = () => {
      if (!confirm(`حذف المشهد «${sc.name}» ونقاط الانتقال إليه؟`)) return;
      tour.scenes.splice(i, 1);
      for (const s of tour.scenes) s.hotspots = s.hotspots.filter(hs => hs.type !== 'go' || hs.to !== i).map(hs => hs.type === 'go' && hs.to > i ? { ...hs, to: hs.to - 1 } : hs);
      if (tour.start >= tour.scenes.length || tour.start === i) tour.start = 0; else if (tour.start > i) tour.start--;
      if (!tour.scenes.length) { player.destroy(); player = null; stageWrap.innerHTML = ''; stageWrap.hidden = true; scenePanel.hidden = true; outPanel.hidden = true; return; }
      player.go(Math.min(i, tour.scenes.length - 1)); renderOut();
    };

    // قائمة النقاط التفاعلية
    const hsList = h('div', { class: 'pano-hs' });
    if (!sc.hotspots.length) hsList.append(h('p', { class: 'muted' }, 'لا توجد نقاط في هذا المشهد. اختر «إضافة نقطة انتقال» أو «إضافة ملاحظة» أعلى العرض ثم انقر على الصورة.'));
    sc.hotspots.forEach((hs, k) => {
      const lab = h('input', { class: 'input', value: hs.label || '', maxlength: 80, placeholder: 'العنوان الظاهر' });
      lab.oninput = () => { hs.label = lab.value; }; lab.onchange = () => player.refresh();
      let extra;
      if (hs.type === 'go') {
        extra = select(tour.scenes.map((s, j) => [j, s.name]).filter(([j]) => j !== i), hs.to);
        extra.onchange = () => { const old = tour.scenes[hs.to]?.name; hs.to = Number(extra.value); if (!hs.label || hs.label === old) { hs.label = tour.scenes[hs.to].name; lab.value = hs.label; } player.refresh(); };
      } else {
        extra = h('textarea', { class: 'input', rows: 2, maxlength: 1500, placeholder: 'نص الملاحظة: الخامة، المقاس، المورّد…' }, hs.text || '');
        extra.oninput = () => { hs.text = extra.value; };
      }
      const look = h('button', { class: 'btn light sm', type: 'button', title: 'اتجه إلى النقطة' }, ico('eye', 16));
      look.onclick = () => player.viewer.setView({ yaw: hs.yaw, pitch: hs.pitch });
      const rm = h('button', { class: 'btn light sm', type: 'button', title: 'حذف النقطة' }, ico('x', 16));
      rm.onclick = () => { sc.hotspots.splice(k, 1); player.refresh(); renderScene(); };
      hsList.append(h('div', { class: 'pano-hs-row', 'data-hs': k },
        h('span', { class: 'pano-hs-type ' + hs.type }, hs.type === 'go' ? 'انتقال' : 'ملاحظة'), lab, extra, look, rm));
    });

    scenePanel.append(
      h('h3', { style: { marginTop: 0 } }, `المشهد ${i + 1} من ${tour.scenes.length}`),
      h('div', { class: 'opts', style: { marginTop: 0 } }, field('اسم المشهد', name, 'يظهر في قائمة المشاهد وعلى نقاط الانتقال.')), info, conv,
      h('div', { class: 'row', style: { marginTop: '12px' } }, setStart, first,
        h('button', { class: 'btn light sm', type: 'button', disabled: i === 0, onclick: () => mv(-1) }, ico('arrow-right', 16), 'تقديم'),
        h('button', { class: 'btn light sm', type: 'button', disabled: i === tour.scenes.length - 1, onclick: () => mv(1) }, 'تأخير', ico('arrow-left', 16)), del),
      h('h4', {}, 'النقاط التفاعلية'), hsList);
  }

  /* ---- التصدير والمشاركة ---- */
  function renderOut() {
    outPanel.innerHTML = ''; outPanel.hidden = !tour.scenes.length; if (!tour.scenes.length) return;
    const title = h('input', { class: 'input', value: tour.title, maxlength: 120, placeholder: 'مثال: شقة التجمع — التصميم الداخلي' });
    title.oninput = () => { tour.title = title.value; };
    const res = select([[4096, '4K — أصغر حجمًا للجوال'], [6144, '6K — متوازن'], [8192, '8K — أعلى جودة']], 6144);
    const exp = h('button', { class: 'btn', type: 'button' }, ico('download', 18), 'تنزيل الجولة ملف HTML');
    const prog = progressBar(); prog.el.hidden = true;
    exp.onclick = async () => {
      exp.disabled = true; prog.el.hidden = false;
      try {
        const { exportTourHtml } = await import('./export.js');
        const blob = await exportTourHtml(tour, { maxW: Number(res.value), onProgress: (p, m) => prog.set(p, m) });
        download(blob, safeName(tour.title || 'جولة-بانوراما') + '.html', 'text/html');
        prog.set(1, `تم — حجم الملف ${(blob.size / 1048576).toFixed(1)} ميجابايت. أرسله للعميل ليفتحه في أي متصفح دون إنترنت.`);
      } catch (e) { console.error(e); prog.set(0, 'تعذّر إنشاء الملف: ' + e.message); }
      exp.disabled = false;
    };
    outPanel.append(h('h3', { style: { marginTop: 0 } }, 'مشاركة الجولة'),
      h('div', { class: 'opts', style: { marginTop: 0 } }, field('عنوان الجولة', title)),
      ownerShare(),
      h('details', { class: 'pano-offline' }, h('summary', {}, 'نسخة تعمل دون إنترنت (ملف HTML)'),
        h('div', { class: 'opts' }, field('دقة الصور في الملف', res)),
        h('div', { class: 'row', style: { marginTop: '12px' } }, exp),
        h('p', { class: 'muted' }, 'ملف واحد يحتوي الصور والعارض، يُفتح من الحاسب في أي متصفح دون إنترنت. على الجوال يُفضَّل رابط المشاركة لأن كثيرًا من الجوالات لا تفتح ملفات HTML المرسلة.'), prog.el));
  }

  function ownerShare() {
    const box = h('div', { class: 'pano-share' });
    const status = h('p', { class: 'muted', role: 'status' });
    const create = h('button', { class: 'btn', type: 'button' }, ico('link', 18), 'مشاركة رابط');
    const listBox = h('div');
    // نموذج دخول مختصر يظهر فقط إذا لم يكن هذا الجهاز مسجّلًا في لوحة التحكم
    const login = h('form', { class: 'pano-login', hidden: true, autocomplete: 'on' });
    const user = h('input', { class: 'input', name: 'username', autocomplete: 'username', placeholder: 'اسم المستخدم (إن وُجد)', dir: 'auto' });
    const pass = h('input', { class: 'input', name: 'password', type: 'password', autocomplete: 'current-password', placeholder: 'كلمة مرور لوحة التحكم', required: true });
    const remember = h('input', { type: 'checkbox', checked: true });
    const lbtn = h('button', { class: 'btn', type: 'submit' }, 'دخول وإنشاء الرابط');
    const lmsg = h('p', { class: 'muted', role: 'status' });
    login.append(h('p', { style: { margin: '0 0 8px' } }, h('b', {}, 'سجّل الدخول مرة واحدة على هذا الجهاز لإنشاء الروابط:')), user, pass,
      h('label', { class: 'check' }, remember, 'تذكّرني على هذا الجهاز ٣٠ يومًا'), h('div', { class: 'row' }, lbtn), lmsg);
    login.onsubmit = async (e) => {
      e.preventDefault(); lbtn.disabled = true; lmsg.textContent = 'جارٍ الدخول…';
      try {
        const r = await fetch('/api/admin/login', { method: 'POST', credentials: 'same-origin', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ username: user.value, password: pass.value, remember: remember.checked }) });
        const d = await r.json().catch(() => ({}));
        if (!r.ok) { lmsg.textContent = d.error || 'تعذّر الدخول.'; lbtn.disabled = false; return; }
        try { localStorage.setItem('itq-admin', '1'); } catch { }
        pass.value = ''; login.hidden = true; lmsg.textContent = ''; lbtn.disabled = false;
        share();
      } catch { lmsg.textContent = 'تعذّر الاتصال. تحقق من الإنترنت.'; lbtn.disabled = false; }
    };
    create.onclick = () => share();
    async function share() {
      create.disabled = true; login.hidden = true;
      try {
        status.textContent = 'جارٍ تجهيز الصور…';
        const jpgs = [];
        for (const s of tour.scenes) jpgs.push((await toJpeg(s.image, 8192, 0.9)).blob);
        const meta = tour.scenes.map(s => ({ name: s.name, view: s.view, hotspots: s.hotspots }));
        const post = (b) => fetch(API, { method: 'POST', credentials: 'same-origin', headers: { 'content-type': 'application/json' }, body: JSON.stringify(b) });
        let r = await post({ op: 'begin', title: tour.title, start: tour.start, scenes: meta, sizes: jpgs.map(b => b.size) });
        let d = await r.json().catch(() => ({}));
        if (r.status === 401) { status.textContent = ''; login.hidden = false; (user.value ? pass : user).focus(); create.disabled = false; return; }
        if (!r.ok) throw new Error(d.error);
        const id = d.id;
        for (let i = 0; i < jpgs.length; i++) {
          status.textContent = `جارٍ رفع المشهد ${i + 1} من ${jpgs.length}…`;
          r = await fetch(`${API}?t=${id}&s=${i}`, { method: 'PUT', credentials: 'same-origin', headers: { 'content-type': 'image/jpeg' }, body: jpgs[i] });
          if (!r.ok) throw new Error((await r.json().catch(() => ({}))).error || 'تعذّر رفع الصورة.');
        }
        r = await post({ op: 'commit', t: id }); d = await r.json(); if (!r.ok) throw new Error(d.error);
        const url = shareUrl(id);
        status.innerHTML = '';
        const copy = h('button', { class: 'btn sm', type: 'button' }, ico('copy', 16), 'نسخ الرابط');
        copy.onclick = async () => { try { await navigator.clipboard.writeText(url); toast('نُسخ الرابط.'); } catch { prompt('انسخ الرابط:', url); } };
        status.append(h('b', {}, 'الرابط جاهز ويفتح على أي جهاز مباشرة: '), h('a', { href: url, target: '_blank', rel: 'noopener', dir: 'ltr', class: 'pano-url' }, url), h('div', { class: 'row', style: { marginTop: '8px' } }, copy, shareBtn(url, tour.title)));
        try { await navigator.clipboard.writeText(url); toast('أُنشئ الرابط ونُسخ.'); } catch { toast('أُنشئ الرابط. اضغط «نسخ الرابط».'); }
        isOwner = true; loadList();
      } catch (e) { status.textContent = 'لم يكتمل إنشاء الرابط: ' + (e.message || 'تحقق من الاتصال.'); }
      create.disabled = false;
    }
    async function loadList() {
      listBox.innerHTML = '';
      try {
        const r = await fetch(API + '?list=1', { credentials: 'same-origin' }); if (!r.ok) return;
        const { tours, used, cap } = await r.json();
        listBox.append(h('h4', {}, `الروابط المشتركة (${tours.length}) — المساحة المستخدمة ${(used / 1048576).toFixed(0)} من ${(cap / 1048576).toFixed(0)} ميجابايت`));
        if (!tours.length) listBox.append(h('p', { class: 'muted' }, 'لا توجد روابط حالية.'));
        for (const t of tours) {
          const url = shareUrl(t.id);
          const stop = h('button', { class: 'btn light sm', type: 'button' }, ico('ban', 16), 'إيقاف الرابط');
          stop.onclick = async () => {
            if (!confirm(`إيقاف رابط «${t.title || 'جولة دون عنوان'}»؟ لن يُفتح بعد ذلك، لكن النسخ التي حفظها الآخرون لا تُحذف.`)) return;
            stop.disabled = true;
            const r2 = await fetch(`${API}?t=${t.id}`, { method: 'DELETE', credentials: 'same-origin' });
            if (r2.ok) { toast('أُوقف الرابط.'); loadList(); } else { toast('تعذّر إيقاف الرابط.', true); stop.disabled = false; }
          };
          listBox.append(h('div', { class: 'pano-link' },
            h('span', {}, h('b', {}, t.title || 'جولة دون عنوان'), h('small', { class: 'muted' }, ` — ${t.n} ${t.n === 1 ? 'مشهد' : t.n === 2 ? 'مشهدان' : t.n <= 10 ? 'مشاهد' : 'مشهدًا'} — ${new Date(t.created).toLocaleDateString('ar-EG')}`)),
            h('a', { class: 'btn light sm', href: url, target: '_blank', rel: 'noopener' }, ico('external-link', 16), 'فتح'),
            shareBtn(url, t.title), stop));
        }
      } catch { }
    }
    box.append(h('p', { class: 'muted' }, 'رابط تنسخه وترسله، فيفتح الجولة مباشرة على أي جوال أو حاسب دون تحميل أو حساب، بملء الشاشة. لمسة واحدة على الشاشة تُظهر سهم التحكم. ويمكنك إيقاف أي رابط لاحقًا من القائمة أدناه.'),
      h('div', { class: 'row' }, create), login, status, listBox);
    if (isOwner) loadList();
    return box;
  }
}
