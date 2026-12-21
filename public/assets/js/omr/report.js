// تقرير أخطاء الطالب (الخدمتان ٢ و٣): ملف PowerPoint بحجم A4 طولي، بالتنسيق المعتمد:
// غلاف بالإحصاءات، وصفحة فاصلة لكل قسم، وصفوف الأسئلة (٤ في الصفحة)، ونص استيعاب المقروء فوق أسئلته،
// وصفحة ملاحظات استيعاب المقروء. كل تعبير رياضي مجموعة أشكال واحدة.
import { libs } from '../ui.js';
import { AR, arNum, countAr, grade, parseRanges } from './exam.js';
import { layoutPara, fitPara, arText, measure } from './math.js';

export const C = { navy: '0D3B7A', gold: '9A6A00', text: '13233F', blue: '1F5AA6', red: 'C0392B', green: '1E8449', frame: 'B8860B', redBg: 'FDECEC', greenBg: 'E7F6EC', cream: 'FFF8E7', line: 'C9D2E0' };
const FONT = 'Simplified Arabic';
const PW = 7559675 / 914400, PH = 10691813 / 914400; // ٨٫٢٧ × ١١٫٦٩ بوصة
const M = 0.42, TOP = 1.18, BOTTOM = PH - 0.62, ROW = 2.32;
export const TYPES = { quant: ['حساب', 'جبر', 'هندسة', 'تفسير بيانات', 'مقارنة'], verbal: ['تناظر', 'ارتباط واختلاف', 'مفردة شاذة', 'إكمال جمل', 'خطأ سياقي', 'استيعاب المقروء'] };
const READING = 'استيعاب المقروء';

/* ---------- أدوات الرسم ---------- */
let gseq = 0;
function draw(sl, P, items, ox, oy) {
  const g = new Map();
  for (const it of items) {
    const name = it.group ? `mx${gseq}_${it.group}` : undefined;
    if (it.group && !g.has(it.group)) g.set(it.group, 1);
    if (it.k === 'text') sl.addText(it.text, { x: ox + it.x, y: oy + it.y, w: it.w, h: it.h, fontFace: FONT, fontSize: it.pt, bold: it.bold, color: it.color, align: 'right', valign: 'middle', margin: 0, rtlMode: true, lang: 'ar-SA', fit: 'none', wrap: false, objectName: name });
    else if (it.k === 'line') sl.addShape(P.ShapeType.line, { x: ox + Math.min(it.x1, it.x2), y: oy + it.y1, w: Math.abs(it.x2 - it.x1), h: 0, line: { color: it.color, width: it.wpt }, objectName: name });
    else if (it.k === 'path') {
      const xs = it.pts.map(p => p[0]), ys = it.pts.map(p => p[1]), x0 = Math.min(...xs), y0 = Math.min(...ys);
      sl.addShape(P.ShapeType.custGeom, { x: ox + x0, y: oy + y0, w: Math.max(0.01, Math.max(...xs) - x0), h: Math.max(0.01, Math.max(...ys) - y0), points: it.pts.map(([x, y]) => ({ x: x - x0, y: y - y0 })), line: { color: it.color, width: it.wpt }, fill: { type: 'none' }, objectName: name });
    }
  }
  gseq++;
}
const txt = (sl, t, o) => sl.addText(t, { fontFace: FONT, bold: true, rtlMode: true, lang: 'ar-SA', margin: 0, valign: 'middle', align: 'right', color: C.text, fontSize: 12, ...o });
const circ = (sl, P, x, y, d, color, label, pt = 11) => {
  sl.addShape(P.ShapeType.ellipse, { x, y, w: d, h: d, fill: { color }, line: { color, width: 0 } });
  txt(sl, label, { x, y, w: d, h: d, align: 'center', color: 'FFFFFF', fontSize: pt });
};
const dotted = (sl, P, x, y, w, color = C.line) => sl.addShape(P.ShapeType.line, { x, y, w, h: 0, line: { color, width: 1, dashType: 'sysDot' } });

/* ---------- الصفحة ---------- */
function page(pptx, P, ctx, line2) {
  const sl = pptx.addSlide();
  if (ctx.bg) sl.background = { data: ctx.bg };
  else {
    sl.background = { color: 'FFFFFF' };
    sl.addShape(P.ShapeType.rect, { x: 0, y: 0, w: PW, h: 0.12, fill: { color: C.navy }, line: { color: C.navy, width: 0 } });
    sl.addShape(P.ShapeType.rect, { x: 0, y: PH - 0.1, w: PW, h: 0.1, fill: { color: C.gold }, line: { color: C.gold, width: 0 } });
  }
  txt(sl, ctx.title1, { x: M, y: 0.28, w: PW - 2 * M, h: 0.36, align: 'center', color: C.navy, fontSize: 15 });
  txt(sl, line2, { x: M, y: 0.64, w: PW - 2 * M, h: 0.32, align: 'center', color: C.gold, fontSize: 12.5 });
  sl.addShape(P.ShapeType.line, { x: M, y: 1.02, w: PW - 2 * M, h: 0, line: { color: C.gold, width: 1.2 } });
  ctx.pageNo++;
  txt(sl, arNum(ctx.pageNo), { x: PW / 2 - 0.5, y: PH - 0.5, w: 1, h: 0.3, align: 'center', fontSize: 11, color: C.navy });
  return sl;
}

/* ---------- الغلاف ---------- */
function cover(pptx, P, ctx) {
  const { g, st, ex } = ctx;
  const sl = page(pptx, P, ctx, `${ctx.examName} — تقرير الأخطاء`);
  txt(sl, `تقرير أخطاء الطالب: ${st.name}`, { x: M, y: 1.3, w: PW - 2 * M, h: 0.6, align: 'center', color: C.navy, fontSize: 22 });
  const boxes = [['الدرجة', `${arNum(g.score)} / ${arNum(g.total)}`, C.navy], ['الأخطاء', arNum(g.wrong.length + g.blank.length), C.red], ['أخطاء الكمي', arNum(g.wrongQuant.length), C.blue], ['أخطاء اللفظي', arNum(g.wrongVerbal.length), C.gold]];
  const bw = (PW - 2 * M - 3 * 0.18) / 4;
  boxes.forEach(([t, v, col], i) => {
    const x = PW - M - (i + 1) * bw - i * 0.18;
    sl.addShape(P.ShapeType.roundRect, { x, y: 2.1, w: bw, h: 1.15, rectRadius: 0.12, fill: { color: 'F5F7FB' }, line: { color: col, width: 1.6 } });
    txt(sl, v, { x, y: 2.18, w: bw, h: 0.58, align: 'center', color: col, fontSize: 22 });
    txt(sl, t, { x, y: 2.78, w: bw, h: 0.36, align: 'center', fontSize: 12 });
  });
  // جدول الأقسام
  const head = ['القسم', 'الأسئلة', 'كمي', 'لفظي', 'المجموع'].map(t => ({ text: t, options: { bold: true, color: 'FFFFFF', fill: { color: C.navy }, align: 'center' } }));
  const rows = g.sections.map(x => [`القسم ${arNum(x.i + 1)}`, `${arNum(x.from)}–${arNum(x.to)}`, arNum(x.quantWrong), arNum(x.verbalWrong), arNum(x.wrong)].map(t => ({ text: t, options: { align: 'center' } })));
  rows.push(['المجموع', '', arNum(g.wrongQuant.length), arNum(g.wrongVerbal.length), arNum(g.wrong.length + g.blank.length)].map(t => ({ text: t, options: { bold: true, align: 'center', fill: { color: 'EEF2F8' } } })));
  sl.addTable([head, ...rows], { x: M, y: 3.55, w: PW - 2 * M, colW: [1.7, 1.6, 1.15, 1.15, 1.83].reverse(), fontFace: FONT, fontSize: 12, bold: true, color: C.text, rtlMode: true, border: { type: 'solid', color: C.line, pt: 1 }, rowH: 0.36 });
  let y = 3.55 + 0.36 * (rows.length + 1) + 0.35;
  const list = (title, arr, col) => {
    txt(sl, title, { x: M, y, w: PW - 2 * M, h: 0.34, color: col, fontSize: 13 }); y += 0.36;
    const L = layoutPara(arr.length ? arr.map(arNum).join('، ') : 'لا يوجد', { width: PW - 2 * M, pt: 12, color: C.text });
    draw(sl, P, L.items, M, y); y += L.h + 0.2;
  };
  list('أسئلة الكمي الخاطئة', g.wrongQuant.filter(q => !g.blank.includes(q)), C.blue);
  list('أسئلة اللفظي الخاطئة', g.wrongVerbal.filter(q => !g.blank.includes(q)), C.gold);
  list('الأسئلة التي لم يُجب عنها', g.blank, C.red);
}

/* ---------- الصفحة الفاصلة للقسم ---------- */
function divider(pptx, P, ctx, sec, items) {
  const sl = page(pptx, P, ctx, `${ctx.examName} — القسم ${arNum(sec.i + 1)}`);
  txt(sl, `القسم ${arNum(sec.i + 1)} (الأسئلة ${arNum(sec.from)}–${arNum(sec.to)})`, { x: M, y: 1.6, w: PW - 2 * M, h: 0.6, align: 'center', color: C.navy, fontSize: 22 });
  txt(sl, `الأخطاء في هذا القسم: ${countAr(sec.wrong)}`, { x: M, y: 2.3, w: PW - 2 * M, h: 0.4, align: 'center', fontSize: 14 });
  let y = 3.0;
  for (const [part, title, col] of [['quant', 'الكمي', C.blue], ['verbal', 'اللفظي', C.gold]]) {
    const own = items.filter(it => it.part === part); if (!own.length) continue;
    txt(sl, `أخطاء ${title}: ${countAr(own.length)}`, { x: M, y, w: PW - 2 * M, h: 0.4, color: col, fontSize: 15 }); y += 0.48;
    const by = {};
    for (const it of own) (by[it.type || 'غير مصنف'] ||= []).push(it.q);
    for (const [t, qs] of Object.entries(by)) {
      sl.addShape(P.ShapeType.roundRect, { x: M + 0.2, y, w: PW - 2 * M - 0.2, h: 0.42, rectRadius: 0.08, fill: { color: 'F5F7FB' }, line: { color: C.line, width: 0.8 } });
      txt(sl, `${t}: ${countAr(qs.length)}`, { x: PW - M - 3.0, y, w: 2.85, h: 0.42, fontSize: 13 });
      txt(sl, qs.map(arNum).join('، '), { x: M + 0.3, y, w: PW - 2 * M - 3.3, h: 0.42, fontSize: 12, color: col });
      y += 0.5;
    }
    y += 0.25;
  }
}

/* ---------- صف السؤال ---------- */
const CARD_W = 3.95, GAP = 0.14, PANEL_W = PW - 2 * M - CARD_W - GAP;
function optionsLayout(opts) {
  const w = opts.map(o => measure(arText(o.replace(/\\[a-z]+|[{}^]/g, '')), 11) + 0.45);
  const inner = CARD_W - 0.3;
  if (w.reduce((a, b) => a + b, 0) <= inner) return { cols: 4, rows: 1 };
  if (Math.max(...w) <= inner / 2) return { cols: 2, rows: 2 };
  return { cols: 1, rows: 4 };
}
async function imgSize(src) { return new Promise(r => { const i = new Image(); i.onload = () => r([i.naturalWidth, i.naturalHeight]); i.onerror = () => r([4, 3]); i.src = src; }); }

async function rowPlan(it, ctx) {
  const Q = it.Q, ip = 0.14;
  if (ctx.solved) {
    const qs = Q.cropQ ? await imgSize(Q.cropQ) : [4, 1], ss = Q.cropS ? await imgSize(Q.cropS) : [4, 1];
    const qh = Math.min(3.2, (CARD_W - 0.3) * qs[1] / qs[0]), sh = Math.min(3.0, (PANEL_W - 0.3) * ss[1] / ss[0]);
    return { h: Math.max(ROW, qh + 0.62, sh + 1.05) };
  }
  const textW = CARD_W - 0.7, q = Q.text ? fitPara(Q.text, { width: textW, height: 1.1, pt: 12, color: C.text }) : { h: 0.3, items: [] };
  const ol = optionsLayout(Q.options || ['', '', '', '']), optH = ol.rows * 0.36;
  const fig = Q.figure ? await imgSize(Q.figure) : null, figH = fig ? Math.min(1.6, (CARD_W - 0.4) * fig[1] / fig[0]) : 0;
  const cmpH = Q.comparison ? 0.72 : 0;
  const ex = fitPara([Q.explain, Q.tip ? '' : null].filter(x => x != null).join('\n') || '—', { width: PANEL_W - 0.3, height: 1.15 + (fig ? figH : 0), pt: 11.5, color: C.text });
  if (ex.overflow) ctx.warn.push(`الشرح طويل في السؤال ${arNum(it.q)}: صُغّر الخط إلى ٩ نقاط ولم يتسع كاملًا.`);
  else if (ex.pt < 11.5) ctx.warn.push(`صُغّر خط الشرح في السؤال ${arNum(it.q)} إلى ${arNum(ex.pt)} نقطة.`);
  const tip = Q.tip ? layoutPara(Q.tip.startsWith('تنبيه') ? Q.tip : 'تنبيه: ' + Q.tip, { width: PANEL_W - 0.3, pt: 10.5, color: C.gold }) : null;
  const cardH = ip + 0.45 + q.h + 0.12 + cmpH + figH + (figH ? 0.1 : 0) + 0.1 + optH + ip;
  const panelH = ip + 0.45 + 0.6 + 0.12 + ex.h + (tip ? tip.h + 0.08 : 0) + ip;
  return { h: Math.min(5.2, Math.max(ROW, cardH, panelH)), q, ol, fig, figH, ex, tip };
}

function drawRow(sl, P, ctx, it, plan, y) {
  const Q = it.Q, xr = PW - M, xc = xr - CARD_W, xp = M, h = plan.h - 0.1;
  const stA = it.a, keyA = it.k, L = (a) => a >= 0 ? AR[a] : '—';
  // بطاقة السؤال
  sl.addShape(P.ShapeType.roundRect, { x: xc, y, w: CARD_W, h, rectRadius: 0.08, fill: { color: 'FFFFFF' }, line: { color: C.line, width: 1 } });
  circ(sl, P, xr - 0.48, y + 0.1, 0.36, C.blue, arNum(it.q));
  if (ctx.solved) {
    if (Q.cropQ) sl.addImage({ data: Q.cropQ, x: xc + 0.15, y: y + 0.52, w: CARD_W - 0.3, h: Math.min(h - 0.62, plan.h) , sizing: { type: 'contain', w: CARD_W - 0.3, h: h - 0.62 } });
  } else {
    draw(sl, P, plan.q.items, xc + 0.15, y + 0.12);
    let yy = y + 0.12 + Math.max(0.4, plan.q.h) + 0.06;
    if (Q.comparison) {
      const cw = (CARD_W - 0.3) / 2;
      [['القيمة الأولى', Q.comparison.a, xc + 0.15 + cw], ['القيمة الثانية', Q.comparison.b, xc + 0.15]].forEach(([t, v, x]) => {
        sl.addShape(P.ShapeType.rect, { x, y: yy, w: cw, h: 0.28, fill: { color: 'EEF2F8' }, line: { color: C.line, width: 0.8 } });
        txt(sl, t, { x, y: yy, w: cw, h: 0.28, align: 'center', fontSize: 10.5, color: C.navy });
        sl.addShape(P.ShapeType.rect, { x, y: yy + 0.28, w: cw, h: 0.4, fill: { color: 'FFFFFF' }, line: { color: C.line, width: 0.8 } });
        const Lv = layoutPara(v || '', { width: cw - 0.1, pt: 12, align: 'center' }); draw(sl, P, Lv.items, x + 0.05, yy + 0.28 + Math.max(0, (0.4 - Lv.h) / 2));
      });
      yy += 0.74;
    }
    if (Q.figure && plan.figH) { sl.addImage({ data: Q.figure, x: xc + 0.2, y: yy, w: CARD_W - 0.4, h: plan.figH, sizing: { type: 'contain', w: CARD_W - 0.4, h: plan.figH } }); yy += plan.figH + 0.08; }
    const oy = y + h - 0.12 - plan.ol.rows * 0.36;
    dotted(sl, P, xc + 0.15, oy - 0.06, CARD_W - 0.3);
    const cw = (CARD_W - 0.3) / plan.ol.cols;
    (Q.options || []).slice(0, 4).forEach((o, k) => {
      const col = k % plan.ol.cols, row = Math.floor(k / plan.ol.cols), x = xr - 0.15 - (col + 1) * cw, yy2 = oy + row * 0.36;
      const mine = k === stA && stA !== keyA, good = k === keyA;
      if (mine || good) sl.addShape(P.ShapeType.roundRect, { x: x + 0.03, y: yy2 + 0.02, w: cw - 0.06, h: 0.32, rectRadius: 0.06, fill: { color: good ? C.greenBg : C.redBg }, line: { color: good ? C.green : C.red, width: 1.4 } });
      txt(sl, `(${AR[k]})`, { x: x + cw - 0.42, y: yy2 + 0.02, w: 0.36, h: 0.32, align: 'center', color: C.blue, fontSize: 11 });
      const Lo = layoutPara(o, { width: cw - 0.5, pt: 11 }); draw(sl, P, Lo.items, x + 0.06, yy2 + Math.max(0.02, (0.36 - Lo.h) / 2));
    });
  }
  // لوحة الحل والشرح
  sl.addShape(P.ShapeType.roundRect, { x: xp, y, w: PANEL_W, h, rectRadius: 0.08, fill: { color: 'FFFDF7' }, line: { color: C.frame, width: 1.2 } });
  circ(sl, P, xp + PANEL_W - 0.48, y + 0.1, 0.36, C.frame, arNum(it.q));
  txt(sl, 'الحل والشرح', { x: xp + 0.15, y: y + 0.1, w: PANEL_W - 0.75, h: 0.36, color: C.gold, fontSize: 12 });
  const optT = (a) => a >= 0 && Q.options?.[a] ? ' ' + arText(String(Q.options[a]).replace(/\\frac\{([^}]*)\}\{([^}]*)\}/g, '$1/$2').replace(/[\\{}^]/g, '').replace(/sqrt/g, '√')) : '';
  const yourT = stA >= 0 ? `إجابتك: (${L(stA)})${ctx.solved ? '' : optT(stA)} ✗` : 'إجابتك: لم تُجب ✗';
  txt(sl, yourT, { x: xp + 0.15, y: y + 0.5, w: PANEL_W - 0.3, h: 0.28, color: C.red, fontSize: 11.5 });
  txt(sl, `الصحيحة: (${L(keyA)})${ctx.solved ? '' : optT(keyA)} ✓`, { x: xp + 0.15, y: y + 0.78, w: PANEL_W - 0.3, h: 0.28, color: C.green, fontSize: 11.5 });
  dotted(sl, P, xp + 0.15, y + 1.12, PANEL_W - 0.3);
  if (ctx.solved) {
    if (Q.cropS) sl.addImage({ data: Q.cropS, x: xp + 0.15, y: y + 1.18, w: PANEL_W - 0.3, h: h - 1.3, sizing: { type: 'contain', w: PANEL_W - 0.3, h: h - 1.3 } });
  } else {
    draw(sl, P, plan.ex.items, xp + 0.15, y + 1.18);
    if (plan.tip) draw(sl, P, plan.tip.items, xp + 0.15, y + 1.22 + plan.ex.h);
  }
}

// صندوق نص استيعاب المقروء
function passageBox(sl, P, text, y, cont) {
  const t = (cont ? '(تابع) ' : '') + text;
  const L = fitPara(t, { width: PW - 2 * M - 0.4, height: 2.6, pt: 11.5, color: C.text });
  const h = L.h + 0.5;
  sl.addShape(P.ShapeType.roundRect, { x: M, y, w: PW - 2 * M, h, rectRadius: 0.08, fill: { color: C.cream }, line: { color: C.frame, width: 1 } });
  txt(sl, 'النص' + (cont ? ' (تابع)' : ''), { x: M + 0.2, y: y + 0.06, w: PW - 2 * M - 0.4, h: 0.3, color: C.gold, fontSize: 12 });
  draw(sl, P, L.items, M + 0.2, y + 0.38);
  return h + 0.12;
}
const passageH = (text) => fitPara('(تابع) ' + text, { width: PW - 2 * M - 0.4, height: 2.6, pt: 11.5 }).h + 0.62;

/* ---------- التقرير كاملًا ----------
   bank: { name, questions: { [q]: {text, options, section, type, figure, comparison, passage, explain, tip, cropQ, cropS} }, passages: { id: text } }
   student: { name, ans }، key: مصفوفة، ex: الاختبار */
export async function buildReport({ bank, student, key, ex, examName, bg = null, solved = false }) {
  const P0 = await libs.pptx(), pptx = new P0();
  pptx.defineLayout({ name: 'A4P', width: PW, height: PH }); pptx.layout = 'A4P'; pptx.rtlMode = true;
  pptx.title = `تقرير أخطاء ${student.name}`;
  const g = grade(student.ans, key, ex), quant = parseRanges(ex.quant, ex.n);
  const ctx = { g, st: student, ex, bg, solved, examName: examName || bank?.name || 'الاختبار', title1: 'التوقعات المرئية في القدرات الكمية واللفظية', pageNo: 0, warn: [] };
  cover(pptx, pptx, ctx);
  const qs = bank?.questions || {}, passages = bank?.passages || {};
  const readingWrong = [];
  for (const sec of g.sections) {
    const wrongs = [];
    for (let q = sec.from; q <= sec.to; q++) {
      const k = key[q - 1]; if (k == null || k < 0 || student.ans[q - 1] === k) continue;
      const Q = qs[q] || {}, part = quant.has(q) ? 'quant' : 'verbal';
      wrongs.push({ q, a: student.ans[q - 1], k, Q, part, type: Q.type || '' });
    }
    if (!wrongs.length) continue;
    divider(pptx, pptx, ctx, sec, wrongs);
    for (const part of ['quant', 'verbal']) {
      const list = wrongs.filter(w => w.part === part); if (!list.length) continue;
      const line2 = `${ctx.examName} — أخطاء ${part === 'quant' ? 'الكمي' : 'اللفظي'} (القسم ${arNum(sec.i + 1)})`;
      let sl = null, y = 0, shownPassage = null;
      for (const it of list) {
        if (it.type === READING || it.Q.passage) readingWrong.push(it);
        const plan = await rowPlan(it, ctx);
        const pid = it.Q.passage && passages[it.Q.passage] ? it.Q.passage : null;
        const need = plan.h + (pid && pid !== shownPassage ? passageH(passages[pid]) : 0);
        if (!sl || y + need > BOTTOM) { sl = page(pptx, pptx, ctx, line2); y = TOP; if (pid && pid === shownPassage) y += passageBox(sl, pptx, passages[pid], y, true); }
        if (pid && pid !== shownPassage) { y += passageBox(sl, pptx, passages[pid], y, false); shownPassage = pid; }
        drawRow(sl, pptx, ctx, it, plan, y); y += plan.h;
      }
    }
  }
  // ملاحظات على أخطاء استيعاب المقروء
  if (readingWrong.length) {
    const sl = page(pptx, pptx, ctx, `${ctx.examName} — ملاحظات`);
    txt(sl, 'ملاحظات على أخطاء استيعاب المقروء', { x: M, y: 1.3, w: PW - 2 * M, h: 0.5, align: 'center', color: C.navy, fontSize: 18 });
    let y = 2.0;
    const general = ['اقرأ السؤال أولًا ثم ارجع إلى النص لتبحث عن موضع الإجابة.', 'الفكرة الرئيسة تشمل النص كله لا فقرة منه.', 'لا تعتمد على معلوماتك السابقة؛ الإجابة من النص وحده.'];
    for (const it of readingWrong) {
      const L = layoutPara(`السؤال ${arNum(it.q)}: ${it.Q.tip || it.Q.explain || 'راجع موضع الإجابة في النص.'}`, { width: PW - 2 * M - 0.3, pt: 12 });
      if (y + L.h > BOTTOM - 1.4) break;
      draw(sl, pptx, L.items, M + 0.15, y); y += L.h + 0.14;
    }
    y += 0.2; txt(sl, 'نصائح عامة', { x: M, y, w: PW - 2 * M, h: 0.36, color: C.gold, fontSize: 14 }); y += 0.42;
    for (const t of general) { txt(sl, '• ' + t, { x: M + 0.15, y, w: PW - 2 * M - 0.3, h: 0.32, fontSize: 12 }); y += 0.36; }
  }
  const buf = await pptx.write({ outputType: 'arraybuffer' });
  return { blob: await groupMath(buf), warn: ctx.warn };
}

/* تجميع أشكال كل تعبير رياضي في مجموعة (Group) واحدة بتعديل ملفات الشرائح بعد إنشائها */
async function groupMath(buf) {
  const JSZip = await libs.jszip(), zip = await JSZip.loadAsync(buf);
  const files = Object.keys(zip.files).filter(f => /^ppt\/slides\/slide\d+\.xml$/.test(f));
  for (const f of files) {
    let xml = await zip.file(f).async('string');
    if (!xml.includes('name="mx')) continue;
    let maxId = 1; xml.replace(/<p:cNvPr id="(\d+)"/g, (_, n) => { maxId = Math.max(maxId, +n); return _; });
    const shapes = []; const re = /<p:sp>[\s\S]*?<\/p:sp>/g; let m;
    while ((m = re.exec(xml))) { const nm = m[0].match(/<p:cNvPr id="\d+" name="(mx\d+_\d+)"/); shapes.push({ s: m.index, e: m.index + m[0].length, xml: m[0], g: nm ? nm[1] : null }); }
    const byG = new Map(); for (const sh of shapes) if (sh.g) (byG.get(sh.g) || byG.set(sh.g, []).get(sh.g)).push(sh);
    const cut = [];
    for (const [gname, list] of byG) {
      if (list.length < 2) continue;
      let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
      for (const sh of list) {
        const o = sh.xml.match(/<a:off x="(-?\d+)" y="(-?\d+)"\/>/), e = sh.xml.match(/<a:ext cx="(\d+)" cy="(\d+)"\/>/); if (!o || !e) continue;
        x0 = Math.min(x0, +o[1]); y0 = Math.min(y0, +o[2]); x1 = Math.max(x1, +o[1] + +e[1]); y1 = Math.max(y1, +o[2] + +e[2]);
      }
      const grp = `<p:grpSp><p:nvGrpSpPr><p:cNvPr id="${++maxId}" name="تعبير رياضي ${gname.replace('mx', '')}"/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="${x0}" y="${y0}"/><a:ext cx="${x1 - x0}" cy="${y1 - y0}"/><a:chOff x="${x0}" y="${y0}"/><a:chExt cx="${x1 - x0}" cy="${y1 - y0}"/></a:xfrm></p:grpSpPr>${list.map(s => s.xml).join('')}</p:grpSp>`;
      cut.push(...list.map((s, i) => ({ s: s.s, e: s.e, rep: i === 0 ? grp : '' })));
    }
    cut.sort((a, b) => b.s - a.s);
    for (const c of cut) xml = xml.slice(0, c.s) + c.rep + xml.slice(c.e);
    zip.file(f, xml);
  }
  return zip.generateAsync({ type: 'blob', mimeType: 'application/vnd.openxmlformats-officedocument.presentationml.presentation' });
}
