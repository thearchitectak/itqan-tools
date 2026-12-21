// الرموز الرياضية في نصوص المصحح (الأسئلة والشروح): صيغة كتابة بسيطة، ومعاينتها في الصفحة، وتخطيطها أشكالًا في PowerPoint.
// الصيغة: الكسر \frac{البسط}{المقام}، والأس س^{2}، والجذر \sqrt{س}، والجذر النوني \sqrt[3]{س}.
// القواعد: الكسر بسط فوق مقام بينهما خط، والأس أعلى يسار الأساس ملاصقًا له، والجذر عربي معكوس خطّافه على يمين ما تحته
// والشرطة تمتد يسارًا فوقه والمعامل على يمينه، ولا مربعات منقطة، و− للسالب و٫ للفاصلة العشرية و٪ للنسبة.

/* ---------- الأرقام والرموز ---------- */
export function arText(s) {
  return String(s ?? '')
    .replace(/(\d)\.(\d)/g, '$1٫$2')
    .replace(/(^|[\s(=+×÷<>≤≥،:])-(?=\s*[\d٠-٩a-zA-Zء-ي(\\])/g, '$1−')
    .replace(/%/g, '٪')
    .replace(/\*/g, '×')
    .replace(/\d/g, d => '٠١٢٣٤٥٦٧٨٩'[d]);
}

/* ---------- التحليل: نص ← شجرة ---------- */
// العقد: {t:'text', s} | {t:'frac', num, den} | {t:'sup', base, exp} | {t:'sqrt', idx, body}
export function parseMath(src) {
  let i = 0; const s = String(src ?? '');
  function group() { // بعد «{»
    const out = seq('}'); if (s[i] === '}') i++; return out;
  }
  function seq(stop) {
    const out = []; let buf = '';
    const flush = () => { if (buf) { out.push({ t: 'text', s: buf }); buf = ''; } };
    while (i < s.length) {
      const c = s[i];
      if (stop && c === stop) break;
      if (s.startsWith('\\frac{', i)) { flush(); i += 6; const num = group(); let den = []; if (s[i] === '{') { i++; den = group(); } out.push({ t: 'frac', num, den }); continue; }
      if (s.startsWith('\\sqrt', i)) {
        flush(); i += 5; let idx = null;
        if (s[i] === '[') { i++; const j = s.indexOf(']', i); idx = [{ t: 'text', s: s.slice(i, j < 0 ? s.length : j) }]; i = j < 0 ? s.length : j + 1; }
        let body = []; if (s[i] === '{') { i++; body = group(); }
        out.push({ t: 'sqrt', idx, body }); continue;
      }
      if (c === '^') {
        i++; let exp;
        if (s[i] === '{') { i++; exp = group(); } else { exp = [{ t: 'text', s: s[i] || '' }]; i++; }
        flush();
        // الأساس: العقدة السابقة، أو آخر «كلمة» من النص السابق
        let base = [];
        const prev = out[out.length - 1];
        if (prev && prev.t === 'text') {
          const m = prev.s.match(/(\S+)$/);
          if (m) { base = [{ t: 'text', s: m[1] }]; prev.s = prev.s.slice(0, -m[1].length); if (!prev.s) out.pop(); }
        } else if (prev) { base = [out.pop()]; }
        out.push({ t: 'sup', base, exp }); continue;
      }
      if (c === '\\' && /[{}]/.test(s[i + 1] || '')) { buf += s[i + 1]; i += 2; continue; }
      buf += c; i++;
    }
    flush();
    return out;
  }
  return seq(null);
}
export const hasMath = (s) => /\\frac|\\sqrt|\^/.test(String(s || ''));

/* ---------- المعاينة في الصفحة (HTML) ---------- */
const esc = (s) => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
export function mathHtml(src, { ar = true } = {}) {
  const T = (s) => esc(ar ? arText(s) : s).replace(/\n/g, '<br>');
  const r = (nodes) => nodes.map(n => {
    if (n.t === 'text') return T(n.s);
    if (n.t === 'frac') return `<span class="mx-frac"><span>${r(n.num)}</span><span>${r(n.den)}</span></span>`;
    if (n.t === 'sup') return `<span class="mx-sup"><span>${r(n.base)}</span><sup>${r(n.exp)}</sup></span>`;
    if (n.t === 'sqrt') return `<span class="mx-sqrt">${n.idx ? `<sup class="mx-idx">${r(n.idx)}</sup>` : ''}<span class="mx-hook">√</span><span class="mx-rad">${r(n.body)}</span></span>`;
    return '';
  }).join('');
  return r(parseMath(src));
}
export const MATH_CSS = `.mx-frac{display:inline-flex;flex-direction:column;vertical-align:middle;text-align:center;margin:0 .15em;line-height:1.15}.mx-frac>span:first-child{border-bottom:1.5px solid currentColor;padding:0 .2em}.mx-frac>span{font-size:.9em}
.mx-sup sup{font-size:.68em;vertical-align:.55em;margin:0}.mx-sqrt{display:inline-flex;align-items:flex-end;white-space:nowrap}.mx-hook{display:inline-block;transform:scaleX(-1);font-size:1.15em;line-height:1}.mx-rad{border-top:1.5px solid currentColor;padding:0 .15em;margin-right:-.1em}.mx-idx{font-size:.6em;align-self:flex-start}`;

/* ---------- القياس ---------- */
const FONT_STACK = '"Simplified Arabic", "Traditional Arabic", "Arial", sans-serif';
let mctx = null;
export function measure(text, pt, bold = true) {
  mctx ||= document.createElement('canvas').getContext('2d');
  mctx.font = `${bold ? 'bold ' : ''}${pt}pt ${FONT_STACK}`;
  mctx.direction = 'rtl';
  return mctx.measureText(text).width / 96; // بوصة
}
const PT = 1 / 72; // بوصة

/* ---------- التخطيط: صناديق رياضية ← أشكال PowerPoint ---------- */
// كل صندوق: { w, asc, desc, draw(x, yBase, out) } بالبوصة؛ x الحافة اليسرى، yBase خط الأساس (لأسفل موجب)
function textBox(s, pt, st) {
  const w = measure(s, pt, st.bold);
  return { w, asc: pt * PT * 0.95, desc: pt * PT * 0.45, draw(x, y, out) { out.push({ k: 'text', x, y: y - pt * PT * 0.95, w: w + 0.02, h: pt * PT * 1.4, text: s, pt, color: st.color, bold: st.bold }); } };
}
function rowBox(nodes, pt, st) {
  const parts = nodes.map(n => nodeBox(n, pt, st)).filter(b => b.w > 0);
  const w = parts.reduce((a, b) => a + b.w, 0);
  return {
    w, asc: Math.max(pt * PT * 0.95, ...parts.map(p => p.asc)), desc: Math.max(pt * PT * 0.45, ...parts.map(p => p.desc)),
    // من اليمين إلى اليسار
    draw(x, y, out) { let r = x + w; for (const p of parts) { r -= p.w; p.draw(r, y, out); } },
  };
}
function nodeBox(n, pt, st) {
  if (n.t === 'text') { const s = st.ar ? arText(n.s) : n.s; return s.trim() || s === ' ' ? textBox(s, pt, st) : { w: 0, asc: 0, desc: 0, draw() { } }; }
  if (n.t === 'frac') {
    const sp = pt * 0.85, a = rowBox(n.num, sp, st), b = rowBox(n.den, sp, st), w = Math.max(a.w, b.w) + pt * PT * 0.5, axis = pt * PT * 0.32, gap = pt * PT * 0.12;
    return {
      w, asc: axis + gap + a.asc + a.desc, desc: gap + b.asc + b.desc - axis,
      draw(x, y, out) {
        const ly = y - axis;
        a.draw(x + (w - a.w) / 2, ly - gap - a.desc, out);
        out.push({ k: 'line', x1: x + pt * PT * 0.1, y1: ly, x2: x + w - pt * PT * 0.1, y2: ly, color: st.color, wpt: Math.max(0.75, pt / 14) });
        b.draw(x + (w - b.w) / 2, ly + gap + b.asc, out);
      },
    };
  }
  if (n.t === 'sup') {
    const b = rowBox(n.base, pt, st), e = rowBox(n.exp, pt * 0.62, st), rise = pt * PT * 0.48;
    // الأس أعلى يسار الأساس وملاصق له
    return { w: b.w + e.w, asc: Math.max(b.asc, rise + e.asc), desc: b.desc, draw(x, y, out) { e.draw(x, y - rise, out); b.draw(x + e.w, y, out); } };
  }
  if (n.t === 'sqrt') {
    const b = rowBox(n.body, pt, st), ix = n.idx ? rowBox(n.idx, pt * 0.55, st) : null;
    const hw = pt * PT * 0.5, pad = pt * PT * 0.12, top = b.asc + pad * 1.5;
    const w = b.w + hw + pad + (ix ? ix.w * 0.8 : 0);
    return {
      w, asc: top + pt * PT * 0.05, desc: b.desc,
      draw(x, y, out) {
        const xr = x + w - (ix ? ix.w * 0.8 : 0), yT = y - top, yB = y + b.desc * 0.6, H = yB - yT;
        // الخطّاف على يمين ما تحت الجذر، والشرطة تمتد يسارًا فوقه
        out.push({ k: 'path', pts: [[xr, yT + 0.62 * H], [xr - 0.2 * hw, yT + 0.52 * H], [xr - 0.55 * hw, yB], [xr - hw, yT], [x, yT]], color: st.color, wpt: Math.max(0.9, pt / 12) });
        b.draw(xr - hw - b.w - pad * 0.3, y, out);
        if (ix) ix.draw(xr - ix.w * 0.2, yT + 0.45 * H, out);
      },
    };
  }
  return { w: 0, asc: 0, desc: 0, draw() { } };
}

/* تخطيط فقرة في عرض محدد، من اليمين إلى اليسار مع الالتفاف بين الكلمات.
   يرجع { h, items } والعناصر بإحداثيات نسبية إلى أعلى يسار الفقرة: نصوص وخطوط ومسارات، وكل تعبير رياضي برقم مجموعة. */
export function layoutPara(src, { width, pt = 12, color = '13233F', bold = true, ar = true, lineGap = 1.12, align = 'right' } = {}) {
  const st = { color, bold, ar };
  const lines = [];
  for (const para of String(src ?? '').split('\n')) {
    // الوحدات: كلمات نصية، أو تعابير رياضية كاملة (التعبير لا ينقسم بين سطرين)
    const units = [];
    for (const n of parseMath(para)) {
      if (n.t === 'text') { for (const w of n.s.split(/(\s+)/)) if (w) units.push({ text: w, space: /^\s+$/.test(w) }); }
      else units.push({ node: n });
    }
    let line = [], lw = 0;
    const pushLine = () => { while (line.length && line[line.length - 1].space) line.pop(); lines.push(line); line = []; lw = 0; };
    for (const u of units) {
      if (u.space && !line.length) continue;
      const box = u.node ? nodeBox(u.node, pt, st) : nodeBox({ t: 'text', s: u.text }, pt, st);
      if (lw + box.w > width && line.length) pushLine();
      if (u.space && !line.length) continue;
      line.push({ ...u, box }); lw += box.w;
    }
    pushLine();
  }
  const items = []; let y = 0, gid = 0, maxW = 0;
  for (const L of lines) {
    const asc = Math.max(pt * PT * 0.95, ...L.map(u => u.box.asc)), desc = Math.max(pt * PT * 0.45, ...L.map(u => u.box.desc));
    const base = y + asc * lineGap;
    const total = L.reduce((a, u) => a + u.box.w, 0); maxW = Math.max(maxW, total);
    let r = align === 'center' ? (width + total) / 2 : width;
    // الكلمات المتتالية في سطر واحد تُدمج في مربع نص واحد
    let run = null;
    const flushRun = () => { if (run) { items.push({ k: 'text', x: run.x, y: base - pt * PT * 0.95, w: run.w + 0.03, h: pt * PT * 1.4, text: run.text, pt, color, bold }); run = null; } };
    for (const u of L) {
      r -= u.box.w;
      if (!u.node) { const t = ar ? arText(u.text) : u.text; run = run ? { x: r, w: run.w + u.box.w, text: run.text + t } : { x: r, w: u.box.w, text: t }; continue; }
      flushRun();
      const out = []; u.box.draw(r, base, out); gid++;
      for (const o of out) items.push({ ...o, group: gid });
    }
    flushRun();
    y = base + desc * lineGap;
  }
  return { h: y, w: maxW, items, lines: lines.length };
}

// يصغّر الخط حتى يتسع النص في الارتفاع المتاح (حتى ٩ نقاط كحد أدنى)
export function fitPara(src, { width, height, pt = 12, minPt = 9, ...o }) {
  for (let p = pt; p >= minPt; p -= 0.5) { const L = layoutPara(src, { width, pt: p, ...o }); if (L.h <= height) return { ...L, pt: p, overflow: false }; }
  const L = layoutPara(src, { width, pt: minPt, ...o });
  return { ...L, pt: minPt, overflow: L.h > height };
}
