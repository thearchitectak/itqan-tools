// بنك الاختبار (الخدمة ٢): يُعدّ الشرح مرة واحدة لكل اختبار ويُحفظ، ثم تُبنى تقارير كل الطلاب منه فورًا ومجانًا.
// لكل سؤال: النص، والخيارات، والنوع، وصورة الشكل إن وُجد، والإجابة الصحيحة، والشرح، وسطر التنبيه.
// الإعداد: محلي (محرر لكل سؤال بأزرار الكسور والأسس والجذور)، أو بالذكاء الاصطناعي (من صور صفحات ملف الأسئلة).
import { h, download, toast } from '../ui.js';
import { visionMulti, AiError } from '../ai-tools.js';
import { AR, arNum, countAr, letterIndex, parseRanges } from './exam.js';
import { saveBank, listBanks, deleteBank } from './sheet.js';
import { mathHtml, MATH_CSS } from './math.js';
import { TYPES } from './report.js';
import { estimate } from './cost.js';

const LSB = 'itq-grader-bank';
export const newBank = (name, n) => ({ id: 'bank-' + Date.now().toString(36), name: name || 'اختبار جديد', n, questions: {}, passages: {}, created: Date.now() });
export const doneCount = (b) => Object.values(b?.questions || {}).filter(q => q.explain || q.cropS).length;

let cssOn = false;
function css() { if (cssOn) return; cssOn = true; const s = document.createElement('style'); s.textContent = MATH_CSS; document.head.append(s); }

// شريط أزرار الرموز الرياضية لأي حقل نصي، مع معاينة حية
export function mathField(value, { rows = 3, placeholder = '', onInput } = {}) {
  css();
  const ta = h('textarea', { class: 'input gx-ta', rows, placeholder }); ta.value = value || '';
  const prev = h('div', { class: 'gx-mprev', dir: 'rtl' });
  const paint = () => { prev.innerHTML = ta.value ? mathHtml(ta.value) : '<span class="omr-hint">المعاينة</span>'; };
  const ins = (before, after = '', sel = '') => {
    const a = ta.selectionStart ?? ta.value.length, b = ta.selectionEnd ?? a, mid = ta.value.slice(a, b) || sel;
    ta.value = ta.value.slice(0, a) + before + mid + after + ta.value.slice(b);
    const pos = a + before.length + (mid ? mid.length : 0); ta.focus(); ta.setSelectionRange(pos, pos); paint(); onInput?.(ta.value);
  };
  const B = (label, title, fn) => { const b = h('button', { type: 'button', class: 'gx-mbtn', title }, label); b.onclick = fn; return b; };
  const bar = h('div', { class: 'gx-mbar' },
    B('كسر', 'كسر: البسط فوق المقام', () => ins('\\frac{', '}{}')),
    B('أُس', 'أس مرفوع أعلى يسار الأساس', () => ins('^{', '}')),
    B('جذر', 'جذر تربيعي', () => ins('\\sqrt{', '}')),
    B('جذر نوني', 'جذر تكعيبي أو نوني', () => ins('\\sqrt[3]{', '}')),
    ...['×', '÷', '−', '=', '≠', '≤', '≥', 'π', '°', '٪', '٫'].map(c => B(c, 'إدراج ' + c, () => ins(c))));
  ta.oninput = () => { paint(); onInput?.(ta.value); };
  paint();
  const el = h('div', { class: 'gx-mfield' }, bar, ta, prev);
  el.get = () => ta.value; el.set = (v) => { ta.value = v || ''; paint(); };
  return el;
}

/* ---------- لوحة البنك ---------- */
export function bankSection({ ex, key, mode, fileToPages, onChange, isOwner }) {
  css();
  let banks = [], bank = null, cur = 1;
  const root = h('div', { class: 'omr-col' });
  const st = h('div', { class: 'omr-status', role: 'status' });
  const setSt = (t, err) => { st.className = 'omr-status' + (err ? ' err' : ''); st.textContent = t; };
  const save = async () => { if (bank) { await saveBank(bank); onChange?.(bank); } };

  async function init() {
    banks = await listBanks();
    const want = localStorage.getItem(LSB);
    bank = banks.find(b => b.id === want) || banks[0] || null;
    paint(); onChange?.(bank);
  }
  function pick(id) { bank = banks.find(b => b.id === id) || null; try { localStorage.setItem(LSB, bank?.id || ''); } catch { } paint(); onChange?.(bank); }

  function paint() {
    const E = ex();
    const sel = h('select', { class: 'input' }, h('option', { value: '' }, '— اختر بنكًا —'), ...banks.map(b => h('option', { value: b.id }, `${b.name} (${arNum(doneCount(b))} من ${arNum(b.n)})`)));
    sel.value = bank?.id || ''; sel.onchange = () => pick(sel.value);
    const add = h('button', { type: 'button', class: 'omr-btn' }, '+ بنك جديد');
    add.onclick = async () => { const name = prompt('اسم الاختبار (يظهر في رأس التقرير):', 'الاختبار الأول'); if (!name) return; const b = newBank(name.trim(), E.n); await saveBank(b); banks.unshift(b); pick(b.id); };
    const ren = h('button', { type: 'button', class: 'omr-btn', disabled: !bank }, 'تغيير الاسم');
    ren.onclick = async () => { const name = prompt('اسم الاختبار:', bank.name); if (!name) return; bank.name = name.trim(); await save(); paint(); };
    const del = h('button', { type: 'button', class: 'omr-btn', disabled: !bank }, 'حذف البنك');
    del.onclick = async () => { if (!confirm(`أتحذف بنك «${bank.name}» من هذا الجهاز؟`)) return; await deleteBank(bank.id); banks = banks.filter(b => b.id !== bank.id); pick(banks[0]?.id || ''); };
    const exp = h('button', { type: 'button', class: 'omr-btn', disabled: !bank }, 'تصدير البنك (ملف)');
    exp.onclick = () => download(new Blob([JSON.stringify(bank)], { type: 'application/json' }), bank.name + '.itqbank.json');
    const fin = h('input', { type: 'file', accept: '.json,application/json', hidden: true });
    fin.onchange = async () => { const f = fin.files[0]; fin.value = ''; if (!f) return; try { const b = JSON.parse(await f.text()); if (!b?.questions) throw 0; b.id = b.id || 'bank-' + Date.now().toString(36); await saveBank(b); banks = await listBanks(); pick(b.id); setSt(`استُورد بنك «${b.name}».`); } catch { setSt('الملف ليس بنك اختبار صالحًا.', true); } };
    const imp = h('button', { type: 'button', class: 'omr-btn' }, 'استيراد بنك'); imp.onclick = () => fin.click();
    const cloud = isOwner() ? [h('button', { type: 'button', class: 'omr-btn', disabled: !bank, onclick: cloudSave }, 'حفظ في حساب الموقع'), h('button', { type: 'button', class: 'omr-btn', onclick: cloudList }, 'البنوك في حساب الموقع')] : [];
    const kids = [h('div', { class: 'omr-row' }, h('label', { class: 'omr-inline' }, 'بنك الاختبار', sel), add, ren, del, exp, imp, fin, ...cloud), st];
    if (bank) {
      const flagged = Object.entries(bank.questions).filter(([, q]) => q.check === 'key').map(([n]) => +n);
      kids.push(h('p', { class: 'omr-hint' }, `في البنك ${countAr(Object.keys(bank.questions).length)}، منها ${countAr(doneCount(bank))} بشرحها${flagged.length ? `، و${countAr(flagged.length)} عليها علامة «مراجعة المفتاح»: ${flagged.map(arNum).join('، ')}` : ''}.`));
      if (mode() !== 'local') kids.push(aiBox());
      kids.push(numGrid(), editor());
    } else kids.push(h('p', { class: 'omr-hint' }, 'أنشئ بنكًا للاختبار مرة واحدة، فتُبنى منه تقارير كل الطلاب فورًا.'));
    root.replaceChildren(...kids);
  }

  // أرقام الأسئلة: الأخضر بشرحه، والبرتقالي «مراجعة المفتاح»
  function numGrid() {
    const E = ex(), k = key();
    return h('div', { class: 'gx-nums' }, ...Array.from({ length: E.n }, (_, i) => {
      const q = i + 1, Q = bank.questions[q];
      const b = h('button', { type: 'button', class: 'gx-num' + (q === cur ? ' on' : '') + (Q?.check === 'key' ? ' flag' : Q?.explain ? ' done' : Q ? ' part' : '') + (k?.[i] >= 0 ? '' : ' nokey'), title: Q?.check === 'key' ? 'مراجعة المفتاح: ' + (Q.note || '') : '' }, arNum(q));
      b.onclick = () => { cur = q; paint(); };
      return b;
    }));
  }

  function editor() {
    const E = ex(), q = cur, Q = bank.questions[q] || {}, quantSet = parseRanges(E.quant, E.n), part = quantSet.has(q) ? 'quant' : 'verbal';
    const k = key()?.[q - 1];
    const text = mathField(Q.text, { rows: 3, placeholder: 'نص السؤال' });
    const opts = [0, 1, 2, 3].map(i => mathField(Q.options?.[i], { rows: 1, placeholder: `الخيار (${AR[i]})` }));
    const type = h('select', { class: 'input' }, h('option', { value: '' }, '— النوع —'), ...TYPES[part].map(t => h('option', { value: t }, t))); type.value = Q.type || '';
    const cmpA = mathField(Q.comparison?.a, { rows: 1, placeholder: 'القيمة الأولى' }), cmpB = mathField(Q.comparison?.b, { rows: 1, placeholder: 'القيمة الثانية' });
    const cmpBox = h('div', { class: 'gx-cmp', hidden: type.value !== 'مقارنة' }, h('span', { class: 'ai-label' }, 'جدول المقارنة'), h('div', { class: 'omr-row' }, cmpA, cmpB));
    type.onchange = () => { cmpBox.hidden = type.value !== 'مقارنة'; psBox.hidden = type.value !== 'استيعاب المقروء'; };
    const pids = Object.keys(bank.passages);
    const psSel = h('select', { class: 'input' }, h('option', { value: '' }, '— دون نص —'), ...pids.map(id => h('option', { value: id }, (bank.passages[id] || '').slice(0, 40) + '…')), h('option', { value: '+' }, '+ نص جديد'));
    psSel.value = Q.passage || '';
    const psText = h('textarea', { class: 'input gx-ta', rows: 4, placeholder: 'نص القطعة' }); psText.value = Q.passage ? bank.passages[Q.passage] || '' : '';
    psSel.onchange = () => { psText.value = psSel.value && psSel.value !== '+' ? bank.passages[psSel.value] || '' : ''; };
    const psBox = h('div', { hidden: type.value !== 'استيعاب المقروء' && !Q.passage }, h('span', { class: 'ai-label' }, 'نص استيعاب المقروء (يظهر فوق أسئلته في التقرير)'), psSel, psText);
    let figure = Q.figure || null;
    const figImg = h('img', { class: 'gx-fig', alt: 'الشكل', hidden: !figure, src: figure || '' });
    const figIn = h('input', { type: 'file', accept: 'image/*', hidden: true });
    figIn.onchange = async () => { const f = figIn.files[0]; figIn.value = ''; if (!f) return; figure = await fileDataUrl(f); figImg.src = figure; figImg.hidden = false; };
    const figBtn = h('button', { type: 'button', class: 'omr-btn' }, figure ? 'تغيير صورة الشكل' : 'إضافة صورة شكل أو جدول'); figBtn.onclick = () => figIn.click();
    const figDel = h('button', { type: 'button', class: 'omr-btn', hidden: !figure }, 'حذف الشكل'); figDel.onclick = () => { figure = null; figImg.hidden = true; figDel.hidden = true; };
    const ans = h('select', { class: 'input' }, h('option', { value: '-1' }, '—'), ...AR.slice(0, E.opts).map((a, i) => h('option', { value: i }, a)));
    ans.value = String(Q.answer ?? k ?? -1);
    const explain = mathField(Q.explain, { rows: 4, placeholder: 'الشرح: سطران إلى أربعة أسطر بطريقة ذكية وسريعة' });
    const tip = mathField(Q.tip, { rows: 1, placeholder: 'تنبيه: الفخ الشائع في السؤال' });
    const flag = Q.check === 'key' ? h('div', { class: 'note' }, h('b', {}, 'مراجعة المفتاح: '), Q.note || 'حل الذكاء الاصطناعي لا يطابق المفتاح.', ' ',
      h('button', { type: 'button', class: 'omr-btn', onclick: async () => { Q.check = 'ok'; Q.note = ''; await save(); paint(); } }, 'راجعته، أزل العلامة')) : null;
    const keyNote = k >= 0 && +ans.value >= 0 && +ans.value !== k ? h('p', { class: 'omr-status err' }, `الإجابة هنا (${AR[+ans.value]}) تخالف المفتاح المدخل (${AR[k]}). التقرير يعتمد المفتاح.`) : null;
    const saveB = h('button', { type: 'button', class: 'omr-btn primary' }, 'حفظ السؤال');
    const go = (d) => { cur = Math.min(E.n, Math.max(1, cur + d)); paint(); };
    saveB.onclick = async () => {
      let pid = psSel.value;
      if (psText.value.trim()) { if (!pid || pid === '+') pid = 'p' + Date.now().toString(36); bank.passages[pid] = psText.value.trim(); } else pid = '';
      bank.questions[q] = {
        ...Q, text: text.get().trim(), options: opts.map(o => o.get().trim()), type: type.value, section: part,
        comparison: type.value === 'مقارنة' ? { a: cmpA.get(), b: cmpB.get() } : null, passage: pid || null, figure,
        answer: +ans.value, explain: explain.get().trim(), tip: tip.get().trim(),
      };
      await save(); setSt(`حُفظ السؤال ${arNum(q)}.`); go(1);
    };
    return h('div', { class: 'gx-editor' },
      h('div', { class: 'omr-row' }, h('h3', {}, `السؤال ${arNum(q)} — ${part === 'quant' ? 'كمي' : 'لفظي'}`), k >= 0 ? h('span', { class: 'omr-hint' }, `المفتاح: (${AR[k]})`) : h('span', { class: 'omr-hint' }, 'لا مفتاح لهذا السؤال بعد'),
        h('button', { type: 'button', class: 'omr-btn', onclick: () => go(-1) }, 'السابق'), h('button', { type: 'button', class: 'omr-btn', onclick: () => go(1) }, 'التالي')),
      flag, text, h('div', { class: 'gx-opts' }, ...opts),
      h('div', { class: 'omr-row' }, h('label', { class: 'omr-inline' }, 'النوع', type), h('label', { class: 'omr-inline' }, 'الإجابة الصحيحة', ans), figBtn, figDel, figIn),
      figImg, cmpBox, psBox, keyNote,
      h('span', { class: 'ai-label' }, 'الشرح'), explain, h('span', { class: 'ai-label' }, 'سطر التنبيه'), tip,
      h('div', { class: 'omr-row' }, saveB));
  }

  /* ---- الإعداد بالذكاء الاصطناعي من ملف الأسئلة ---- */
  function aiBox() {
    const inp = h('input', { type: 'file', accept: 'application/pdf,image/*', hidden: true });
    const range = h('input', { class: 'input', dir: 'ltr', placeholder: 'كل الصفحات', style: { width: '140px' } });
    const go = h('button', { type: 'button', class: 'omr-btn primary' }, 'رفع ملف الأسئلة واستخراجها وشرحها');
    go.onclick = () => inp.click();
    inp.onchange = async () => {
      const f = inp.files[0]; inp.value = ''; if (!f) return;
      let pages; try { setSt('جارٍ تحويل صفحات الملف إلى صور…'); pages = await fileToPages(f); } catch { setSt('تعذّر فتح الملف.', true); return; }
      if (range.value.trim()) { const want = parseRanges(range.value, pages.length); pages = pages.filter((_, i) => want.has(i + 1)); }
      const cfg = window.__ITQAN_CFG?.grader || {}, max = Number(cfg.maxAiPerRun) || 40;
      if (pages.length > max) { setSt(`عدد الصفحات (${arNum(pages.length)}) أكبر من الحد المسموح في المرة الواحدة (${arNum(max)}). حدد نطاق صفحات.`, true); return; }
      if (!confirm(`سيُرسل ${countAr(pages.length, 'صفحة', 'صفحتان', 'صفحات', 'صفحة')} إلى ${mode() === 'anthropic' ? 'Claude' : 'Gemini'}.\n${estimate('extract', pages.length, mode())}\nهل تتابع؟`)) return;
      const k = key(), keyStr = k ? k.map((a, i) => a >= 0 ? `${i + 1}:${AR[a]}` : '').filter(Boolean).join(',') : '';
      let got = 0, flagged = 0;
      for (let i = 0; i < pages.length; i++) {
        setSt(`جارٍ استخراج أسئلة الصفحة ${arNum(i + 1)} من ${arNum(pages.length)} وشرحها…`);
        try {
          const r = await visionMulti('extract', [pages[i].canvas], { provider: mode(), params: { key: keyStr, quant: ex().quant }, maxSide: 2000 });
          const d = r.data || {};
          for (const p of d.passages || []) if (p?.id && p.text) bank.passages[`${p.id}-${i}`] = String(p.text);
          for (const x of d.questions || []) {
            const q = +x?.q; if (!(q >= 1 && q <= ex().n)) continue;
            const fig = Array.isArray(x.figure) && x.figure.length === 4 ? cropData(pages[i].canvas, x.figure) : null;
            const a = letterIndex(x.answer);
            bank.questions[q] = { ...(bank.questions[q] || {}), text: String(x.text || ''), options: (x.options || []).slice(0, 4).map(String), type: String(x.type || ''), section: x.section === 'verbal' ? 'verbal' : 'quant',
              comparison: x.comparison && (x.comparison.a || x.comparison.b) ? { a: String(x.comparison.a || ''), b: String(x.comparison.b || '') } : null,
              passage: x.passage ? `${x.passage}-${i}` : null, figure: fig, answer: a, explain: String(x.explain || ''), tip: String(x.tip || ''),
              check: x.check === 'key' || (k?.[q - 1] >= 0 && a >= 0 && a !== k[q - 1]) ? 'key' : x.check === 'ok' ? 'ok' : 'none', note: String(x.note || '') };
            if (bank.questions[q].check === 'key') { flagged++; if (!bank.questions[q].note) bank.questions[q].note = `حل الذكاء الاصطناعي (${AR[a]}) يخالف المفتاح (${AR[k[q - 1]]}).`; }
            got++;
          }
          await save();
        } catch (e) { setSt((e instanceof AiError ? e.message : 'تعذّرت معالجة الصفحة ' + arNum(i + 1)) + ' — يمكنك المتابعة يدويًا.', true); if (e.unavailable || e.limit) break; }
      }
      banks = await listBanks(); paint();
      setSt(`اكتمل: ${countAr(got)} في البنك${flagged ? `، منها ${countAr(flagged)} عليها «مراجعة المفتاح» بلون برتقالي` : ''}. راجع الشروح وعدّلها قبل إخراج التقارير.`);
    };
    return h('div', { class: 'gx-aibox' },
      h('p', { class: 'omr-hint' }, 'تُحوَّل صفحات ملف الأسئلة إلى صور (لأن نص ملفات PDF العربية يُستخرج مشوّهًا كثيرًا)، فيستخرج الذكاء الاصطناعي كل سؤال وخياراته ويكتب شرحًا مختصرًا وسطر تنبيه، ويتحقق من الحل ويقارنه بالمفتاح. أدخل المفتاح أولًا ليُعلَّم كل تعارض بـ«مراجعة المفتاح».'),
      h('div', { class: 'omr-row' }, go, h('label', { class: 'omr-inline' }, 'الصفحات', range), inp));
  }

  async function cloudSave() {
    try { const r = await fetch('/api/grader-bank', { method: 'POST', credentials: 'same-origin', headers: { 'content-type': 'application/json' }, body: JSON.stringify(bank) }); const d = await r.json(); if (!r.ok) throw new Error(d.error); setSt('حُفظ البنك في حساب الموقع.'); } catch (e) { setSt('تعذّر الحفظ في الحساب: ' + (e.message || ''), true); }
  }
  async function cloudList() {
    try {
      const r = await fetch('/api/grader-bank', { credentials: 'same-origin' }); const d = await r.json(); if (!r.ok) throw new Error(d.error);
      if (!d.banks.length) { setSt('لا توجد بنوك محفوظة في حساب الموقع.'); return; }
      const names = d.banks.map((b, i) => `${i + 1}) ${b.name}`).join('\n');
      const i = Number(prompt('اكتب رقم البنك لتحميله إلى هذا الجهاز:\n' + names)) - 1; if (!(i >= 0 && i < d.banks.length)) return;
      const r2 = await fetch('/api/grader-bank?id=' + encodeURIComponent(d.banks[i].id), { credentials: 'same-origin' }); const b = await r2.json(); if (!r2.ok) throw new Error(b.error);
      await saveBank(b); banks = await listBanks(); pick(b.id); setSt(`حُمّل بنك «${b.name}».`);
    } catch (e) { setSt('تعذّر الوصول إلى بنوك الحساب: ' + (e.message || ''), true); }
  }

  init();
  root.getBank = () => bank;
  root.refresh = () => paint();
  return root;
}

export function cropData(canvas, [x, y, w, hh], max = 1400, q = 0.88) {
  const W = canvas.width, H = canvas.height, pad = 0.01;
  const sx = Math.max(0, (x - pad) * W), sy = Math.max(0, (y - pad) * H), sw = Math.min(W - sx, (w + 2 * pad) * W), sh = Math.min(H - sy, (hh + 2 * pad) * H);
  if (sw < 8 || sh < 8) return null;
  const k = Math.min(1, max / Math.max(sw, sh)), c = document.createElement('canvas'); c.width = Math.round(sw * k); c.height = Math.round(sh * k);
  const x2 = c.getContext('2d'); x2.fillStyle = '#fff'; x2.fillRect(0, 0, c.width, c.height); x2.drawImage(canvas, sx, sy, sw, sh, 0, 0, c.width, c.height);
  return c.toDataURL('image/jpeg', q);
}
const fileDataUrl = (f) => new Promise((res, rej) => { const r = new FileReader(); r.onload = () => res(r.result); r.onerror = rej; r.readAsDataURL(f); });
