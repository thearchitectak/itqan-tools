// نموذج الاختبار: الأقسام، والكمي واللفظي، وقراءة المفتاح، والتصحيح. بلا واجهة؛ يعمل في المتصفح وفي Node.

export const AR = ['أ', 'ب', 'ج', 'د', 'هـ'];
export const arNum = n => String(n).replace(/\d/g, d => '٠١٢٣٤٥٦٧٨٩'[d]);
const toLatin = s => String(s).replace(/[٠-٩]/g, d => '٠١٢٣٤٥٦٧٨٩'.indexOf(d)).replace(/[۰-۹]/g, d => '۰۱۲۳۴۵۶۷۸۹'.indexOf(d));

// اختبار مسار: ٥ أقسام × ٢٤ سؤالًا × ٤ اختيارات
export const MASAR = {
  id: 'masar', name: 'اختبار مسار (١٢٠ سؤالًا)', n: 120, opts: 4,
  sections: [[1, 24], [25, 48], [49, 72], [73, 96], [97, 120]],
  quant: '1-16, 25-32, 49-64, 73-80, 97-103',
};

// «1-16, 25-32» ← مجموعة أرقام
export function parseRanges(str, n = 1e9) {
  const out = new Set();
  for (const part of toLatin(str || '').split(/[,،;\s]+/)) {
    const m = part.match(/^(\d+)(?:\s*[-–—]\s*(\d+))?$/); if (!m) continue;
    const a = +m[1], b = m[2] ? +m[2] : a;
    for (let q = Math.min(a, b); q <= Math.max(a, b) && q <= n; q++) out.add(q);
  }
  return out;
}

// حرف الإجابة ← رقمها (٠ = أ). يقبل أ ب ج د هـ، وa b c d e، و1 2 3 4 5
export function letterIndex(ch) {
  const c = toLatin(String(ch || '').trim()).toLowerCase();
  if (!c) return -1;
  const ar = { 'أ': 0, 'ا': 0, 'إ': 0, 'آ': 0, 'ب': 1, 'ج': 2, 'د': 3, 'ه': 4, 'هـ': 4 };
  if (c in ar) return ar[c];
  if (/^[a-e]$/.test(c)) return c.charCodeAt(0) - 97;
  if (/^[1-5]$/.test(c)) return +c - 1;
  return -1;
}

/* نص المفتاح بنمط «رقم : حرف» (أو «رقم - حرف»، أو «رقم حرف»)، سطرًا سطرًا أو متتابعًا.
   وإن كان النص حروفًا متتابعة فقط (مثل «أبجد...») فهي إجابات الأسئلة بالترتيب. يرجع مصفوفة من n (‎-1 = لا إجابة). */
export function parseKey(text, n = 120) {
  const t = toLatin(text || '').replace(/[ـ]/g, '');
  const ans = new Array(n).fill(-1);
  const re = /(\d{1,3})\s*[-–—:.)\]،,=]?\s*\(?\s*([أاإآبجدهa-eA-E]|ه)(?![ء-ي])/g;
  let m, found = 0;
  while ((m = re.exec(t))) { const q = +m[1], a = letterIndex(m[2]); if (q >= 1 && q <= n && a >= 0) { ans[q - 1] = a; found++; } }
  // الإجابة رقمًا (١ = أ) بعد فاصل صريح: «7 : 3»
  const re2 = /(\d{1,3})\s*[:\-–—=]\s*([1-5])(?!\d)/g;
  while ((m = re2.exec(t))) { const q = +m[1], a = +m[2] - 1; if (q >= 1 && q <= n && ans[q - 1] < 0) { ans[q - 1] = a; found++; } }
  if (found || /\d/.test(t)) return ans;
  // حروف متتابعة بلا أرقام
  const seq = [...t.replace(/[^أاإآبجدهa-eA-E]/g, '')].map(letterIndex).filter(a => a >= 0);
  if (seq.length >= 3) seq.slice(0, n).forEach((a, i) => { ans[i] = a; });
  return ans;
}

export const sectionOf = (q, exam) => exam.sections.findIndex(([a, b]) => q >= a && q <= b);

/* التصحيح: ans و key مصفوفتان (‎-1 = لا إجابة، والسؤال الذي لا مفتاح له لا يُحتسب) */
export function grade(ans, key, exam = MASAR) {
  const quant = parseRanges(exam.quant, exam.n);
  const rows = exam.sections.map(([a, b], i) => ({ i, from: a, to: b, n: 0, ok: 0, wrong: 0, blank: 0, quantWrong: 0, verbalWrong: 0 }));
  const wrong = [], blank = [], wrongQuant = [], wrongVerbal = [];
  let total = 0, score = 0;
  for (let q = 1; q <= exam.n; q++) {
    const k = key[q - 1]; if (k == null || k < 0) continue;
    total++;
    const s = rows[sectionOf(q, exam)] || null, a = ans[q - 1];
    if (s) s.n++;
    if (a === k) { score++; if (s) s.ok++; continue; }
    const isQ = quant.has(q);
    if (a == null || a < 0) { blank.push(q); if (s) s.blank++; } else wrong.push(q);
    (isQ ? wrongQuant : wrongVerbal).push(q);
    if (s) { s.wrong++; isQ ? s.quantWrong++ : s.verbalWrong++; }
  }
  return { score, total, wrong, blank, wrongQuant, wrongVerbal, sections: rows, quant };
}

// عدد بعربية سليمة: سؤال واحد، سؤالان، ٣–١٠ أسئلة، ١١ سؤالًا فما فوق
export function countAr(n, one = 'سؤال', two = 'سؤالان', few = 'أسئلة', many = 'سؤالًا') {
  if (n === 0) return 'لا ' + few;
  if (n === 1) return one + ' واحد';
  if (n === 2) return two;
  const k = n % 100;
  if (k >= 3 && k <= 10) return arNum(n) + ' ' + few;
  return arNum(n) + ' ' + many;
}
