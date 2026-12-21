// تكلفة تقريبية قبل تشغيل الذكاء الاصطناعي (تقديرية، وتختلف بحسب النموذج المضبوط في لوحة التحكم)
import { arNum } from './exam.js';

// دولار تقريبي لكل صورة مع Claude (Sonnet)، حسب حجم الرد المتوقع
const PER = { answers: 0.03, extract: 0.07, solvedmap: 0.015 };
const fmt = (v) => arNum(v.toFixed(v < 0.1 ? 3 : 2)).replace('.', '٫');

export function estimate(task, count, provider) {
  if (provider === 'gemini') return `التكلفة: مجانية ضمن الحصة اليومية لـ Gemini، وتُحسب ${arNum(count)} من حدك اليومي.`;
  const v = (PER[task] || 0.03) * count;
  return `التكلفة التقريبية: نحو ${fmt(v)} دولار (${arNum(count)} × ${fmt(PER[task] || 0.03)})، وتُحسب ${arNum(count)} من حدك اليومي.`;
}
