// أداة التصحيح الموحدة: اختيار الخدمة، ثم الوضع، ثم رفع الملفات أو الإدخال، ثم المراجعة، ثم الإخراج.
// الخدمات: تصحيح أوراق التظليل المصورة (الأداة الأصلية كما هي)، وإنشاء ورقة تظليل من إجابات الطالب،
// والتصحيح مع الشرح، والتصحيح من اختبار محلول.
import { h, libs, download } from '../ui.js';
import { AR, arNum, MASAR, parseKey, parseRanges, letterIndex, grade as gradeAns, countAr } from './exam.js';
import { defaultTemplate, renderSheet, sheetPdf, sheetPptx, blobOf, templateFromCanvas, saveTemplate, listTemplates, deleteTemplate } from './sheet.js';

const LS = 'itq-grader-v1';
const safe = s => String(s || '').replace(/[\\/:*?"<>|]/g, '-').trim() || 'طالب';
const load = () => { try { return JSON.parse(localStorage.getItem(LS) || '{}'); } catch { return {}; } };

const SERVICES = [
  { id: 'classic', icon: '📷', title: 'تصحيح أوراق التظليل المصورة', desc: 'ارفع نموذج الإجابة وصور أوراق الطلاب المظللة، فتُقرأ وتُصحح على جهازك.' },
  { id: 'sheet', icon: '✍️', title: 'إنشاء ورقة تظليل من إجابات الطالب', desc: 'إجابات مكتوبة بأي شكل تتحول إلى ورقة التظليل الرسمية مظللة (PowerPoint وPDF وPNG).' },
  { id: 'explain', icon: '📝', title: 'التصحيح مع الشرح', desc: 'الدرجة والأخطاء حسب القسم والكمي واللفظي، وورقة مصححة، وتقرير بأخطاء كل طالب وشرحها.' },
  { id: 'solved', icon: '📚', title: 'التصحيح من اختبار محلول', desc: 'ارفع الاختبار محلولًا، فيضع التقرير بجانب كل سؤال أخطأ فيه الطالب حلّه من الملف.', soon: true },
];
const MODES = [
  { id: 'local', title: 'محلي', sub: 'يدوي، مجاني، على جهازك' },
  { id: 'gemini', title: 'Gemini', sub: 'قراءة الصور بالذكاء الاصطناعي', soon: true },
  { id: 'anthropic', title: 'Claude', sub: 'أدق قراءة للصور', soon: true },
];

export function renderGrader(body, { classic, fileToPages, readCanvas }) {
  const saved = load();
  const S = {
    service: saved.service || 'classic', mode: 'local',
    quant: saved.quant || MASAR.quant, tplId: saved.tplId || 'default-masar',
    students: saved.students || [], key: saved.key || null, keyName: saved.keyName || '',
    cur: 0,
  };
  const persist = () => { try { localStorage.setItem(LS, JSON.stringify({ service: S.service, quant: S.quant, tplId: S.tplId, students: S.students, key: S.key, keyName: S.keyName })); } catch { } };
  let templates = [], T = defaultTemplate(MASAR);
  const exam = () => ({ ...(T.exam || MASAR), quant: S.quant, n: T.n || 120, opts: T.opts || 4 });
  const N = () => exam().n;

  const root = h('div', { class: 'omr gx' });
  const pick = h('section', { class: 'omr-card' });
  const content = h('div', { class: 'gx-content' });
  root.append(pick, content); body.append(root);

  function paintPick() {
    pick.replaceChildren(
      h('div', { class: 'omr-head' }, h('span', { class: 'omr-step' }, '١'), h('h2', {}, 'اختر الخدمة')),
      h('div', { class: 'gx-cards' }, ...SERVICES.map(s => {
        const b = h('button', { type: 'button', class: 'gx-card' + (S.service === s.id ? ' on' : ''), disabled: s.soon || null, 'aria-pressed': S.service === s.id },
          h('span', { class: 'gx-ico' }, s.icon), h('b', {}, s.title), h('span', { class: 'omr-hint' }, s.desc), s.soon ? h('span', { class: 'gx-soon' }, 'قريبًا') : null);
        b.onclick = () => { S.service = s.id; persist(); paintPick(); paint(); };
        return b;
      })));
  }

  // الوضع: محلي، أو ذكاء اصطناعي (Gemini المجاني، وClaude يظهر رماديًا عند نفاد الرصيد)
  function modeBox(note) {
    return h('div', { class: 'gx-modes' }, h('span', { class: 'ai-label' }, 'الوضع'),
      h('div', { class: 'gx-mode-row' }, ...MODES.map(m => {
        const b = h('button', { type: 'button', class: 'gx-mode' + (S.mode === m.id ? ' on' : ''), disabled: m.soon || null }, h('b', {}, m.title), h('span', {}, m.soon ? 'في التحديث القادم' : m.sub));
        b.onclick = () => { S.mode = m.id; paint(); };
        return b;
      })), note ? h('p', { class: 'omr-hint' }, note) : null);
  }
  const sec = (num, title, hint, ...kids) => h('section', { class: 'omr-card' },
    h('div', { class: 'omr-head' }, h('span', { class: 'omr-step' }, num), h('h2', {}, title), hint ? h('p', { class: 'omr-hint' }, hint) : null), ...kids);
  const status = () => h('div', { class: 'omr-status', role: 'status' });
  const setStatus = (n, t, err) => { n.className = 'omr-status' + (err ? ' err' : ''); n.textContent = t; };

  /* ---------- الاختبار والقالب ---------- */
  async function loadTemplates() {
    templates = await listTemplates();
    T = templates.find(t => t.id === S.tplId) || defaultTemplate(MASAR);
  }
  function examBox() {
    const sel = h('select', { class: 'input' }, h('option', { value: 'default-masar' }, 'ورقة مسار الافتراضية (١٢٠ سؤالًا)'), ...templates.map(t => h('option', { value: t.id }, t.name)));
    sel.value = T.id;
    sel.onchange = () => { S.tplId = sel.value; T = templates.find(t => t.id === sel.value) || defaultTemplate(MASAR); persist(); paint(); };
    const q = h('input', { class: 'input', value: S.quant, dir: 'ltr', style: { minWidth: '260px' } });
    q.onchange = () => { S.quant = q.value; persist(); paint(); };
    const st = status();
    const inp = h('input', { type: 'file', accept: 'image/*,application/pdf', hidden: true });
    inp.onchange = async () => {
      const f = inp.files[0]; inp.value = ''; if (!f) return;
      setStatus(st, 'جارٍ اكتشاف الدوائر في القالب…');
      try {
        const pages = await fileToPages(f);
        const t = await templateFromCanvas(pages[0].canvas, { ...MASAR, sections: [] }, f.name.replace(/\.[^.]+$/, ''));
        // أقسام القالب من أعمدته: كل مجموعة أعمدة قسم
        const R = t.detected.rows; t.exam.sections = Array.from({ length: t.detected.groups }, (_, i) => [i * R + 1, Math.min(t.n, (i + 1) * R)]);
        t.exam.name = t.name;
        if (!confirm(`اكتُشف في القالب ${countAr(t.n)} في ${arNum(t.detected.groups)} أقسام، كل قسم ${arNum(R)} صفًّا و${arNum(t.opts)} اختيارات. أحفظه قالبًا؟`)) { setStatus(st, 'لم يُحفظ القالب.'); return; }
        await saveTemplate(t); S.tplId = t.id; persist(); await loadTemplates(); paint();
      } catch (e) { setStatus(st, 'تعذّر اكتشاف دوائر القالب. ارفع ورقة فارغة واضحة (PDF أو صورة مستقيمة).', true); }
    };
    const up = h('button', { type: 'button', class: 'omr-btn' }, 'رفع قالب آخر (PDF)'); up.onclick = () => inp.click();
    const del = T.id.startsWith('tpl-') ? h('button', { type: 'button', class: 'omr-btn' }, 'حذف القالب') : null;
    if (del) del.onclick = async () => { if (!confirm('أتحذف هذا القالب من هذا الجهاز؟')) return; await deleteTemplate(T.id); S.tplId = 'default-masar'; persist(); await loadTemplates(); paint(); };
    return h('div', { class: 'omr-col' },
      h('div', { class: 'omr-row' }, h('label', { class: 'omr-inline' }, 'قالب الورقة', sel), up, del, inp),
      h('div', { class: 'omr-row' }, h('label', { class: 'omr-inline' }, 'أسئلة الكمي (والباقي لفظي)', q), h('span', { class: 'omr-hint' }, `${countAr(parseRanges(S.quant, N()).size)} كمي`)), st);
  }

  /* ---------- شبكة الإدخال السريع: تكتب الحروف متتابعة فينتقل المؤشر وحده، أو تنقر الدائرة ---------- */
  function entryGrid(ans, onChange, { key = null } = {}) {
    const ex = exam(), wrap = h('div', { class: 'gx-grid', dir: 'rtl' }), inputs = [];
    const setA = (i, a) => { ans[i] = a; paintRow(i); onChange?.(); };
    const rows = [];
    function paintRow(i) {
      const r = rows[i]; if (!r) return;
      r.inp.value = ans[i] >= 0 ? AR[ans[i]] : '';
      r.bubs.forEach((b, k) => { b.classList.toggle('on', ans[i] === k); b.classList.toggle('key', key != null && key[i] === k && ans[i] !== k); b.classList.toggle('bad', key != null && ans[i] === k && key[i] !== k && key[i] >= 0); });
    }
    ex.sections.forEach(([a, b], si) => {
      const col = h('div', { class: 'gx-col' }, h('div', { class: 'gx-colh' }, `القسم ${arNum(si + 1)}`));
      for (let q = a; q <= b; q++) {
        const i = q - 1;
        const inp = h('input', { class: 'gx-in', maxlength: 2, 'aria-label': 'إجابة السؤال ' + q, inputmode: 'text', autocomplete: 'off' });
        const bubs = Array.from({ length: ex.opts }, (_, k) => { const bb = h('button', { type: 'button', class: 'gx-bub', tabindex: '-1', 'aria-label': `السؤال ${q} الاختيار ${AR[k]}` }, AR[k]); bb.onclick = () => setA(i, ans[i] === k ? -1 : k); return bb; });
        inp.onkeydown = (e) => {
          const go = (d) => { const n = inputs[i + d]; if (n) { n.focus(); n.select(); } };
          if (e.key === 'Backspace') { e.preventDefault(); if (ans[i] >= 0) setA(i, -1); else go(-1); return; }
          if (e.key === 'ArrowDown' || e.key === 'Enter') { e.preventDefault(); go(1); return; }
          if (e.key === 'ArrowUp') { e.preventDefault(); go(-1); return; }
          if (e.key === ' ' || e.key === '-' || e.key === '0' || e.key === '٠') { e.preventDefault(); setA(i, -1); go(1); return; }
          if (e.key.length === 1) {
            e.preventDefault();
            const a = letterIndex(e.key); if (a >= 0 && a < ex.opts) { setA(i, a); go(1); }
          }
        };
        // لوحات المفاتيح التي لا ترسل الحرف مع الضغطة (الهواتف وبعض لوحات العربية): الحرف من النص المكتوب
        inp.oninput = () => {
          const ch = inp.value.replace(AR[ans[i]] || '\u0000', '').slice(-1) || inp.value.slice(-1), a = letterIndex(ch);
          if (a >= 0 && a < ex.opts) { setA(i, a); const n = inputs[i + 1]; if (n) { n.focus(); n.select(); } } else paintRow(i);
        };
        // لصق قائمة كاملة في أي خانة
        inp.onpaste = (e) => {
          const t = (e.clipboardData || window.clipboardData).getData('text'); if (!t || t.length < 3) return;
          e.preventDefault(); const k = parseKey(t, ex.n); const any = k.some(x => x >= 0);
          if (/\d/.test(t)) k.forEach((x, j) => { if (x >= 0) ans[j] = x; });
          else { const seq = [...t].map(letterIndex).filter(x => x >= 0); seq.forEach((x, j) => { if (i + j < ex.n) ans[i + j] = x; }); }
          if (any || !/\d/.test(t)) { rows.forEach((_, j) => paintRow(j)); onChange?.(); }
        };
        inp.onfocus = () => inp.select();
        inputs[i] = inp;
        const row = h('div', { class: 'gx-row' + ((q - a) % 2 ? ' alt' : '') }, h('span', { class: 'gx-n' }, arNum(q)), inp, ...bubs);
        rows[i] = { inp, bubs }; col.append(row); paintRow(i);
      }
      wrap.append(col);
    });
    wrap.focusFirst = () => { const j = ans.findIndex(x => x < 0); (inputs[j >= 0 ? j : 0])?.focus(); };
    return wrap;
  }

  /* ---------- الطلاب (مشتركون بين الخدمتين) ---------- */
  const newStudent = (name) => ({ id: Date.now().toString(36) + Math.random().toString(36).slice(2, 5), name: name || 'طالب ' + arNum(S.students.length + 1), ans: new Array(N()).fill(-1) });
  function studentsBox(onPick) {
    if (!S.students.length) S.students.push(newStudent());
    S.cur = Math.min(S.cur, S.students.length - 1);
    const list = h('div', { class: 'gx-chips' }, ...S.students.map((s, i) => {
      const b = h('button', { type: 'button', class: 'omr-chip gx-chip' + (i === S.cur ? ' on' : '') }, `${s.name} (${arNum(s.ans.filter(a => a >= 0).length)} من ${arNum(N())})`);
      b.onclick = () => { S.cur = i; onPick(); };
      return b;
    }));
    const add = h('button', { type: 'button', class: 'omr-btn' }, '+ طالب'); add.onclick = () => { S.students.push(newStudent()); S.cur = S.students.length - 1; persist(); onPick(); };
    const st = S.students[S.cur];
    const name = h('input', { class: 'input', value: st.name, 'aria-label': 'اسم الطالب', style: { minWidth: '220px' } });
    name.oninput = () => { st.name = name.value; persist(); };
    name.onchange = () => onPick();
    const del = h('button', { type: 'button', class: 'omr-btn' }, 'حذف الطالب');
    del.onclick = () => { if (!confirm(`أتحذف «${st.name}»؟`)) return; S.students.splice(S.cur, 1); S.cur = 0; persist(); onPick(); };
    const clr = h('button', { type: 'button', class: 'omr-btn' }, 'مسح إجاباته');
    clr.onclick = () => { st.ans.fill(-1); persist(); onPick(); };
    return h('div', { class: 'omr-col' }, h('div', { class: 'omr-row' }, list, add), h('div', { class: 'omr-row' }, h('label', { class: 'omr-inline' }, 'اسم الطالب', name), clr, del));
  }

  /* ---------- الإخراج ---------- */
  async function outSheet(st, fmt, key) {
    const base = safe(st.name) + (key ? ' - الورقة المصححة' : ' - ورقة التظليل');
    if (fmt === 'png') return { name: base + '.png', blob: await blobOf(await renderSheet(T, st.ans, { key, name: st.name })) };
    if (fmt === 'pdf') return { name: base + '.pdf', blob: await sheetPdf([await renderSheet(T, st.ans, { key, name: st.name })]) };
    return { name: base + '.pptx', blob: await sheetPptx(T, [{ ans: st.ans, key, name: st.name }], base) };
  }
  function outButtons(getStudent, key) {
    const st = status();
    const one = (fmt, label) => { const b = h('button', { type: 'button', class: 'omr-btn' + (fmt === 'pptx' ? ' primary' : '') }, label); b.onclick = async () => { b.disabled = true; try { const o = await outSheet(getStudent(), fmt, key?.()); download(o.blob, o.name); } catch (e) { console.error(e); setStatus(st, 'تعذّر إنشاء الملف.', true); } b.disabled = false; }; return b; };
    return h('div', { class: 'omr-col' }, h('div', { class: 'omr-row' }, one('pptx', 'PowerPoint'), one('pdf', 'PDF'), one('png', 'صورة PNG')), st);
  }
  // الدفعات: ملف مضغوط فيه ملفات كل طالب باسمه، وجدول Excel مجمّع
  async function batchZip(fmts, withKey, st) {
    const JSZip = await libs.jszip(), zip = new JSZip(), key = withKey ? S.key : null;
    let i = 0;
    for (const s of S.students) {
      i++; setStatus(st, `جارٍ إنشاء ملفات ${s.name} (${arNum(i)} من ${arNum(S.students.length)})…`);
      for (const f of fmts) { const o = await outSheet(s, f, key); zip.file(o.name, o.blob); }
    }
    zip.file('الدرجات.xlsx', await xlsxOf());
    setStatus(st, 'جارٍ ضغط الملفات…');
    download(await zip.generateAsync({ type: 'blob' }), (withKey ? 'التصحيح' : 'أوراق التظليل') + ' - ' + safe(S.keyName || 'الاختبار') + '.zip');
    setStatus(st, `اكتمل: ${countAr(S.students.length, 'ملف', 'ملفان', 'ملفات', 'ملفًا')} لكل صيغة، وجدول الدرجات.`);
  }
  async function xlsxOf() {
    const ExcelJS = await libs.exceljs(), wb = new ExcelJS.Workbook(), ex = exam();
    const ws = wb.addWorksheet('الدرجات', { views: [{ rightToLeft: true }] });
    const head = ['الطالب'];
    if (S.key) head.push('الدرجة', 'من', 'أخطاء الكمي', 'أخطاء اللفظي', ...ex.sections.map((_, i) => 'أخطاء القسم ' + (i + 1)), 'الأسئلة الخاطئة', 'لم يُجب عنها');
    for (let q = 1; q <= ex.n; q++) head.push('س' + q);
    ws.addRow(head).font = { bold: true };
    for (const s of S.students) {
      const row = [s.name];
      if (S.key) { const g = gradeAns(s.ans, S.key, ex); row.push(g.score, g.total, g.wrongQuant.length, g.wrongVerbal.length, ...g.sections.map(x => x.wrong), g.wrong.join('، '), g.blank.join('، ')); }
      for (let q = 0; q < ex.n; q++) row.push(s.ans[q] >= 0 ? AR[s.ans[q]] : '');
      ws.addRow(row);
    }
    ws.getColumn(1).width = 26;
    return new Blob([await wb.xlsx.writeBuffer()], { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' });
  }

  /* ---------- الخدمة ١: إنشاء ورقة تظليل ---------- */
  function paintSheetService() {
    const preview = h('canvas', { class: 'gx-prev', 'aria-label': 'معاينة ورقة التظليل' });
    let timer = 0;
    const repaint = () => { clearTimeout(timer); timer = setTimeout(async () => { const s = S.students[S.cur]; if (!s) return; const c = await renderSheet(T, s.ans, { name: s.name }); preview.width = c.width; preview.height = c.height; preview.getContext('2d').drawImage(c, 0, 0); }, 150); };
    const paintStudent = () => { persist(); content.replaceChildren(...build()); };
    function build() {
      const s = S.students[S.cur] || (S.students.push(newStudent()), S.students[0]);
      const grid = entryGrid(s.ans, () => { persist(); repaint(); stud.querySelector('.gx-chip.on') && (stud.querySelector('.gx-chip.on').textContent = `${s.name} (${arNum(s.ans.filter(a => a >= 0).length)} من ${arNum(N())})`); });
      const stud = studentsBox(paintStudent);
      repaint();
      const bst = status();
      const batch = h('button', { type: 'button', class: 'omr-btn' }, 'تنزيل أوراق كل الطلاب (ZIP)');
      batch.onclick = async () => { batch.disabled = true; try { await batchZip(['pptx', 'pdf', 'png'], false, bst); } catch (e) { console.error(e); setStatus(bst, 'تعذّر إنشاء الملف المضغوط.', true); } batch.disabled = false; };
      setTimeout(() => grid.focusFirst(), 50);
      return [
        sec('٢', 'الاختبار والوضع', null, examBox(), modeBox('في الوضع المحلي تُدخل الإجابات بنفسك من ورقة الطالب أيًّا كان شكلها: اكتب الحروف متتابعة (أ ب ج د، أو a b c d، أو 1 2 3 4) فينتقل المؤشر وحده، والمسافة أو الصفر لسؤال لم يُجب عنه. ويمكنك لصق قائمة «رقم : حرف» كاملة في أي خانة.')),
        sec('٣', 'إجابات الطالب', null, stud, h('div', { class: 'gx-gridwrap' }, grid), h('details', { class: 'gx-det', open: true }, h('summary', {}, 'معاينة الورقة'), h('div', { class: 'gx-prevwrap' }, preview))),
        sec('٤', 'الإخراج', 'ورقة التظليل الرسمية مظللة بلون #1A1A2E، وفي ملف PowerPoint كل دائرة شكل مستقل باسم مثل «س٣٥ - ب» لتعديله يدويًا.',
          outButtons(() => S.students[S.cur]), h('div', { class: 'omr-row' }, batch), bst),
      ];
    }
    content.replaceChildren(...build());
  }

  /* ---------- الخدمة ٢: التصحيح (والشرح في التحديث القادم) ---------- */
  function paintExplain() {
    const ex = exam();
    const build = () => {
      const kst = status();
      if (!S.key) S.key = new Array(ex.n).fill(-1);
      const keyGrid = entryGrid(S.key, () => { persist(); paintResults(); });
      const ta = h('textarea', { class: 'input gx-ta', rows: 3, placeholder: 'الصق المفتاح بنمط «رقم : حرف»، مثل: ١: أ  ٢: ج  ٣: ب … أو حروفًا متتابعة' });
      const applyTxt = h('button', { type: 'button', class: 'omr-btn' }, 'اقرأ النص'); applyTxt.onclick = () => { const k = parseKey(ta.value, ex.n); const c = k.filter(x => x >= 0).length; if (!c) { setStatus(kst, 'لم أجد في النص إجابات بنمط «رقم : حرف».', true); return; } S.key = k; persist(); setStatus(kst, `قُرئ ${countAr(c)} من النص.`); content.replaceChildren(...build()); };
      const fin = h('input', { type: 'file', accept: 'image/*,application/pdf,text/plain', hidden: true });
      fin.onchange = async () => {
        const f = fin.files[0]; fin.value = ''; if (!f) return;
        try {
          if (/\.txt$/i.test(f.name) || f.type === 'text/plain') { ta.value = await f.text(); applyTxt.click(); return; }
          const txt = /\.pdf$/i.test(f.name) ? await pdfText(f) : '';
          const k = txt ? parseKey(txt, ex.n) : null;
          if (k && k.filter(x => x >= 0).length >= Math.min(20, ex.n / 2)) { S.key = k; persist(); setStatus(kst, `قُرئ ${countAr(k.filter(x => x >= 0).length)} من نص الملف.`); content.replaceChildren(...build()); return; }
          // ورقة تظليل نموذجية مظللة: تُقرأ بمحرك التظليل
          setStatus(kst, 'جارٍ قراءة ورقة التظليل النموذجية…');
          const pages = await fileToPages(f), res = await readCanvas(pages[0].canvas, ex.opts);
          const k2 = new Array(ex.n).fill(-1); res.questions.forEach(q => { if (q.q <= ex.n) k2[q.q - 1] = q.ans; });
          S.key = k2; persist(); setStatus(kst, `قُرئ ${countAr(k2.filter(x => x >= 0).length)} من الورقة النموذجية. راجعها في الشبكة.`); content.replaceChildren(...build());
        } catch (e) { console.error(e); setStatus(kst, 'تعذّرت قراءة الملف. جرّب لصق المفتاح نصًّا أو إدخاله في الشبكة.', true); }
      };
      const upKey = h('button', { type: 'button', class: 'omr-btn' }, 'رفع ملف المفتاح (PDF أو نص أو ورقة مظللة)'); upKey.onclick = () => fin.click();
      const kname = h('input', { class: 'input', value: S.keyName, placeholder: 'اسم الاختبار، مثل: الاختبار الأول', style: { minWidth: '240px' } }); kname.oninput = () => { S.keyName = kname.value; persist(); };

      // إجابات الطلاب: إدخال سريع، أو صور أوراق مظللة تُقرأ بالمحرك
      const s = S.students[S.cur] || (S.students.push(newStudent()), S.students[0]);
      const sgrid = entryGrid(s.ans, () => { persist(); paintResults(); }, { key: S.key });
      const stud = studentsBox(() => { persist(); content.replaceChildren(...build()); });
      const sin = h('input', { type: 'file', accept: 'image/*,application/pdf', multiple: true, hidden: true }), sst = status();
      sin.onchange = async () => {
        const files = [...sin.files]; sin.value = ''; let n = 0;
        for (const f of files) {
          let pages; try { pages = await fileToPages(f); } catch { setStatus(sst, `تعذّر فتح ${f.name}.`, true); continue; }
          for (const pg of pages) {
            setStatus(sst, `جارٍ قراءة ${pg.name}…`);
            try { const res = await readCanvas(pg.canvas, ex.opts); const st2 = newStudent(pg.name); res.questions.forEach(q => { if (q.q <= ex.n) st2.ans[q.q - 1] = q.ans; }); S.students.push(st2); n++; }
            catch { setStatus(sst, `لم تُقرأ ${pg.name}: صوّرها كاملة من أعلى.`, true); }
          }
        }
        if (n) { S.cur = S.students.length - 1; persist(); content.replaceChildren(...build()); setTimeout(() => setStatus(content.querySelector('.gx-sst'), `أُضيفت ${countAr(n, 'ورقة', 'ورقتان', 'أوراق', 'ورقة')}.`), 0); }
      };
      sst.classList.add('gx-sst');
      const upSt = h('button', { type: 'button', class: 'omr-btn' }, 'رفع أوراق تظليل مصورة'); upSt.onclick = () => sin.click();

      const res = h('div', { class: 'omr-col' });
      function paintResults() {
        const kc = S.key.filter(x => x >= 0).length;
        if (!kc) { res.replaceChildren(h('p', { class: 'omr-hint' }, 'أدخل المفتاح أولًا.')); return; }
        const rows = S.students.map((st, i) => {
          const g = gradeAns(st.ans, S.key, ex);
          const tr = h('tr', { class: i === S.cur ? 'on' : '' }, h('td', {}, st.name), h('td', {}, `${arNum(g.score)} / ${arNum(g.total)}`), h('td', {}, arNum(g.wrongQuant.length)), h('td', {}, arNum(g.wrongVerbal.length)), h('td', {}, arNum(g.blank.length)));
          tr.onclick = () => { S.cur = i; content.replaceChildren(...build()); };
          return tr;
        });
        const g = gradeAns(S.students[S.cur].ans, S.key, ex);
        const secT = h('table', { class: 'omr-table gx-sec' }, h('thead', {}, h('tr', {}, ...['القسم', 'الأسئلة', 'الصحيح', 'أخطاء الكمي', 'أخطاء اللفظي', 'المجموع'].map(t => h('th', {}, t)))),
          h('tbody', {}, ...g.sections.map(x => h('tr', {}, h('td', {}, 'القسم ' + arNum(x.i + 1)), h('td', {}, `${arNum(x.from)}–${arNum(x.to)}`), h('td', {}, arNum(x.ok)), h('td', {}, arNum(x.quantWrong)), h('td', {}, arNum(x.verbalWrong)), h('td', {}, arNum(x.wrong)))),
            h('tr', { class: 'sum' }, h('td', {}, 'المجموع'), h('td', {}, ''), h('td', {}, arNum(g.score)), h('td', {}, arNum(g.wrongQuant.length)), h('td', {}, arNum(g.wrongVerbal.length)), h('td', {}, arNum(g.wrong.length + g.blank.length)))));
        const list = (t, a) => h('p', {}, h('b', {}, t + ': '), a.length ? a.map(arNum).join('، ') : 'لا يوجد');
        res.replaceChildren(
          h('div', { class: 'omr-tablewrap' }, h('table', { class: 'omr-table' }, h('thead', {}, h('tr', {}, ...['الطالب', 'الدرجة', 'أخطاء الكمي', 'أخطاء اللفظي', 'لم يُجب'].map(t => h('th', {}, t)))), h('tbody', {}, ...rows))),
          h('h3', {}, `${S.students[S.cur].name}: ${arNum(g.score)} من ${arNum(g.total)}`),
          h('div', { class: 'omr-tablewrap' }, secT),
          list('أخطاء الكمي', g.wrongQuant), list('أخطاء اللفظي', g.wrongVerbal), list('لم يُجب عنها', g.blank));
      }
      paintResults();
      const bst = status();
      const batch = h('button', { type: 'button', class: 'omr-btn primary' }, 'تنزيل تصحيح كل الطلاب (ZIP + Excel)');
      batch.onclick = async () => { batch.disabled = true; try { await batchZip(['pptx', 'pdf', 'png'], true, bst); } catch (e) { console.error(e); setStatus(bst, 'تعذّر إنشاء الملف المضغوط.', true); } batch.disabled = false; };
      const xl = h('button', { type: 'button', class: 'omr-btn' }, 'جدول الدرجات (Excel)'); xl.onclick = async () => download(await xlsxOf(), 'الدرجات - ' + safe(S.keyName || 'الاختبار') + '.xlsx');
      return [
        sec('٢', 'الاختبار والوضع', null, examBox(), modeBox()),
        sec('٣', 'المفتاح', 'بإحدى ثلاث طرق: لصق النص أو رفع ملفه (PDF أو نص)، أو الإدخال في الشبكة، أو ورقة تظليل نموذجية مظللة.',
          h('div', { class: 'omr-row' }, h('label', { class: 'omr-inline' }, 'اسم الاختبار', kname), upKey, fin), h('div', { class: 'omr-row' }, ta, applyTxt), kst,
          h('details', { class: 'gx-det' }, h('summary', {}, `المفتاح في الشبكة (${arNum(S.key.filter(x => x >= 0).length)} / ${arNum(ex.n)})`), h('div', { class: 'gx-gridwrap' }, keyGrid))),
        sec('٤', 'إجابات الطلاب', 'أدخل إجابات كل طالب في الشبكة، أو ارفع صور أوراقهم المظللة فتُقرأ على جهازك. الحرف الأحمر إجابة خاطئة، والدائرة الزرقاء الإجابة الصحيحة.',
          stud, h('div', { class: 'omr-row' }, upSt, sin), sst, h('div', { class: 'gx-gridwrap' }, sgrid)),
        sec('٥', 'النتيجة والإخراج', 'الورقة المصححة: الصحيح بإطار أخضر، والخطأ بإطار أحمر، والصحيحة التي لم يخترها الطالب بإطار أزرق. تقرير الأخطاء بالشرح يصل في التحديث القادم.',
          res, h('h3', {}, 'الورقة المصححة للطالب الحالي'), outButtons(() => S.students[S.cur], () => S.key), h('div', { class: 'omr-row' }, batch, xl), bst),
      ];
    };
    content.replaceChildren(...build());
  }

  async function pdfText(f) {
    const lib = await libs.pdfjs();
    const doc = await lib.getDocument({ data: new Uint8Array(await f.arrayBuffer()), isEvalSupported: false }).promise;
    let t = '';
    for (let p = 1; p <= doc.numPages; p++) { const c = await (await doc.getPage(p)).getTextContent(); t += c.items.map(i => i.str).join(' ') + '\n'; }
    return t;
  }

  function paint() {
    if (S.service === 'classic') { content.replaceChildren(); classic(content); return; }
    if (S.service === 'sheet') return paintSheetService();
    if (S.service === 'explain') return paintExplain();
  }
  paintPick();
  loadTemplates().then(paint);
}
