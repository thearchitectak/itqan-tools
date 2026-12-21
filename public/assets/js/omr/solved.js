// الخدمة ٣: التصحيح من اختبار محلول جاهز. تقتطع الأداة لكل سؤال صورتين (السؤال، وحله وشرحه) فتبقى الرسوم والرموز كما هي،
// وتُحفظ مرة واحدة لكل اختبار في بنكه. التقسيم: محلي بقالب صفحة معروف مع إطارات تُسحب وتُعدّل، أو بالذكاء الاصطناعي.
import { h } from '../ui.js';
import { visionMulti, AiError } from '../ai-tools.js';
import { arNum, countAr } from './exam.js';
import { saveBank, listBanks } from './sheet.js';
import { newBank } from './bank.js';
import { estimate } from './cost.js';

const COL = { question: '#1F5AA6', solution: '#B8860B' };

// إطارات قالب منتظم: cols×rows في الصفحة، والترتيب من اليمين إلى اليسار ثم من أعلى إلى أسفل
export function gridFrames(pages, { perPage = 8, cols = 2, layout = 'below', firstQ = 1, solStart = 0, qPages = 0, margin = 0.04, split = 0.55 }) {
  const rows = Math.ceil(perPage / cols), out = [], cw = (1 - 2 * margin) / cols, rh = (1 - 2 * margin) / rows;
  const cells = []; for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) if (cells.length < perPage) cells.push([1 - margin - (c + 1) * cw, margin + r * rh]);
  if (layout === 'below') {
    let q = firstQ;
    pages.forEach((_, p) => cells.forEach(([x, y]) => {
      out.push({ q, kind: 'question', page: p, box: [x + 0.005, y + 0.005, cw - 0.01, rh * split - 0.01] });
      out.push({ q, kind: 'solution', page: p, box: [x + 0.005, y + rh * split, cw - 0.01, rh * (1 - split) - 0.005] });
      q++;
    }));
  } else {
    const nq = qPages || Math.max(1, solStart || Math.ceil(pages.length / 2)), s0 = solStart || nq;
    let q = firstQ; for (let p = 0; p < nq && p < pages.length; p++) for (const [x, y] of cells) out.push({ q: q++, kind: 'question', page: p, box: [x + 0.005, y + 0.005, cw - 0.01, rh - 0.01] });
    q = firstQ; for (let p = s0; p < pages.length; p++) for (const [x, y] of cells) out.push({ q: q++, kind: 'solution', page: p, box: [x + 0.005, y + 0.005, cw - 0.01, rh - 0.01] });
  }
  return out;
}

// تضييق الإطار على المحتوى (حذف الهوامش البيضاء)
export function tighten(canvas, f) {
  const W = canvas.width, H = canvas.height, [x, y, w, hh] = f.box;
  const sx = Math.max(0, Math.floor(x * W)), sy = Math.max(0, Math.floor(y * H)), sw = Math.max(1, Math.min(W - sx, Math.round(w * W))), sh = Math.max(1, Math.min(H - sy, Math.round(hh * H)));
  const d = canvas.getContext('2d').getImageData(sx, sy, sw, sh).data;
  let x0 = sw, y0 = sh, x1 = -1, y1 = -1;
  for (let j = 0; j < sh; j += 2) for (let i = 0; i < sw; i += 2) { const k = (j * sw + i) * 4; if (d[k] + d[k + 1] + d[k + 2] < 600) { if (i < x0) x0 = i; if (i > x1) x1 = i; if (j < y0) y0 = j; if (j > y1) y1 = j; } }
  if (x1 < 0) return f;
  const p = 6;
  f.box = [(sx + Math.max(0, x0 - p)) / W, (sy + Math.max(0, y0 - p)) / H, Math.min(sw, x1 - x0 + 2 * p) / W, Math.min(sh, y1 - y0 + 2 * p) / H];
  return f;
}

function cropTo(canvas, box) {
  const W = canvas.width, H = canvas.height, [x, y, w, hh] = box;
  const c = document.createElement('canvas'); c.width = Math.max(1, Math.round(w * W)); c.height = Math.max(1, Math.round(hh * H));
  const g = c.getContext('2d'); g.fillStyle = '#fff'; g.fillRect(0, 0, c.width, c.height); g.drawImage(canvas, x * W, y * H, w * W, hh * H, 0, 0, c.width, c.height);
  return c;
}
// عدة إطارات للسؤال نفسه تُرصّ رأسيًا في صورة واحدة
function stack(cs, max = 1500) {
  const W = Math.max(...cs.map(c => c.width)), H = cs.reduce((a, c) => a + c.height, 0), k = Math.min(1, max / Math.max(W, H));
  const o = document.createElement('canvas'); o.width = Math.round(W * k); o.height = Math.round(H * k);
  const g = o.getContext('2d'); g.fillStyle = '#fff'; g.fillRect(0, 0, o.width, o.height);
  let y = 0; for (const c of cs) { g.drawImage(c, (W - c.width) * k, y * k, c.width * k, c.height * k); y += c.height; }
  return o.toDataURL('image/jpeg', 0.88);
}

export function solvedSection({ ex, mode, fileToPages, onChange }) {
  let banks = [], bank = null, pages = [], frames = [], pg = 0, selI = -1;
  const root = h('div', { class: 'omr-col' }), st = h('div', { class: 'omr-status', role: 'status' });
  const setSt = (t, err) => { st.className = 'omr-status' + (err ? ' err' : ''); st.textContent = t; };
  const cv = h('canvas', { class: 'gx-solcv' }), side = h('div', { class: 'gx-solside' });
  let scale = 1;

  async function init() { banks = await listBanks(); bank = banks.find(b => b.id === localStorage.getItem('itq-grader-bank')) || banks[0] || null; paint(); onChange?.(bank); }
  const cropsCount = () => Object.values(bank?.questions || {}).filter(q => q.cropQ && q.cropS).length;

  function paint() {
    const sel = h('select', { class: 'input' }, h('option', { value: '' }, '— اختر بنكًا —'), ...banks.map(b => h('option', { value: b.id }, b.name)));
    sel.value = bank?.id || ''; sel.onchange = () => { bank = banks.find(b => b.id === sel.value) || null; try { localStorage.setItem('itq-grader-bank', bank?.id || ''); } catch { } paint(); onChange?.(bank); };
    const add = h('button', { type: 'button', class: 'omr-btn' }, '+ بنك جديد');
    add.onclick = async () => { const name = prompt('اسم الاختبار:', 'الاختبار الأول'); if (!name) return; const b = newBank(name.trim(), ex().n); await saveBank(b); banks.unshift(b); bank = b; try { localStorage.setItem('itq-grader-bank', b.id); } catch { } paint(); onChange?.(bank); };
    const kids = [h('div', { class: 'omr-row' }, h('label', { class: 'omr-inline' }, 'بنك الاختبار', sel), add), st];
    if (bank) {
      kids.push(h('p', { class: 'omr-hint' }, `في البنك صور ${countAr(cropsCount())} (السؤال وحله).`));
      const inp = h('input', { type: 'file', accept: 'application/pdf,image/*', hidden: true });
      inp.onchange = async () => { const f = inp.files[0]; inp.value = ''; if (!f) return; setSt('جارٍ تحويل صفحات الملف إلى صور…'); try { pages = await fileToPages(f); pg = 0; frames = []; setSt(`فُتح ${countAr(pages.length, 'صفحة', 'صفحتان', 'صفحات', 'صفحة')}. اختر طريقة التقسيم.`); paint(); } catch { setSt('تعذّر فتح الملف.', true); } };
      kids.push(h('div', { class: 'omr-row' }, h('button', { type: 'button', class: 'omr-btn primary', onclick: () => inp.click() }, 'رفع الاختبار المحلول (PDF)'), inp));
      if (pages.length) kids.push(splitBox(), editorBox());
    }
    root.replaceChildren(...kids);
    if (pages.length) drawPage();
  }

  function splitBox() {
    const per = h('input', { class: 'input', type: 'number', min: 1, max: 20, value: 8, style: { width: '80px' } });
    const cols = h('input', { class: 'input', type: 'number', min: 1, max: 4, value: 2, style: { width: '70px' } });
    const first = h('input', { class: 'input', type: 'number', min: 1, max: ex().n, value: 1, style: { width: '80px' } });
    const lay = h('select', { class: 'input' }, h('option', { value: 'below' }, 'الشرح تحت السؤال'), h('option', { value: 'later' }, 'الشرح في صفحات لاحقة'));
    const sol = h('input', { class: 'input', type: 'number', min: 1, value: Math.ceil(pages.length / 2) + 1, style: { width: '80px' } });
    const solL = h('label', { class: 'omr-inline', hidden: true }, 'أول صفحة للحلول', sol);
    lay.onchange = () => { solL.hidden = lay.value !== 'later'; };
    const local = h('button', { type: 'button', class: 'omr-btn' }, 'تقسيم بقالب الصفحة');
    local.onclick = () => {
      frames = gridFrames(pages, { perPage: +per.value, cols: +cols.value, layout: lay.value, firstQ: +first.value, solStart: lay.value === 'later' ? +sol.value - 1 : 0 });
      frames = frames.filter(f => f.q <= ex().n);
      frames.forEach(f => tighten(pages[f.page].canvas, f));
      setSt(`أُنشئ ${countAr(frames.length, 'إطار', 'إطاران', 'إطارات', 'إطارًا')}. اسحب أي إطار لتحريكه، واسحب ركنه السفلي الأيسر لتغيير حجمه، ثم احفظ.`); selI = -1; drawPage(); renderSide();
    };
    const ai = h('button', { type: 'button', class: 'omr-btn', disabled: mode() === 'local' }, 'تقسيم بالذكاء الاصطناعي');
    ai.onclick = async () => {
      if (!confirm(`سيُرسل ${countAr(pages.length, 'صفحة', 'صفحتان', 'صفحات', 'صفحة')}.\n${estimate('solvedmap', pages.length, mode())}\nهل تتابع؟`)) return;
      frames = [];
      for (let p = 0; p < pages.length; p++) {
        setSt(`جارٍ تحديد الأسئلة والحلول في الصفحة ${arNum(p + 1)} من ${arNum(pages.length)}…`);
        try {
          const r = await visionMulti('solvedmap', [pages[p].canvas], { provider: mode(), maxSide: 1600 });
          for (const it of r.data?.items || []) if (+it.q >= 1 && +it.q <= ex().n && Array.isArray(it.box) && it.box.length === 4) frames.push({ q: +it.q, kind: it.kind === 'solution' ? 'solution' : 'question', page: p, box: it.box.map(Number) });
        } catch (e) { setSt(e instanceof AiError ? e.message : 'تعذّرت معالجة إحدى الصفحات.', true); if (e.unavailable || e.limit) break; }
      }
      setSt(`حُدد ${countAr(frames.length, 'إطار', 'إطاران', 'إطارات', 'إطارًا')}. راجعها ثم احفظ.`); drawPage(); renderSide();
    };
    return h('div', { class: 'gx-aibox' },
      h('div', { class: 'omr-row' }, h('label', { class: 'omr-inline' }, 'أسئلة في الصفحة', per), h('label', { class: 'omr-inline' }, 'أعمدة', cols), h('label', { class: 'omr-inline' }, 'أول رقم', first), h('label', { class: 'omr-inline' }, 'موضع الشرح', lay), solL),
      h('div', { class: 'omr-row' }, local, ai),
      h('p', { class: 'omr-hint' }, 'قالب مسار: ٨ أسئلة في الصفحة. الأزرق إطار السؤال، والذهبي إطار الحل والشرح. ترتيب الأعمدة من اليمين.'));
  }

  function editorBox() {
    const prev = h('button', { type: 'button', class: 'omr-btn', onclick: () => { pg = Math.max(0, pg - 1); selI = -1; drawPage(); renderSide(); } }, 'الصفحة السابقة');
    const next = h('button', { type: 'button', class: 'omr-btn', onclick: () => { pg = Math.min(pages.length - 1, pg + 1); selI = -1; drawPage(); renderSide(); } }, 'الصفحة التالية');
    const addQ = h('button', { type: 'button', class: 'omr-btn', onclick: () => addFrame('question') }, '+ إطار سؤال');
    const addS = h('button', { type: 'button', class: 'omr-btn', onclick: () => addFrame('solution') }, '+ إطار حل');
    const save = h('button', { type: 'button', class: 'omr-btn primary' }, 'حفظ الصور في البنك');
    save.onclick = async () => {
      const byQ = {};
      for (const f of frames) ((byQ[f.q] ||= { question: [], solution: [] })[f.kind]).push(f);
      let n = 0;
      for (const [q, k] of Object.entries(byQ)) {
        const Q = bank.questions[q] ||= {};
        const srt = (a) => a.sort((x, y) => x.page - y.page || x.box[1] - y.box[1]).map(f => cropTo(pages[f.page].canvas, f.box));
        if (k.question.length) Q.cropQ = stack(srt(k.question));
        if (k.solution.length) Q.cropS = stack(srt(k.solution));
        if (Q.cropQ && Q.cropS) n++;
      }
      await saveBank(bank); onChange?.(bank); setSt(`حُفظت صور ${countAr(n)} في البنك «${bank.name}».`); paint();
    };
    return h('div', { class: 'omr-col' }, h('div', { class: 'omr-row' }, prev, h('span', { class: 'omr-hint gx-pgno' }, ''), next, addQ, addS, save), h('div', { class: 'gx-solwrap' }, cv, side));
  }
  function addFrame(kind) {
    const near = frames.filter(f => f.page === pg).map(f => f.q);
    frames.push({ q: near.length ? Math.max(...near) + (kind === 'question' ? 1 : 0) : 1, kind, page: pg, box: [0.3, 0.4, 0.4, 0.2] });
    selI = frames.length - 1; drawPage(); renderSide();
  }

  function drawPage() {
    const p = pages[pg]; if (!p) return;
    const wrapW = Math.min(760, (root.clientWidth || 900) - 260);
    scale = Math.max(0.2, wrapW / p.canvas.width);
    cv.width = Math.round(p.canvas.width * scale); cv.height = Math.round(p.canvas.height * scale);
    const g = cv.getContext('2d'); g.drawImage(p.canvas, 0, 0, cv.width, cv.height);
    frames.forEach((f, i) => {
      if (f.page !== pg) return;
      const [x, y, w, hh] = f.box, X = x * cv.width, Y = y * cv.height, W = w * cv.width, H = hh * cv.height;
      g.strokeStyle = COL[f.kind]; g.lineWidth = i === selI ? 3.5 : 2; g.setLineDash(f.kind === 'solution' ? [7, 4] : []); g.strokeRect(X, Y, W, H); g.setLineDash([]);
      g.fillStyle = COL[f.kind]; g.font = 'bold 14px "Cairo Variable", Cairo, Tahoma, sans-serif'; g.direction = 'rtl'; g.textAlign = 'right'; g.textBaseline = 'middle';
      const lab = (f.kind === 'question' ? 'سؤال ' : 'حل ') + arNum(f.q), tw = g.measureText(lab).width + 12;
      g.fillRect(X + W - tw, Y, tw, 22); g.fillStyle = '#fff'; g.fillText(lab, X + W - 6, Y + 11);
      g.fillStyle = COL[f.kind]; g.fillRect(X - 5, Y + H - 5, 10, 10);
    });
    const no = root.querySelector('.gx-pgno'); if (no) no.textContent = `الصفحة ${arNum(pg + 1)} من ${arNum(pages.length)}`;
  }
  function renderSide() {
    const f = frames[selI];
    const onPage = frames.map((x, i) => [x, i]).filter(([x]) => x.page === pg);
    const list = h('div', { class: 'gx-sollist' }, ...onPage.map(([x, i]) => { const b = h('button', { type: 'button', class: 'omr-chip' + (i === selI ? ' on' : '') }, `${x.kind === 'question' ? 'سؤال' : 'حل'} ${arNum(x.q)}`); b.onclick = () => { selI = i; drawPage(); renderSide(); }; return b; }));
    if (!f) { side.replaceChildren(h('p', { class: 'omr-hint' }, 'انقر إطارًا لتعديل رقمه ونوعه.'), list); return; }
    const q = h('input', { class: 'input', type: 'number', min: 1, max: ex().n, value: f.q, style: { width: '90px' } }); q.onchange = () => { f.q = +q.value; drawPage(); renderSide(); };
    const k = h('select', { class: 'input' }, h('option', { value: 'question' }, 'سؤال'), h('option', { value: 'solution' }, 'حل وشرح')); k.value = f.kind; k.onchange = () => { f.kind = k.value; drawPage(); renderSide(); };
    const tight = h('button', { type: 'button', class: 'omr-btn', onclick: () => { tighten(pages[f.page].canvas, f); drawPage(); } }, 'ضبط على المحتوى');
    const del = h('button', { type: 'button', class: 'omr-btn', onclick: () => { frames.splice(selI, 1); selI = -1; drawPage(); renderSide(); } }, 'حذف الإطار');
    side.replaceChildren(h('label', { class: 'omr-inline' }, 'رقم السؤال', q), h('label', { class: 'omr-inline' }, 'النوع', k), h('div', { class: 'omr-row' }, tight, del), list);
  }
  // السحب: تحريك الإطار، أو تغيير حجمه من ركنه السفلي الأيسر
  let drag = null;
  const at = (e) => { const r = cv.getBoundingClientRect(); return [(e.clientX - r.left) / r.width, (e.clientY - r.top) / r.height]; };
  cv.addEventListener('pointerdown', (e) => {
    const [px, py] = at(e), tol = 10 / cv.width;
    let hit = -1, mode2 = 'move';
    frames.forEach((f, i) => { if (f.page !== pg) return; const [x, y, w, hh] = f.box; if (Math.abs(px - x) < tol * 1.5 && Math.abs(py - (y + hh)) < tol * 1.5) { hit = i; mode2 = 'size'; } else if (hit < 0 && px >= x && px <= x + w && py >= y && py <= y + hh) hit = i; });
    selI = hit; renderSide(); drawPage();
    if (hit >= 0) { drag = { i: hit, mode: mode2, p0: [px, py], b0: [...frames[hit].box] }; cv.setPointerCapture(e.pointerId); }
  });
  cv.addEventListener('pointermove', (e) => {
    if (!drag) return; const [px, py] = at(e), dx = px - drag.p0[0], dy = py - drag.p0[1], f = frames[drag.i], [x, y, w, hh] = drag.b0;
    if (drag.mode === 'move') f.box = [Math.min(1 - w, Math.max(0, x + dx)), Math.min(1 - hh, Math.max(0, y + dy)), w, hh];
    else { const nx = Math.min(x + w - 0.02, Math.max(0, x + dx)); f.box = [nx, y, x + w - nx, Math.max(0.02, Math.min(1 - y, hh + dy))]; }
    drawPage();
  });
  cv.addEventListener('pointerup', () => { drag = null; });

  init();
  root.getBank = () => bank;
  return root;
}
