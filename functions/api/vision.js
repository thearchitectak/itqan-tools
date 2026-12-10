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
    valid: (p) => { const n = +p?.n; return n >= 1 && n <= 6 && (!p.views || (Array.isArray(p.views) && p.views.length <= 6)); },
    prompt: (p) => {
      const views = (p.views || []).map((v, i) => `الصورة ${i}: ${VIEW_AR[v] || 'غير محددة'}`).join('، ');
      return `[BUILDING]
الصور (${+p.n}) لمبنى واحد من زوايا مختلفة${views ? ' (' + views + ')' : ''}. حلّله بعين معماري خبير في الكتل، لإعادة بنائه بالمقاسات الحقيقية.
الإحداثيات المطلوبة في الصور: كل نقطة [x, y] من 0 إلى 1000 (x من يسار الصورة، y من أعلاها)، بدقة.

اتفاقيات:
- الواجهة الأمامية (front) هي واجهة المدخل الرئيسي. محاور المبنى: x على طول الواجهة الأمامية نحو اليمين لمن يقف أمامها، y نحو العمق (بعيدًا عن الواجهة الأمامية)، z لأعلى. بالمتر.
- فكّك المبنى إلى أقل عدد من الكتل البسيطة التي تعيد تكوينه بدقة: block (كتلة متعامدة بأي مسقط مستطيل)، cylinder، dome، cone، pyramid، vault. الكتلة الرئيسية (main) تقف على الأرض وفيها المدخل. الكتلة فوق كتلة أخرى تأخذ on = معرّف الكتلة التي تحتها (وكذلك القبة فوق سقف، والمخروط فوق مئذنة).
- لكل كتلة: معرّف قصير id، واسم عربي، ونوعها، وسقفها roof (flat | terrace | green | gable | hip | shed | pyramid | dome | vault) وميله pitch بالدرجات إن كان مائلًا، وعدد أدوارها floors، ونوع واجهتها facade (1 نوافذ منفصلة، 2 شرائط أفقية، 3 حائط ستائري زجاجي، 4 فتحات رأسية ضيقة، 5 شطرنجية، 6 عشوائية، 7 مصمتة، 8 نوافذ مقوسة، 9 زجاج من الأرض للسقف، 10 نوافذ فرنسية طويلة)، وعدد الفتحات (النوافذ أو الفتحات الإنشائية) على طول واجهتها الأمامية في الدور المتكرر bays، وعرض النافذة نسبةً إلى عرض الفتحة winw (٪)، وتقدير أبعادها w (على x) و d (على y) و h وr لنصف القطر، وموقع مركزها cx, cy بالنسبة لمركز الكتلة الرئيسية، وz0 ارتفاع بدايتها. قدّر المقاسات من عدد الأدوار وارتفاعاتها المعتادة ومقاسات الأبواب والدرج والسيارات والناس.
- في كل صورة، وفي كل كتلة ظاهرة من نوع block أو cylinder: الحواف الرأسية الظاهرة لأركانها مرتبة من يسار الصورة إلى يمينها، كل حافة بنقطتين: b أسفلها (على الأرض أو على الكتلة التي تحتها) و t أعلاها (عند خط السقف، دون الدروة أو الزخارف). الركن المحجوب: ضع امتداده المتوقع. وأسماء الأوجه faces بين كل حافتين متتاليتين (front | right | back | left)، ويمين المبنى هو يمين من يقف أمام واجهته الأمامية. للأسطوانة: حافتا محيطها الظاهرتان يسارًا ويمينًا دون faces.
- للقبة والمخروط والهرم: pts ثلاث نقاط: طرف القاعدة الأيسر، والأيمن، والقمة.
- view لكل صورة: front | front-right | front-left | right | left | back | back-right | back-left | aerial | detail.
- known_guess: أفضل تقدير لمقاس واحد على الأقل يحدد المقياس (غالبًا ارتفاع الكتلة الرئيسية حتى سطحها) مع سببه.
- settings: إعدادات ITQ Building التي تظهر من الصور فقط، من هذه وحدها: bGround (1 واجهة زجاجية تجارية، 2 مثل الأدوار العليا، 3 رواق أعمدة، 4 رواق مقوس، 5 أعمدة حرة، 6 مصمت، 8 نوافذ فرنسية)، bEnt (1 باب ومظلة، 2 غائر، 3 بوابة بارتفاع دورين، 4 رواق أعمدة، 5 بلا مدخل)، bBalcony (1 بلا، 2 لكل فتحة، 3 مستمرة)، bWinW (عرض النوافذ ٪ من الفتحة 20..90)، bParapet (ارتفاع الدروة م).
- requests: ما ينقص للوصول لتطابق كامل (صورة من زاوية بعينها، صورة قريبة لتفصيلة، مقاس معروف) مع السبب.

أعد JSON بهذه البنية تمامًا:
{"style": "Modern|Classic|Islamic / Arabic|Mediterranean|Roman|Pharaonic (Ancient Egyptian)|Brutalist|High-tech|Neo-futurist|Japanese|East Asian (Thai / Chinese)|Tropical|Scandinavian", "sub": "", "type": "General|Villa|Residential block|Office tower|Commercial|Hotel|Mosque|Church|Temple|University|Hospital|School|Museum|Library|Theatre / cultural centre|Government building|Mall|Station|Sports centre|Restaurant / cafe|Bank|Warehouse",
 "parts": [{"id": "A", "name": "", "kind": "block", "main": true, "on": null, "roof": "flat", "pitch": 0, "floors": 2, "facade": 1, "bays": 0, "winw": 0, "w": 0, "d": 0, "h": 0, "r": 0, "cx": 0, "cy": 0, "z0": 0}],
 "photos": [{"index": 0, "view": "front-right", "marks": [{"part": "A", "edges": [{"b": [0, 0], "t": [0, 0]}], "faces": ["front"], "pts": []}]}],
 "known_guess": [{"part": "A", "what": "h", "value": 0, "why": ""}],
 "settings": {}, "requests": [{"what": "", "why": ""}], "notes": ""}`;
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
