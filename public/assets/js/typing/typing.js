// أداة «الكتابة باللمس»: دروس متدرجة بالأصابع الصحيحة، وتحدي السرعة في وقت محدد، واختبار الوقت، ولعبة الكلمات المتساقطة، وإحصائيات وشهادة.
// تُقرأ الضغطات من موضع المفتاح الفعلي، فتعمل الدروس العربية حتى لو كانت لغة لوحة المفاتيح في الجهاز إنجليزية.
import { h, ico, toast, download, trackUse } from '../ui.js';
import { ROWS, KEY_BY_CODE, HOME, FINGERS, FCOLORS, charMap, charOf, LESSONS, WORDS, SENTENCES, GAME_WORDS, LEVELS } from './data.js';

const SK = 'itq-typing';
const load = () => { try { return { lang: 'ar', strict: true, sound: true, showKb: true, showHands: true, progress: { ar: {}, en: {} }, hist: [], keys: { ar: {}, en: {} }, name: '', ...JSON.parse(localStorage.getItem(SK) || '{}') }; } catch { return { lang: 'ar', strict: true, sound: true, showKb: true, showHands: true, progress: { ar: {}, en: {} }, hist: [], keys: { ar: {}, en: {} }, name: '' }; } };
let st = load();
const save = () => { try { localStorage.setItem(SK, JSON.stringify(st)); } catch { } };
const rnd = (a) => a[Math.floor(Math.random() * a.length)];
const shuffle = (a) => { a = [...a]; for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
const AR_NUM = (n) => String(n);
const fmtTime = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;

/* ---------------- توليد النصوص ---------------- */
function lessonText(L, lang) {
  const allowed = [...new Set([...L.allowed])].filter(c => c !== ' ');
  if (L.kind === 'sentences') return shuffle(SENTENCES[lang]).slice(0, 4).join(' ');
  if (L.kind === 'para') return shuffle(SENTENCES[lang]).slice(0, 7).join(' ');
  if (L.kind === 'words') return shuffle(WORDS[lang]).slice(0, 26).join(' ');
  const focus = [...new Set([...L.focus])];
  const words = WORDS[lang].filter(w => [...w].every(c => allowed.includes(c)));
  const out = [];
  // تمهيد: تكرار الحروف الجديدة
  for (let i = 0; i < 6; i++) out.push(Array.from({ length: 2 + (i % 3) }, () => rnd(focus)).join(''));
  // كلمات حقيقية إن وجدت، وإلا مقاطع من الحروف المسموحة مع التركيز على الجديدة
  for (let i = 0; i < 16; i++) {
    if (words.length >= 5 && i % 2) out.push(rnd(words));
    else out.push(Array.from({ length: 3 + Math.floor(Math.random() * 3) }, (_, k) => (k % 2 ? rnd(focus) : rnd(allowed))).join(''));
  }
  return out.join(' ');
}
function weakText(lang) {
  const ks = Object.entries(st.keys[lang] || {}).filter(([c, v]) => c !== ' ' && v.n >= 5).map(([c, v]) => [c, v.e / v.n]).sort((a, b) => b[1] - a[1]).slice(0, 5).map(x => x[0]);
  if (!ks.length) return null;
  const words = WORDS[lang].filter(w => ks.some(c => w.includes(c)));
  const out = [];
  for (let i = 0; i < 24; i++) out.push(i % 3 === 0 ? Array.from({ length: 3 }, () => rnd(ks)).join('') : rnd(words.length ? words : ks));
  return { text: out.join(' '), keys: ks };
}
const testText = (lang) => shuffle([...SENTENCES[lang], ...SENTENCES[lang]]).join(' ');

/* ---------------- الصوت ---------------- */
let actx = null;
function beep() {
  if (!st.sound) return;
  try { actx = actx || new AudioContext(); const o = actx.createOscillator(), g = actx.createGain(); o.type = 'square'; o.frequency.value = 180; g.gain.value = 0.04; o.connect(g); g.connect(actx.destination); o.start(); o.stop(actx.currentTime + 0.07); } catch { }
}

/* ---------------- لوحة المفاتيح واليدان ---------------- */
function keyboardEl(lang) {
  const wrap = h('div', { class: 'ty-kb', dir: 'ltr' });
  const keys = {};
  for (const row of ROWS) {
    const r = h('div', { class: 'ty-row' });
    for (const k of row) {
      const main = lang === 'ar' ? k.ar : k.en, sh = lang === 'ar' ? k.arS : k.enS;
      const el = h('div', { class: 'ty-key' + (HOME[k.code] ? ' bump' : '') + (k.w > 1 ? ' wide' : ''), style: { flex: k.w } },
        sh && sh.length <= 2 && k.code.startsWith('Key') && lang === 'ar' ? h('small', {}, sh) : null, h('span', {}, main === ' ' ? '' : main));
      el.style.setProperty('--fc', FCOLORS[k.f]);
      keys[k.code] = el; r.append(el);
    }
    wrap.append(r);
  }
  return { el: wrap, keys };
}
function handsEl() {
  // يدان مبسطتان: لكل إصبع معرّف f0…f9
  const NS = 'http://www.w3.org/2000/svg', svg = document.createElementNS(NS, 'svg');
  svg.setAttribute('viewBox', '0 0 560 190'); svg.classList.add('ty-hands');
  const R = (x, y, w, hh, rx, id) => { const r = document.createElementNS(NS, 'rect'); Object.entries({ x, y, width: w, height: hh, rx }).forEach(([k, v]) => r.setAttribute(k, v)); if (id != null) r.dataset.f = id; svg.append(r); return r; };
  // اليد اليسرى
  R(30, 95, 200, 90, 30); [[38, 48, 70, 0], [78, 22, 96, 1], [120, 10, 108, 2], [162, 22, 96, 3]].forEach(([x, y, hh, f]) => R(x, y, 34, hh, 17, f));
  const t1 = R(200, 92, 34, 80, 17, 4); t1.setAttribute('transform', 'rotate(-38 217 132)');
  // اليد اليمنى
  R(330, 95, 200, 90, 30); [[364, 22, 96, 6], [406, 10, 108, 7], [448, 22, 96, 8], [488, 48, 70, 9]].forEach(([x, y, hh, f]) => R(x, y, 34, hh, 17, f));
  const t2 = R(326, 92, 34, 80, 17, 5); t2.setAttribute('transform', 'rotate(38 343 132)');
  return svg;
}

/* ---------------- محرك التمرين ---------------- */
// ينشئ واجهة الكتابة ويعيد Promise بالنتيجة عند الانتهاء أو null عند الإلغاء
function practice(host, { text, lang, title, sub, timeLimit = 0, countdown = 0, onTick }) {
  return new Promise((resolve) => {
    const cmap = charMap(lang), dir = lang === 'ar' ? 'rtl' : 'ltr';
    let idx = 0, t0 = 0, keystrokes = 0, wrong = 0, done = false, raf = 0, warnTm = 0;
    const marks = new Array(text.length).fill(0); // 0 لم يُكتب، 1 صحيح، 2 خطأ
    const kstats = st.keys[lang] = st.keys[lang] || {};
    const statW = h('b', {}, '0'), statA = h('b', {}, '100%'), statT = h('b', {}, timeLimit ? fmtTime(timeLimit) : countdown ? fmtTime(countdown) : '0:00'), statP = h('b', {}, '0%');
    const bar = h('div', { class: 'ty-bar' }, h('i', {}));
    const txt = h('div', { class: 'ty-text', dir });
    const spans = [...text].map(c => h('span', {}, c === ' ' ? ' ' : c));
    // تجميع الحروف في كلمات حتى لا تنكسر الكلمة عند نهاية السطر
    let word = h('span', { class: 'ty-w' });
    spans.forEach((s, i) => { word.append(s); if (text[i] === ' ') { txt.append(word); word = h('span', { class: 'ty-w' }); } }); txt.append(word);
    const hint = h('div', { class: 'ty-hint' });
    const warn = h('div', { class: 'ty-warn hidden' });
    const kb = keyboardEl(lang), hands = handsEl();
    const quit = h('button', { type: 'button', class: 'btn ghost sm' }, ico('x', 14), 'إنهاء');
    const restart = h('button', { type: 'button', class: 'btn ghost sm' }, ico('rotate-ccw', 14), 'من البداية');
    const box = h('div', { class: 'ty-practice' },
      h('div', { class: 'ty-phead' }, h('div', {}, h('h3', {}, title), sub ? h('p', { class: 'muted' }, sub) : null), h('div', { class: 'row', style: { gap: '6px' } }, restart, quit)),
      h('div', { class: 'ty-stats' }, h('div', {}, h('small', {}, 'السرعة (كلمة/دقيقة)'), statW), h('div', {}, h('small', {}, 'الدقة'), statA), h('div', {}, h('small', {}, countdown ? 'الوقت المتبقي' : timeLimit ? 'الوقت المتبقي' : 'الوقت'), statT), h('div', {}, h('small', {}, 'الإنجاز'), statP)),
      countdown ? bar : null, warn, txt, hint, st.showHands ? hands : null, st.showKb ? kb.el : null,
      h('p', { class: 'muted center', style: { fontSize: '12.5px', margin: '6px 0 0' } }, 'لا تنظر إلى يديك. ابدأ الكتابة مباشرة — الوقت يبدأ مع أول ضغطة.'));
    host.innerHTML = ''; host.append(box);

    const elapsed = () => t0 ? (performance.now() - t0) / 1000 : 0;
    const correctChars = () => marks.filter(m => m === 1).length;
    const wpm = () => { const e = elapsed(); return e < 1 ? 0 : Math.round(correctChars() / 5 / (e / 60)); };
    const acc = () => keystrokes ? Math.max(0, Math.round((keystrokes - wrong) / keystrokes * 100)) : 100;
    function paint() {
      spans.forEach((s, i) => { s.className = marks[i] === 1 ? 'ok' : marks[i] === 2 ? 'bad' : ''; });
      if (spans[idx]) { spans[idx].classList.add('cur'); const tr = txt.getBoundingClientRect(), sr = spans[idx].getBoundingClientRect(); if (sr.bottom > tr.bottom - 8 || sr.top < tr.top) txt.scrollTop += sr.top - tr.top - 40; }
      statP.textContent = Math.round(idx / text.length * 100) + '%';
      // المفتاح والإصبع التاليان
      Object.values(kb.keys).forEach(k => k.classList.remove('next', 'nshift'));
      hands.querySelectorAll('[data-f]').forEach(r => { r.style.fill = ''; });
      const ch = text[idx], m = ch && (cmap[ch] || (ch === 'ل' && text[idx + 1] === 'ا' ? null : null));
      if (m) {
        kb.keys[m.k.code]?.classList.add('next');
        const fingers = [m.k.f];
        if (m.shift) { const sk = m.k.f <= 4 ? 'ShiftRight' : 'ShiftLeft'; kb.keys[sk]?.classList.add('next', 'nshift'); fingers.push(m.k.f <= 4 ? 9 : 0); }
        fingers.forEach(f => { const r = hands.querySelector(`[data-f="${f}"]`); if (r) r.style.fill = FCOLORS[f]; });
        hint.innerHTML = ''; hint.append(h('span', { style: { background: FCOLORS[m.k.f] } }), `${ch === ' ' ? 'المسافة' : '«' + ch + '»'} — ${FINGERS[m.k.f]}${m.shift ? ` مع Shift بـ${m.k.f <= 4 ? 'الخنصر الأيمن' : 'الخنصر الأيسر'}` : ''}`);
      } else hint.textContent = '';
    }
    function tick() {
      if (done) return;
      const e = elapsed();
      statW.textContent = AR_NUM(wpm()); statA.textContent = acc() + '%';
      if (countdown) { const left = Math.max(0, countdown - e); statT.textContent = fmtTime(Math.ceil(left)); bar.firstChild.style.width = (left / countdown * 100) + '%'; bar.classList.toggle('low', left < countdown * 0.25); if (t0 && left <= 0) return finish(false); }
      else if (timeLimit) { const left = Math.max(0, timeLimit - e); statT.textContent = fmtTime(Math.ceil(left)); if (t0 && left <= 0) return finish(true); }
      else statT.textContent = fmtTime(e);
      onTick?.(e);
      raf = requestAnimationFrame(tick);
    }
    function finish(completed) {
      if (done) return; done = true; cancelAnimationFrame(raf); off();
      const res = { wpm: wpm(), acc: acc(), time: Math.round(elapsed()), chars: idx, errors: wrong, completed: completed && (idx >= text.length || !!timeLimit), timeout: !completed };
      save(); resolve(res);
    }
    function hit(ch) {
      if (!t0) t0 = performance.now();
      const exp = text[idx];
      // مفتاح «لا» يكتب حرفين معًا
      if (ch === 'لا') { if (text.substr(idx, 2) === 'لا') { hit('ل'); hit('ا'); return; } ch = 'ل'; }
      keystrokes++;
      const ks = kstats[exp] = kstats[exp] || { n: 0, e: 0 }; ks.n++;
      if (ch === exp) { marks[idx] = marks[idx] === 2 ? 2 : 1; idx++; }
      else {
        wrong++; ks.e++; beep();
        kb.keys[cmap[ch]?.k.code]?.classList.add('err'); setTimeout(() => Object.values(kb.keys).forEach(k => k.classList.remove('err')), 220);
        if (st.strict) marks[idx] = 2; else { marks[idx] = 2; idx++; }
      }
      paint();
      if (idx >= text.length) finish(true);
    }
    function onKey(e) {
      if (done || e.ctrlKey || e.altKey || e.metaKey) return;
      if (e.target.closest?.('input,textarea,select')) return;
      const k = KEY_BY_CODE[e.code]; if (!k) return;
      e.preventDefault();
      if (k.code.startsWith('Shift')) { kb.keys[k.code]?.classList.add('down'); return; }
      kb.keys[k.code]?.classList.add('down'); setTimeout(() => kb.keys[k.code]?.classList.remove('down'), 120);
      if (e.code === 'Backspace') { if (!st.strict && idx > 0) { idx--; marks[idx] = 0; paint(); } return; }
      // تنبيه إن كانت لوحة المفاتيح في النظام بلغة أخرى (لا يؤثر على التمرين)
      const sysAr = /[؀-ۿ]/.test(e.key), sysLat = /^[a-zA-Z]$/.test(e.key);
      if ((lang === 'ar' && sysLat) || (lang === 'en' && sysAr)) { warn.textContent = lang === 'ar' ? 'لوحة المفاتيح في جهازك على الإنجليزية — التمرين يعمل، لكن حوّلها إلى العربية (Alt + Shift) لتتعود على الكتابة الحقيقية.' : 'Your system keyboard is set to Arabic — the drill still works, but switch to English (Alt + Shift).'; warn.classList.remove('hidden'); clearTimeout(warnTm); warnTm = setTimeout(() => warn.classList.add('hidden'), 6000); }
      const ch = charOf(e.code, e.shiftKey, lang); if (ch) hit(ch);
    }
    const onUp = (e) => { if (e.code?.startsWith('Shift')) kb.keys[e.code]?.classList.remove('down'); };
    const off = () => { document.removeEventListener('keydown', onKey, true); document.removeEventListener('keyup', onUp, true); };
    document.addEventListener('keydown', onKey, true); document.addEventListener('keyup', onUp, true);
    quit.onclick = () => { if (done) return; done = true; cancelAnimationFrame(raf); off(); save(); resolve(null); };
    restart.onclick = () => { done = true; cancelAnimationFrame(raf); off(); resolve({ restart: true }); };
    // إيقاف المستمع إن غادر المستخدم الصفحة
    const watch = setInterval(() => { if (!box.isConnected) { clearInterval(watch); if (!done) { done = true; cancelAnimationFrame(raf); off(); } } }, 1000);
    paint(); raf = requestAnimationFrame(tick);
  });
}

function stars(r, L) {
  if (!r || r.acc < L.acc || r.wpm < L.target) return 0;
  if (r.wpm >= L.target * 1.5 && r.acc >= 98) return 3;
  if (r.wpm >= L.target * 1.25 && r.acc >= 95) return 2;
  return 1;
}
const starEl = (n) => h('span', { class: 'ty-stars' }, ...[0, 1, 2].map(i => h('i', { class: i < n ? 'on' : '' }, '★')));
function record(mode, r, extra = {}) {
  st.hist.push({ d: Date.now(), mode, lang: st.lang, wpm: r.wpm, acc: r.acc, time: r.time, ...extra });
  st.hist = st.hist.slice(-200); save();
}
function resultCard(r, { title, ok, msg, again, next, back }) {
  return h('div', { class: 'ty-result ' + (ok ? 'ok' : 'no') },
    h('div', { class: 'ty-ricon' }, ico(ok ? 'trophy' : 'rotate-ccw', 34)), h('h3', {}, title), msg ? h('p', {}, msg) : null,
    h('div', { class: 'ty-stats' }, h('div', {}, h('small', {}, 'السرعة'), h('b', {}, r.wpm + ' كلمة/د')), h('div', {}, h('small', {}, 'الدقة'), h('b', {}, r.acc + '%')), h('div', {}, h('small', {}, 'الوقت'), h('b', {}, fmtTime(r.time))), h('div', {}, h('small', {}, 'الأخطاء'), h('b', {}, String(r.errors)))),
    h('div', { class: 'row', style: { gap: '8px', justifyContent: 'center', flexWrap: 'wrap', marginTop: '12px' } },
      next ? h('button', { type: 'button', class: 'btn', onclick: next }, 'التالي', ico('arrow-left', 16)) : null,
      again ? h('button', { type: 'button', class: next ? 'btn light' : 'btn', onclick: again }, ico('rotate-ccw', 16), 'إعادة') : null,
      back ? h('button', { type: 'button', class: 'btn ghost', onclick: back }, 'رجوع') : null));
}

/* ---------------- الواجهة الرئيسية ---------------- */
export function renderTyping(root) {
  trackUse('typing');
  const main = h('div', { class: 'ty-main' });
  const tabs = h('div', { class: 'ty-tabs' });
  const langSel = h('div', { class: 'seg' });
  const MODES = [['lessons', 'الدروس', 'graduation-cap'], ['challenge', 'تحدي السرعة', 'timer'], ['test', 'اختبار الوقت', 'gauge'], ['game', 'لعبة الكلمات', 'gamepad-2'], ['stats', 'إحصائياتي والشهادة', 'chart-column']];
  let mode = 'lessons';
  const paintTabs = () => {
    tabs.innerHTML = '';
    for (const [k, t, i] of MODES) tabs.append(h('button', { type: 'button', class: k === mode ? 'on' : '', onclick: () => { mode = k; paintTabs(); show(); } }, ico(i, 16), t));
    langSel.innerHTML = '';
    for (const [k, t] of [['ar', 'العربية'], ['en', 'English']]) langSel.append(h('button', { type: 'button', class: st.lang === k ? 'on' : '', onclick: () => { st.lang = k; save(); paintTabs(); show(); } }, t));
  };
  const opt = (key, label) => { const c = h('input', { type: 'checkbox', checked: !!st[key] }); c.onchange = () => { st[key] = c.checked; save(); }; return h('label', { class: 'check' }, c, ' ' + label); };
  const opts = h('div', { class: 'ty-opts' }, langSel, opt('strict', 'لا يتقدم المؤشر عند الخطأ'), opt('sound', 'صوت عند الخطأ'), opt('showKb', 'إظهار لوحة المفاتيح'), opt('showHands', 'إظهار اليدين'));
  const mobile = matchMedia('(pointer: coarse)').matches && !matchMedia('(pointer: fine)').matches;
  root.append(h('div', { class: 'ty-app' }, mobile ? h('div', { class: 'note warn' }, 'هذه الأداة تحتاج لوحة مفاتيح حقيقية. افتحها من الحاسوب، أو صِل لوحة مفاتيح بجهازك.') : null, tabs, opts, main));
  paintTabs();

  function show() {
    main.innerHTML = '';
    ({ lessons: showLessons, challenge: showChallenge, test: showTest, game: showGame, stats: showStats })[mode]();
  }

  /* ----- الدروس ----- */
  function showLessons() {
    const lang = st.lang, prog = st.progress[lang] = st.progress[lang] || {}, list = LESSONS[lang];
    const firstOpen = list.findIndex(L => !prog[L.i]?.stars);
    const grid = h('div', { class: 'ty-lessons' });
    list.forEach((L) => {
      const p = prog[L.i], locked = L.i > 0 && !prog[L.i - 1]?.stars && L.i > (firstOpen < 0 ? 99 : firstOpen);
      grid.append(h('button', { type: 'button', class: 'ty-lesson' + (locked ? ' locked' : '') + (p?.stars ? ' done' : '') + (L.i === firstOpen ? ' cur' : ''), disabled: locked, onclick: () => runLesson(L) },
        h('span', { class: 'ty-num' }, String(L.i + 1)), h('b', {}, L.t), L.n && L.n.length < 10 ? h('span', { class: 'ty-keys', dir: lang === 'ar' ? 'rtl' : 'ltr' }, [...L.n].join(' ')) : null,
        h('small', { class: 'muted' }, `الهدف: ${L.target} كلمة/د بدقة ${L.acc}%`), p ? starEl(p.stars) : locked ? ico('lock', 14) : null));
    });
    const weak = weakText(lang);
    main.append(h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'الدروس المتدرجة'),
      h('p', { class: 'muted' }, 'ابدأ بصف البداية وتقدّم درسًا بعد درس. كل درس يُفتح بعد اجتياز السابق بالسرعة والدقة المطلوبتين. النجوم: ★ اجتياز، ★★ سرعة أعلى بـ 25% ودقة 95%، ★★★ سرعة أعلى بـ 50% ودقة 98%.'),
      weak ? h('div', { class: 'note info', style: { display: 'flex', alignItems: 'center', gap: '10px', flexWrap: 'wrap' } }, `أضعف الحروف لديك: ${weak.keys.join(' ')}`, h('button', { type: 'button', class: 'btn sm', onclick: () => runFree('تمرين مخصص على أضعف الحروف', weak.text) }, 'تمرين عليها')) : null,
      grid));
  }
  async function runLesson(L) {
    const lang = st.lang;
    const r = await practice(main, { text: lessonText(L, lang), lang, title: `الدرس ${L.i + 1}: ${L.t}`, sub: L.d });
    if (!r) return show(); if (r.restart) return runLesson(L);
    const s = stars(r, L), prog = st.progress[lang];
    if (s > (prog[L.i]?.stars || 0) || !prog[L.i]) prog[L.i] = { stars: Math.max(s, prog[L.i]?.stars || 0), wpm: Math.max(r.wpm, prog[L.i]?.wpm || 0), acc: r.acc };
    record('lesson', r, { lesson: L.i }); save();
    const nextL = LESSONS[lang][L.i + 1];
    main.innerHTML = '';
    main.append(resultCard(r, { title: s ? `أحسنت! اجتزت الدرس ${'★'.repeat(s)}` : 'لم تصل إلى الهدف بعد', ok: !!s,
      msg: s ? (nextL ? `فُتح الدرس التالي: ${nextL.t}` : 'أنهيت كل الدروس! جرّب اختبار الوقت واحصل على شهادتك.') : `المطلوب ${L.target} كلمة/دقيقة بدقة ${L.acc}% على الأقل. ركّز على الدقة أولًا ولا تنظر إلى يديك.`,
      again: () => runLesson(L), next: s && nextL ? () => runLesson(nextL) : null, back: show }));
  }
  async function runFree(title, text) {
    const r = await practice(main, { text, lang: st.lang, title });
    if (!r) return show(); if (r.restart) return runFree(title, text);
    record('drill', r); main.innerHTML = ''; main.append(resultCard(r, { title: 'انتهى التمرين', ok: true, again: () => runFree(title, text), back: show }));
  }

  /* ----- تحدي السرعة: جملة في وقت محدد بسرعة مستهدفة ----- */
  function showChallenge() {
    const lvl = h('div', { class: 'ty-levels' });
    let target = st.chTarget || 20;
    const paint = () => { lvl.innerHTML = ''; for (const [v, t] of LEVELS) lvl.append(h('button', { type: 'button', class: v === target ? 'on' : '', onclick: () => { target = v; st.chTarget = v; save(); paint(); } }, h('b', {}, v + ' كلمة/د'), h('small', {}, t))); };
    paint();
    const go = h('button', { type: 'button', class: 'btn' }, ico('play', 16), 'ابدأ التحدي');
    go.onclick = () => runChallenge(target, 1);
    main.append(h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'تحدي السرعة'),
      h('p', { class: 'muted' }, 'تظهر لك جملة ووقت محسوب حسب السرعة التي تختارها. اكتبها كاملة قبل انتهاء الوقت وبدقة 90% على الأقل لتنتقل إلى الجملة التالية. عشر جمل متتالية = اجتياز المستوى.'),
      lvl, h('div', { style: { marginTop: '12px' } }, go)));
  }
  async function runChallenge(target, n) {
    const lang = st.lang, text = rnd(SENTENCES[lang]);
    const limit = Math.max(4, Math.ceil(text.length / 5 / target * 60));
    const r = await practice(main, { text, lang, title: `تحدي ${target} كلمة/دقيقة — الجملة ${n} من 10`, sub: `لديك ${limit} ثانية لهذه الجملة. يبدأ العد مع أول ضغطة.`, countdown: limit });
    if (!r) return show(); if (r.restart) return runChallenge(target, n);
    const ok = r.completed && !r.timeout && r.acc >= 90;
    record('challenge', r, { target, ok });
    main.innerHTML = '';
    if (ok && n >= 10) { st.chBest = Math.max(st.chBest || 0, target); save(); main.append(resultCard(r, { title: `اجتزت مستوى ${target} كلمة/دقيقة!`, ok: true, msg: 'جرّب المستوى الأعلى.', again: () => runChallenge(target, 1), back: show })); return; }
    main.append(resultCard(r, { title: ok ? `ممتاز — الجملة ${n} من 10` : r.timeout ? 'انتهى الوقت' : 'الدقة أقل من 90%', ok,
      msg: ok ? 'استعد للجملة التالية.' : 'أعد المحاولة من الجملة الأولى في هذا المستوى، أو اختر مستوى أسهل.',
      next: ok ? () => runChallenge(target, n + 1) : null, again: () => runChallenge(target, 1), back: show }));
  }

  /* ----- اختبار الوقت ----- */
  function showTest() {
    let dur = st.testDur || 60;
    const seg = h('div', { class: 'seg' });
    const paint = () => { seg.innerHTML = ''; for (const [v, t] of [[60, 'دقيقة'], [120, 'دقيقتان'], [180, '3 دقائق'], [300, '5 دقائق']]) seg.append(h('button', { type: 'button', class: v === dur ? 'on' : '', onclick: () => { dur = v; st.testDur = v; save(); paint(); } }, t)); };
    paint();
    const best = Math.max(0, ...st.hist.filter(x => x.mode === 'test' && x.lang === st.lang).map(x => x.wpm));
    main.append(h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'اختبار الوقت'),
      h('p', { class: 'muted' }, 'اكتب أكبر قدر ممكن من النص بدقة خلال الوقت المحدد، فتُحسب سرعتك الحقيقية. أفضل نتيجة لك: ' + (best ? best + ' كلمة/دقيقة' : 'لا يوجد بعد')),
      h('div', { class: 'row', style: { gap: '10px', flexWrap: 'wrap' } }, seg, h('button', { type: 'button', class: 'btn', onclick: () => runTest(dur) }, ico('play', 16), 'ابدأ الاختبار'))));
  }
  async function runTest(dur) {
    const r = await practice(main, { text: testText(st.lang), lang: st.lang, title: `اختبار ${fmtTime(dur)} دقيقة`, timeLimit: dur });
    if (!r) return show(); if (r.restart) return runTest(dur);
    record('test', r, { dur });
    const lv = [...LEVELS].reverse().find(([v]) => r.wpm >= v);
    main.innerHTML = ''; main.append(resultCard(r, { title: lv ? `مستواك: ${lv[1]}` : 'بداية جيدة!', ok: true, msg: 'تحتسب الشهادة من أفضل نتيجة لك في اختبار الوقت بدقة 90% فأكثر.', again: () => runTest(dur), back: show }));
  }

  /* ----- لعبة الكلمات المتساقطة ----- */
  function showGame() {
    const lang = st.lang, dir = lang === 'ar' ? 'rtl' : 'ltr';
    const area = h('div', { class: 'ty-game' }), input = h('div', { class: 'ty-gin', dir }), hud = h('div', { class: 'ty-ghud' });
    const startB = h('button', { type: 'button', class: 'btn' }, ico('play', 16), 'ابدأ اللعب');
    const overlay = h('div', { class: 'ty-gover' }, h('h3', {}, 'الكلمات المتساقطة'), h('p', {}, 'اكتب الكلمة قبل أن تصل إلى الأسفل ثم اضغط المسافة. تزداد السرعة مع كل مستوى، ولديك 5 محاولات.'), startB);
    area.append(overlay);
    main.append(h('div', { class: 'panel' }, hud, area, input));
    let words = [], buf = '', score = 0, lives = 5, level = 1, last = 0, spawnAt = 0, raf = 0, running = false, typed = 0;
    const paintHud = () => { hud.innerHTML = ''; hud.append(h('span', {}, 'النقاط: ', h('b', {}, String(score))), h('span', {}, 'المستوى: ', h('b', {}, String(level))), h('span', {}, 'المحاولات: ', h('b', {}, '❤'.repeat(lives)))); };
    const paintIn = () => { input.textContent = buf || '…'; words.forEach(w => w.el.classList.toggle('match', !!buf && w.t.startsWith(buf))); };
    function spawn() {
      const t = rnd(GAME_WORDS[lang]), el = h('div', { class: 'ty-fw', dir }, t);
      area.append(el); const x = 5 + Math.random() * 75;
      el.style.left = x + '%'; words.push({ t, el, y: -30 });
    }
    function loop(ts) {
      if (!running) return;
      const dt = last ? (ts - last) / 1000 : 0; last = ts;
      const H = area.clientHeight, speed = 28 + level * 9;
      if (ts > spawnAt) { spawn(); spawnAt = ts + Math.max(700, 2400 - level * 170); }
      for (const w of [...words]) {
        w.y += speed * dt; w.el.style.top = w.y + 'px';
        if (w.y > H - 26) { w.el.remove(); words = words.filter(x => x !== w); lives--; beep(); paintHud(); if (lives <= 0) return over(); }
      }
      raf = requestAnimationFrame(loop);
    }
    function over() {
      running = false; cancelAnimationFrame(raf); off();
      words.forEach(w => w.el.remove()); words = [];
      const best = st.gameBest?.[lang] || 0; if (score > best) { st.gameBest = { ...(st.gameBest || {}), [lang]: score }; save(); }
      overlay.innerHTML = ''; overlay.append(h('h3', {}, 'انتهت اللعبة'), h('p', {}, `النقاط: ${score} — المستوى ${level} — أفضل نتيجة: ${Math.max(best, score)}`), startB); overlay.classList.remove('hidden');
    }
    function onKey(e) {
      if (!running || e.ctrlKey || e.altKey || e.metaKey || e.target.closest?.('input,textarea,select')) return;
      if (!KEY_BY_CODE[e.code]) return; e.preventDefault();
      if (e.code === 'Backspace') { buf = buf.slice(0, -1); return paintIn(); }
      if (e.code === 'Space' || e.code === 'Enter') {
        const w = words.find(x => x.t === buf);
        if (w) { w.el.classList.add('hit'); setTimeout(() => w.el.remove(), 200); words = words.filter(x => x !== w); score += w.t.length * level; typed++; if (typed % 8 === 0) level++; paintHud(); }
        else if (buf) beep();
        buf = ''; return paintIn();
      }
      const ch = charOf(e.code, e.shiftKey, lang); if (ch) { buf += ch; paintIn(); }
    }
    const off = () => document.removeEventListener('keydown', onKey, true);
    startB.onclick = () => { words.forEach(w => w.el.remove()); words = []; buf = ''; score = 0; lives = 5; level = 1; typed = 0; last = 0; spawnAt = 0; running = true; overlay.classList.add('hidden'); paintHud(); paintIn(); document.addEventListener('keydown', onKey, true); raf = requestAnimationFrame(loop); };
    const watch = setInterval(() => { if (!area.isConnected) { clearInterval(watch); running = false; cancelAnimationFrame(raf); off(); } }, 800);
    paintHud(); paintIn();
  }

  /* ----- الإحصائيات والشهادة ----- */
  function showStats() {
    const lang = st.lang, H = st.hist.filter(x => x.lang === lang);
    const tests = H.filter(x => x.mode === 'test' && x.acc >= 90), best = tests.reduce((a, x) => x.wpm > (a?.wpm || 0) ? x : a, null);
    const total = H.reduce((a, x) => a + (x.time || 0), 0);
    const done = Object.values(st.progress[lang] || {}).filter(p => p.stars).length;
    // منحنى السرعة لآخر 30 تمرينًا
    const pts = H.slice(-30), mx = Math.max(20, ...pts.map(p => p.wpm));
    const NS = 'http://www.w3.org/2000/svg', svg = document.createElementNS(NS, 'svg'); svg.setAttribute('viewBox', '0 0 600 160'); svg.classList.add('ty-chart');
    if (pts.length > 1) {
      const path = document.createElementNS(NS, 'polyline');
      path.setAttribute('points', pts.map((p, i) => `${10 + i * 580 / (pts.length - 1)},${150 - p.wpm / mx * 135}`).join(' ')); svg.append(path);
      pts.forEach((p, i) => { const c = document.createElementNS(NS, 'circle'); c.setAttribute('cx', 10 + i * 580 / (pts.length - 1)); c.setAttribute('cy', 150 - p.wpm / mx * 135); c.setAttribute('r', 3.5); svg.append(c); });
    }
    // خريطة الأخطاء على لوحة المفاتيح
    const kb = keyboardEl(lang), cm = charMap(lang), ks = st.keys[lang] || {};
    Object.values(kb.keys).forEach(k => { k.style.setProperty('--fc', '#f1f5f9'); });
    for (const [c, v] of Object.entries(ks)) {
      const m = cm[c]; if (!m || v.n < 3 || c === ' ') continue;
      const rate = v.e / v.n, el = kb.keys[m.k.code]; if (!el) continue;
      el.style.setProperty('--fc', rate > 0.15 ? '#f87171' : rate > 0.07 ? '#fbbf24' : '#86efac'); el.title = `${c}: ${Math.round(rate * 100)}% أخطاء من ${v.n} ضغطة`;
    }
    const name = h('input', { class: 'input', value: st.name || '', placeholder: 'اسمك كما يظهر في الشهادة' });
    name.oninput = () => { st.name = name.value; save(); };
    const cert = h('button', { type: 'button', class: 'btn', disabled: !best }, ico('award', 16), 'تنزيل الشهادة');
    cert.onclick = () => certificate(name.value.trim() || 'متدرب', best, lang);
    const reset = h('button', { type: 'button', class: 'btn ghost sm' }, 'مسح كل التقدم');
    reset.onclick = () => { if (!confirm('مسح كل الدروس والإحصائيات على هذا الجهاز؟')) return; st = { ...load(), progress: { ar: {}, en: {} }, hist: [], keys: { ar: {}, en: {} } }; save(); show(); };
    main.append(h('div', { class: 'ty-sgrid' },
      h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'ملخص'),
        h('div', { class: 'ty-stats' }, h('div', {}, h('small', {}, 'أفضل سرعة (اختبار)'), h('b', {}, best ? best.wpm + ' كلمة/د' : '—')), h('div', {}, h('small', {}, 'الدروس المجتازة'), h("b", {}, `${done} من ${LESSONS[lang].length}`)), h('div', {}, h('small', {}, 'وقت التمرين'), h('b', {}, Math.round(total / 60) + ' دقيقة')), h('div', {}, h('small', {}, 'التمارين'), h('b', {}, String(H.length)))),
        h('h4', {}, 'تطور السرعة (آخر 30 تمرينًا)'), pts.length > 1 ? svg : h('p', { class: 'muted' }, 'تمرّن أكثر ليظهر المنحنى.')),
      h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'خريطة أخطائك'), h('p', { class: 'muted' }, 'الأخضر دقيق، والأصفر متوسط، والأحمر يحتاج تمرينًا.'), kb.el),
      h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'شهادة إتمام'), h('p', { class: 'muted' }, 'تُصدر بأفضل نتيجة لك في «اختبار الوقت» بدقة 90% فأكثر.'), name, h('div', { class: 'row', style: { gap: '8px', marginTop: '10px' } }, cert, reset))));
  }
  function certificate(name, best, lang) {
    const W = 2480, Hh = 1754, c = document.createElement('canvas'); c.width = W; c.height = Hh; const x = c.getContext('2d');
    x.fillStyle = '#fbfaf6'; x.fillRect(0, 0, W, Hh);
    x.strokeStyle = '#0f766e'; x.lineWidth = 22; x.strokeRect(60, 60, W - 120, Hh - 120); x.strokeStyle = '#c9a227'; x.lineWidth = 6; x.strokeRect(110, 110, W - 220, Hh - 220);
    x.textAlign = 'center'; x.direction = 'rtl'; const F = getComputedStyle(document.body).fontFamily;
    x.fillStyle = '#0f766e'; x.font = `800 140px ${F}`; x.fillText('شهادة إتمام', W / 2, 400);
    x.fillStyle = '#334155'; x.font = `500 62px ${F}`; x.fillText('تشهد أدوات إتقان بأن', W / 2, 560);
    x.fillStyle = '#0f172a'; x.font = `800 120px ${F}`; x.fillText(name, W / 2, 740);
    x.fillStyle = '#334155'; x.font = `500 62px ${F}`; x.fillText(`أتمّ برنامج الكتابة باللمس ${lang === 'ar' ? 'باللغة العربية' : 'باللغة الإنجليزية'}`, W / 2, 890);
    const lv = [...LEVELS].reverse().find(([v]) => best.wpm >= v);
    x.fillStyle = '#0f766e'; x.font = `800 96px ${F}`; x.fillText(`بسرعة ${best.wpm} كلمة في الدقيقة ودقة ${best.acc}%`, W / 2, 1060);
    if (lv) { x.fillStyle = '#c9a227'; x.font = `700 70px ${F}`; x.fillText(`المستوى: ${lv[1]}`, W / 2, 1190); }
    x.fillStyle = '#64748b'; x.font = `500 50px ${F}`; const d = new Date(best.d); x.fillText(`التاريخ: ${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`, W / 2, 1420);
    x.fillText('itqan-tools.pages.dev', W / 2, 1520);
    c.toBlob(b => download(b, `شهادة_الكتابة_باللمس_${name}.png`), 'image/png');
    toast('تم إنشاء الشهادة.');
  }
  show();
}
