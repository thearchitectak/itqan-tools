import { STUDY_PROMPT } from '../../public/assets/js/study/prompt.js';
import { json, err, getConfig, clientIp } from '../_lib/core.js';
import { callAI, extractJson } from '../_lib/ai.js';
import { toolsAiStatus, markDown } from '../_lib/status.js';

// قراءة الصور بالذكاء الاصطناعي لأدوات الموقع.
// المهام محددة على الخادم (لا يُقبل نص تعليمات من المتصفح)، فلا يمكن استخدام الخدمة لأغراض أخرى.
// الصور لا تُحفظ: تُرسل إلى المزوّد ثم تُهمل.

const MAX_B64 = 4_500_000; // نحو 3.3 ميجابايت للصورة
const MIMES = ['image/jpeg', 'image/png', 'image/webp'];

const SYSTEM = `أنت نظام دقيق لقراءة صور المستندات العربية والإنجليزية.
- انقل ما تراه في الصورة بأمانة تامة، ولا تضف معلومات من عندك، ولا تصحح الأخطاء الواردة في الأصل.
- أعد الرد على هيئة كائن JSON صالح واحد فقط مطابق للبنية المطلوبة، دون أي نص قبله أو بعده، ودون علامات Markdown.`;

const AR = ['أ', 'ب', 'ج', 'د', 'هـ'], EN = ['A', 'B', 'C', 'D', 'E'];

const VIEW_AR = { front: 'أمامية', 'front-right': 'ركن أمامي يمين', 'front-left': 'ركن أمامي يسار', right: 'جانبية يمنى', left: 'جانبية يسرى', back: 'خلفية', 'back-right': 'ركن خلفي يمين', 'back-left': 'ركن خلفي يسار', aerial: 'علوية', detail: 'تفصيلة' };

const TASKS = {
  building: {
    maxTokens: 9000,
    multi: 6,
    valid: (p) => { const n = +p?.n; return n >= 1 && n <= 6 && (!p.views || (Array.isArray(p.views) && p.views.length <= 6)) && (!p.targets || (Array.isArray(p.targets) && p.targets.length <= 6 && p.targets.every(t => t === null || (Array.isArray(t) && t.length === 2 && t.every(v => Number.isFinite(+v) && +v >= 0 && +v <= 1000))))); },
    prompt: (p) => {
      const views = (p.views || []).map((v, i) => `الصورة ${i}: ${VIEW_AR[v] || 'غير محددة'}`).join('، ');
      const tg = (p.targets || []).map((t, i) => t ? `في الصورة ${i} المبنى المطلوب هو الذي يقع عليه الموضع [${Math.round(+t[0])}, ${Math.round(+t[1])}]` : null).filter(Boolean).join('، ');
      return `[BUILDING]\n${views ? 'زوايا الصور كما حددها المستخدم (قد تحتاج تصحيحًا): ' + views + '\n' : ''}${tg ? tg + '.\n' : ''}\n` + STUDY_PROMPT;
    },
  },
  omr: {
    maxTokens: 4000,
    valid: (p) => {
      const n = +p?.n, o = +p?.opts, r = +p?.rows, g = +p?.groups;
      return n >= 1 && n <= 300 && o >= 2 && o <= 5 && r >= 1 && r <= 100 && g >= 1 && g <= 12;
    },
    prompt: (p) => {
      const L = (p.rtl ? AR : EN).slice(0, +p.opts);
      return `[OMR]
الصورة ورقة إجابة اختيار من متعدد بنظام التظليل (Bubble sheet).
- عدد الأسئلة: ${+p.n}
- عدد الاختيارات لكل سؤال: ${+p.opts}، ورموزها بالترتيب: ${L.join('، ')}
- الأسئلة مرتبة في ${+p.groups} أعمدة، في كل عمود ${+p.rows} سؤالًا، والترقيم يتسلسل من أعلى إلى أسفل داخل العمود، ${p.rtl ? 'والعمود الأول هو الأيمن (ورقة عربية، والاختيار الأول «أ» هو الأقرب إلى رقم السؤال من جهة اليمين)' : 'والعمود الأول هو الأيسر (ورقة إنجليزية، والاختيار الأول A هو الأقرب إلى رقم السؤال من جهة اليسار)'}.

المطلوب لكل سؤال:
- رمز الدائرة المظللة.
- إذا شُطبت دائرة مظللة بعلامة X أو بخط وظُللت دائرة أخرى، فالإجابة هي الدائرة الأخرى غير المشطوبة.
- إذا لم تُظلل أي دائرة فاكتب "blank". وإذا ظُللت أكثر من دائرة دون شطب واضح فاكتب "multi".
- ضع "unsure": true إذا لم تكن متأكدًا من قراءة السؤال.
واقرأ كذلك اسم الطالب ورقمه إن كانا مكتوبين في الورقة، واتركهما فارغين إن لم يوجدا.

أعد JSON بهذه البنية تمامًا، وبعدد ${+p.n} عنصرًا في answers:
{"name": "", "id": "", "answers": [{"q": 1, "a": "${L[0]}", "unsure": false}]}`;
    },
  },
  // المصحح — الخدمة ١: إجابات الطالب بأي شكل (دوائر مرسومة باليد، أو قائمة «رقم – حرف» في دفتر، أو تظليل على الورقة الرسمية)
  answers: {
    maxTokens: 9000,
    multi: 4,
    valid: (p) => { const n = +p?.n, o = +p?.opts; return n >= 1 && n <= 300 && o >= 2 && o <= 5 && Array.isArray(p.sections) && p.sections.length >= 1 && p.sections.length <= 12 && p.sections.every(s => Array.isArray(s) && s.length === 2 && +s[0] >= 1 && +s[1] >= +s[0] && +s[1] <= 300); },
    prompt: (p) => {
      const L = AR.slice(0, +p.opts), secs = p.sections.map(([a, b], i) => `القسم ${i + 1}: الأسئلة ${+a}–${+b} (${+b - +a + 1} سؤالًا)`).join('\n');
      return `[ANSWERS]
الصور (صفحة أو أكثر) لإجابات طالب واحد في اختبار اختيار من متعدد. قد تكون بأي شكل: دوائر مرسومة باليد في أعمدة، أو قائمة «رقم السؤال – الإجابة» مكتوبة في دفتر، أو تظليل على ورقة الإجابة الرسمية. وقد تكون الصورة مائلة أو مصورة بزاوية.
- عدد الأسئلة: ${+p.n}، والاختيارات: ${L.join('، ')} (وقد يكتبها الطالب A B C D أو 1 2 3 4 بالترتيب نفسه).
- الأقسام:
${secs}
- في الورقة الرسمية العربية: الأقسام من اليمين إلى اليسار، وفي كل قسم عمود رقم السؤال على اليمين ثم ${L.join(' ثم ')} باتجاه اليسار.

قواعد القراءة (إلزامية):
١) الشطب: الدائرة أو الحرف الذي عليه علامة (×) أو خط شطب يُلغى، وتُعتمد الدائرة المظللة أو الحرف غير المشطوب في السؤال نفسه.
٢) الكتابة فوق حرف: إذا كُتب حرف فوق حرف آخر تُعتمد الكتابة الأخيرة الواضحة.
٣) العدّ: في الدوائر المرسومة باليد عُدّ الدوائر في كل عمود عدًّا من أعلى إلى أسفل، ولا تعتمد على المحاذاة الأفقية مع الأعمدة الأخرى لأن الرسم اليدوي مائل. يجب أن يكون في كل عمود عدد أسئلة قسمه.
٤) صفوف زائدة أو ناقصة: إذا وجدت في قسم صفوفًا أكثر أو أقل من عدد أسئلته، أو صفًّا فارغًا يليه صف زائد مظلل في آخر القسم، فلا تصحح ذلك بنفسك: أعد قراءة كل صفوف ذلك القسم كما هي بالترتيب في rows، واذكر الحالة في doubts. (مثال: ٢٥ صفًّا، والصف ١٢ فارغ، والصف الأخير الزائد مظلل؛ وهذا يرجّح أن الطالب أزاح إجاباته صفًّا).
٥) التظليل المزدوج: تظليلان أو حرفان في سؤال واحد دون شطب يُعدّان مشكوكًا فيهما: ضع null واذكره في doubts.
٦) السؤال الذي لم يُجب عنه: null.
٧) اقرأ اسم الطالب إن كان مكتوبًا.

أعد JSON بهذه البنية تمامًا (المفاتيح أرقام الأسئلة، والقيمة حرف من ${L.join(' ')} أو null):
{"name": "", "answers": {"1": "${L[0]}", "2": null}, "doubts": [{"q": 12, "reason": "تظليل مزدوج"}], "sections": [{"section": 1, "rows": ["${L[0]}", null]}]}
ضع في sections فقط الأقسام التي فيها صفوف زائدة أو ناقصة، وفي rows قراءة كل صفوفها بالترتيب من أعلى.`;
    },
  },
  // المصحح — الخدمة ٢: استخراج الأسئلة من صفحة الاختبار وكتابة شرح مختصر والتحقق من المفتاح
  extract: {
    maxTokens: 12000,
    multi: 2,
    valid: (p) => (!p.key || (typeof p.key === 'string' && p.key.length <= 2000)) && (!p.quant || (typeof p.quant === 'string' && p.quant.length <= 200)),
    prompt: (p) => `[EXTRACT]
الصورة صفحة (أو صفحتان) من ملف أسئلة اختبار قدرات (كمي ولفظي) بالعربية. لا تعتمد على أي نص مستخرج؛ اقرأ من الصورة.
${p.key ? 'مفتاح الإجابات المعتمد (رقم: حرف): ' + p.key + '\n' : ''}${p.quant ? 'أسئلة الكمي: ' + p.quant + '، والباقي لفظي.\n' : ''}
لكل سؤال في الصفحة:
- q: رقم السؤال كما هو مطبوع. text: نص السؤال كاملًا. options: الخيارات الأربعة بالترتيب أ ب ج د (نصها فقط دون الحرف).
- section: "quant" أو "verbal". type: نوع واحد فقط — للكمي: حساب، جبر، هندسة، تفسير بيانات، مقارنة. وللفظي: تناظر، ارتباط واختلاف، مفردة شاذة، إكمال جمل، خطأ سياقي، استيعاب المقروء.
- figure: إن كان في السؤال رسم أو جدول أو شكل فمستطيله بإحداثيات نسبية من 0 إلى 1 [x, y, w, h] من أعلى يسار الصورة الأولى، وإلا null.
- comparison: لأسئلة المقارنة {"a": "القيمة الأولى", "b": "القيمة الثانية"}، وإلا null.
- passage: لأسئلة استيعاب المقروء معرّف النص (مثل "p1")، وأعد النص نفسه مرة واحدة في passages.
- answer: الحرف الصحيح الذي تتوصل إليه بالحل. explain: شرح مختصر بطريقة ذكية وسريعة في سطرين إلى أربعة. tip: سطر «تنبيه» يشرح الفخ الشائع.
- check: حل السؤال وتحقق من الحل حسابيًا وقارنه بالمفتاح: "ok" إن طابق، و"key" إن خالف حلُّك المفتاح أو لم يكن بين الخيارات ناتج صحيح أو احتمل السؤال إجابتين، و"none" إن لم يوجد مفتاح. وفي note سبب «مراجعة المفتاح» باختصار.
اكتب الرياضيات بهذه الصيغة فقط: الكسر \\frac{البسط}{المقام}، والأس س^{2}، والجذر \\sqrt{س}، والجذر النوني \\sqrt[3]{س}. واكتب الأعداد بالأرقام العادية (0-9)، والسالب بالرمز −. ولا تضع مربعات أو عناصر نائبة.
أعد JSON بهذه البنية تمامًا:
{"passages": [{"id": "p1", "text": ""}], "questions": [{"q": 1, "text": "", "options": ["", "", "", ""], "section": "quant", "type": "جبر", "figure": null, "comparison": null, "passage": null, "answer": "أ", "explain": "", "tip": "", "check": "ok", "note": ""}]}`,
  },
  // المصحح — الخدمة ٣: مواضع الأسئلة وحلولها في صفحة من اختبار محلول
  solvedmap: {
    maxTokens: 4000,
    valid: () => true,
    prompt: () => `[SOLVED]
الصورة صفحة من اختبار محلول بالشرح. حدد في الصفحة مستطيل كل سؤال (نصه وخياراته ورسومه) ومستطيل كل حل وشرح، واربط كل منهما برقم سؤاله.
- الإحداثيات نسبية من 0 إلى 1: [x, y, w, h] من أعلى يسار الصفحة، وتشمل المحتوى كاملًا دون قصّ.
- kind: "question" للسؤال، و"solution" للحل والشرح. وإن جاء الحل في صفحة أخرى فاذكر ما في هذه الصفحة فقط.
أعد JSON بهذه البنية تمامًا:
{"items": [{"q": 1, "kind": "question", "box": [0.05, 0.1, 0.9, 0.2]}]}`,
  },
  ocr: {
    maxTokens: 8000,
    valid: () => true,
    prompt: () => `[OCR]
الصورة صفحة من مستند. استخرج نصها كاملًا بترتيب القراءة الصحيح، مع الحفاظ على بنيته:
- العناوين نوعها "heading"، والفقرات "paragraph"، والقوائم "list" مع بنودها في items، والجداول "table" مع صفوفها في rows (كل صف مصفوفة خلايا).
- حدد rtl بقيمة true إذا كانت لغة الصفحة الغالبة عربية.
- تجاهل الأختام والزخارف، واكتب [غير مقروء] مكان أي كلمة لا يمكن قراءتها.
أعد JSON بهذه البنية:
{"rtl": true, "blocks": [{"type": "heading", "text": ""}, {"type": "paragraph", "text": ""}, {"type": "list", "items": [""]}, {"type": "table", "rows": [["", ""]]}]}`,
  },
  shot: {
    maxTokens: 5000,
    valid: () => true,
    prompt: () => `[SHOT]
الصورة لقطة إظهار معماري (ريندر أو صورة فوتوغرافية) لمشروع داخلي أو خارجي. حلّلها بعين مهندس إظهار محترف:
١) نوع اللقطة: "interior" أو "exterior"، ووقتها: "day" أو "sunset" أو "night" أو "overcast"، ووصف قصير لطبيعة الإضاءة فيها.
٢) الخامات الظاهرة على الأسطح الرئيسية (من 3 إلى 12 خامة)، ولكل خامة:
- name_ar: اسم الخامة بالعربية الفصحى (مثل: رخام كرارا أبيض مصقول).
- where_ar: موضعها في اللقطة (مثل: الأرضية، الحائط الخلفي، الكنبة).
- category: واحدة فقط من: wood, floor_wood, marble, stone, concrete, plaster, paint, brick, tiles, ceramic, terrazzo, metal, fabric, leather, carpet, wallpaper, glass, plastic, asphalt, ground, grass, gravel, sand, roofing, other.
- keywords: من 3 إلى 6 كلمات إنجليزية للبحث في مكتبات الخامات (مثل: white marble polished veined).
- color: اللون الغالب بالإنجليزية، finish: "matte" أو "satin" أو "glossy"، metal: true أو false.
- tile_m: الطول التقريبي بالمتر لوحدة النقشة المتكررة إن أمكن تقديره (مثل حجم البلاطة أو عرض لوح الخشب)، وإلا null.
- box: مستطيل داخل مساحة واضحة من هذه الخامة نفسها فقط (دون حواف أو ظلال أو عناصر أخرى)، بإحداثيات نسبية من 0 إلى 1: [x, y, w, h] من أعلى يسار الصورة.
٣) hdri_keywords: كلمات إنجليزية تصف خريطة HDRI مناسبة لإضاءة اللقطة (مثل: clear sky midday, sunset warm, overcast soft, indoor studio).
أعد JSON بهذه البنية تمامًا:
{"shot": {"type": "interior", "time": "day", "lighting_ar": "", "hdri_keywords": [""]}, "materials": [{"name_ar": "", "where_ar": "", "category": "marble", "keywords": [""], "color": "", "finish": "glossy", "metal": false, "tile_m": null, "box": [0.1, 0.7, 0.2, 0.1]}]}`,
  },
  mat: {
    maxTokens: 1500,
    valid: () => true,
    prompt: () => `[MAT]
الصورة جزء مقصوص من لقطة إظهار معماري، ويظهر فيه سطح خامة واحدة اختارها المستخدم (قد يظهر حولها قليل من عناصر أخرى؛ ركّز على الخامة التي تغطي معظم الصورة).
صف هذه الخامة بدقة بعين مهندس إظهار محترف، لغرض البحث عن أقرب خامة لها في مكتبات خامات PBR مثل Poly Haven و ambientCG:
- name_ar: اسم الخامة بالعربية الفصحى بدقة (مثل: قماش بوكليه رمادي فاتح، خشب جوز بقشرة عرضية، رخام نيرو ماركينا).
- category: واحدة فقط من: wood, floor_wood, marble, stone, concrete, plaster, paint, brick, tiles, ceramic, terrazzo, metal, fabric, leather, carpet, wallpaper, glass, plastic, asphalt, ground, grass, gravel, sand, roofing, other.
- keywords: من 4 إلى 8 كلمات إنجليزية مرتبة من الأهم، تصف المادة ونوعها الدقيق ولونها ونقشتها وتشطيبها كما تُسمّى في مكتبات الخامات (مثل: walnut wood veneer dark grain).
- alt_keywords: من 2 إلى 4 كلمات إنجليزية بديلة أعم، للبحث إن لم توجد الخامة الدقيقة.
- color: اللون الغالب بالإنجليزية، finish: "matte" أو "satin" أو "glossy"، metal: true أو false.
- pattern_ar: وصف قصير للنقشة أو الملمس بالعربية.
أعد JSON بهذه البنية تمامًا:
{"name_ar": "", "category": "fabric", "keywords": [""], "alt_keywords": [""], "color": "", "finish": "matte", "metal": false, "pattern_ar": ""}`,
  },
  table: {
    maxTokens: 8000,
    valid: () => true,
    prompt: () => `[TABLE]
الصورة صفحة من مستند. استخرج جميع الجداول الموجودة فيها بدقة:
- كل جدول مصفوفة صفوف، وكل صف مصفوفة خلايا نصية بالترتيب الظاهر في الجدول (من اليمين في الجداول العربية).
- الصف الأول هو رأس الجدول إن وجد. الخلايا المدمجة تُكرر قيمتها أو تُترك فارغة.
- الأرقام تُنقل كما هي بأرقام إنجليزية دون فواصل الآلاف.
- إذا لم توجد جداول فأعد البيانات النصية المرتبة في أعمدة واضحة جدولًا واحدًا، وإلا فأعد قائمة فارغة.
أعد JSON بهذه البنية:
{"tables": [{"title": "", "rows": [["", ""]]}]}`,
  },
};

// توحيد نتيجة المصحح: تحويل الرموز إلى أرقام الاختيارات (0 = أ / A، و-1 = فارغ أو غير صالح)
function normOmr(data, p) {
  const L = (p.rtl ? AR : EN).slice(0, +p.opts), alt = (p.rtl ? EN : AR).slice(0, +p.opts);
  const ans = Array.from({ length: +p.n }, () => ({ a: -1, unsure: true, multi: false }));
  for (const x of Array.isArray(data?.answers) ? data.answers : []) {
    const q = +x?.q; if (!(q >= 1 && q <= +p.n)) continue;
    const v = String(x?.a ?? '').trim().replace('ه', 'هـ').replace(/^هـ+$/, 'هـ');
    let a = L.indexOf(v); if (a < 0) a = alt.indexOf(v.toUpperCase()); if (a < 0 && /^\d$/.test(v) && +v >= 1 && +v <= +p.opts) a = +v - 1;
    ans[q - 1] = { a, unsure: !!x?.unsure || v === 'multi', multi: v === 'multi' };
  }
  return { name: String(data?.name || '').slice(0, 80), id: String(data?.id || '').slice(0, 40), answers: ans };
}

export async function onRequestGet({ env }) {
  const cfg = await getConfig(env);
  const status = await toolsAiStatus(env, cfg);
  return json({ status, enabled: cfg.aiTools?.enabled !== false });
}

export async function onRequestPost({ request, env }) {
  const cfg = await getConfig(env), A = cfg.aiTools || {};
  if (A.enabled === false) return err('الذكاء الاصطناعي في الأدوات متوقف حاليًا.', 403);
  let body; try { body = await request.json(); } catch { return err('بيانات غير صالحة.'); }
  const task = TASKS[body?.task];
  if (!task) return err('مهمة غير معروفة.');
  const params = body.params || {};
  if (!task.valid(params)) return err('إعدادات المهمة غير صالحة.');
  const img = body.image;
  if (!img || !MIMES.includes(img.mime) || typeof img.data !== 'string' || !img.data.length) return err('لم تُرسل الصورة.');
  if (img.data.length > MAX_B64) return err('حجم الصورة كبير جدًا.', 413);
  // مهام تقرأ عدة صور معًا (زوايا المبنى الواحد)
  let imgs = [{ mime: img.mime, data: img.data }];
  if (task.multi && Array.isArray(body.images) && body.images.length) {
    if (body.images.length > task.multi) return err('عدد الصور أكبر من المسموح.');
    imgs = [];
    for (const im of body.images) {
      if (!im || !MIMES.includes(im.mime) || typeof im.data !== 'string' || !im.data.length) return err('صورة غير صالحة.');
      if (im.data.length > MAX_B64) return err('حجم الصورة كبير جدًا.', 413);
      imgs.push({ mime: im.mime, data: im.data });
    }
  }

  // حد الاستخدام اليومي لكل مستخدم (بعدد الصور)
  const ip = clientIp(request), limit = Number(A.dailyImagesPerIp) || 0;
  let rlKey = null, used = 0;
  if (env.ITQAN_KV && limit > 0) {
    rlKey = `rlv:${new Date().toISOString().slice(0, 10)}:${ip}`;
    used = Number(await env.ITQAN_KV.get(rlKey)) || 0;
    if (used >= limit) return json({ error: `وصلت إلى الحد اليومي للقراءة بالذكاء الاصطناعي (${limit} صورة). أكمل بالمعالجة على جهازك، أو عُد غدًا.`, limit: true }, 429);
  }

  const want = body.provider === 'anthropic' ? 'anthropic' : 'gemini';
  const status = await toolsAiStatus(env, cfg, { probeNow: false });
  const order = [want]; if (A.autoFallback !== false) order.push(want === 'anthropic' ? 'gemini' : 'anthropic');
  const cands = order.filter(p => status[p]?.available);
  if (!cands.length) return json({ error: 'الذكاء الاصطناعي غير متاح حاليًا. استخدم المعالجة على جهازك.', unavailable: true, status }, 503);

  let res = null, prov = null, lastErr = null;
  for (const p of cands) {
    try {
      res = await callAI(env, { provider: p, model: A.providers?.[p]?.model || '', system: SYSTEM, prompt: task.prompt(params), maxTokens: task.maxTokens, images: imgs, temperature: 0 });
      prov = p; break;
    } catch (e) {
      lastErr = e;
      if (['credit', 'quota', 'auth', 'nokey'].includes(e.code)) { await markDown(env, p, e.code); continue; }
      if (e.code === 'busy') continue;
      break;
    }
  }
  if (!res) return json({ error: 'تعذّرت القراءة بالذكاء الاصطناعي: ' + (lastErr?.message || 'خطأ غير معروف'), unavailable: ['credit', 'quota', 'auth', 'nokey'].includes(lastErr?.code) }, 502);

  let data;
  try { data = extractJson(res.text); } catch (e) { return err('تعذّر فهم رد الذكاء الاصطناعي، فأعد المحاولة.', 502); }
  if (body.task === 'omr') data = normOmr(data, params);
  if (rlKey) { try { await env.ITQAN_KV.put(rlKey, String(used + imgs.length), { expirationTtl: 90000 }); } catch { } }
  if (env.ITQAN_KV) { try { const k = 'usage:vision', u = (await env.ITQAN_KV.get(k, 'json')) || {}; u[body.task] = (u[body.task] || 0) + 1; u.last = new Date().toISOString(); await env.ITQAN_KV.put(k, JSON.stringify(u)); } catch { } }
  return json({ data, provider: prov, fallback: prov !== want ? { from: want, to: prov } : null, remaining: limit > 0 ? Math.max(0, limit - used - 1) : null });
}
