// الإعدادات الافتراضية للموقع — مصدر واحد تستخدمه الواجهة ولوحة التحكم ودوال الخادم.
// أي قيمة تُحفظ من لوحة التحكم تُدمج فوق هذه القيم.

export const CATEGORIES = [
  { id: 'organize', title: 'تنظيم ملفات PDF' },
  { id: 'convert', title: 'التحويل من PDF وإليه' },
  { id: 'edit', title: 'تحرير ملفات PDF' },
  { id: 'codes', title: 'الباركود ورموز QR' },
  { id: 'exams', title: 'الاختبارات والتصحيح' },
  { id: 'skills', title: 'مهارات الحاسب' },
  { id: 'civil', title: 'الحاسبات الإنشائية والكميات' },
  { id: 'arch', title: 'أدوات المعماري' },
  { id: 'render', title: 'استوديو الريندر (Corona و V-Ray)' },
  { id: 'survey', title: 'المساحة والمخططات' },
  { id: 'revit', title: 'أدوات Revit' },
  { id: 'photoshop', title: 'أدوات Photoshop والتصميم' },
  { id: 'business', title: 'الأعمال والذكاء الاصطناعي' },
  { id: 'custom', title: 'خدمات إضافية' },
];

// الأدوات المدمجة في الموقع (الكود الخاص بكل أداة موجود في ملفات الواجهة)
// المجموعات الكبرى في الصفحة الرئيسية؛ تنسدل تحت كل مجموعة أقسامها وأدواتها.
// أي قسم لا يرد هنا يظهر تحت «خدمات إضافية».
export const GROUPS = [
  { id: 'general', title: 'الأدوات العامة', icon: 'layers', color: '#e5322d', desc: 'تنظيم ملفات PDF وتحويلها وتحريرها، وإنشاء رموز QR والباركود.', cats: ['organize', 'convert', 'edit', 'codes'] },
  { id: 'edu', title: 'الأدوات التعليمية', icon: 'graduation-cap', color: '#2456a6', desc: 'أدوات المعلم: تصحيح الاختبارات ورصد الدرجات، ومهارات الحاسب مثل الكتابة باللمس.', cats: ['exams', 'skills'] },
  { id: 'eng', title: 'الأدوات الهندسية', icon: 'hard-hat', color: '#b45309', desc: 'حاسبات إنشائية وكميات، وأدوات المعماري واستوديو الريندر، والمساحة والمخططات، وأدوات Revit و Photoshop، مع اختيار الكود.', cats: ['civil', 'arch', 'render', 'revit', 'photoshop', 'survey'] },
  { id: 'business', title: 'الأعمال والمشاريع', icon: 'briefcase', color: '#c2255c', desc: 'دراسات الجدوى والتخطيط المالي للمشروعات، وإرسال الرسائل الجماعية عبر واتساب.', cats: ['business'] },
  { id: 'more', title: 'خدمات إضافية', icon: 'sparkles', color: '#495057', desc: 'خدمات وروابط مختارة.', cats: ['custom'] },
];
// المجموعات والأقسام بعد تطبيق تعديلات المالك من لوحة التحكم
export function getGroups(cfg) {
  const list = Array.isArray(cfg?.groups) && cfg.groups.length ? cfg.groups : GROUPS;
  const out = list.filter(g => g && g.id && g.enabled !== false).map(g => ({ ...g, cats: Array.isArray(g.cats) ? [...g.cats] : [] }));
  // الأقسام الجديدة في الموقع تُضاف تلقائيًا إلى مجموعتها الافتراضية إن لم تكن موجودة في المجموعات المحفوظة
  const used = new Set(list.flatMap(g => Array.isArray(g?.cats) ? g.cats : []));
  for (const dg of GROUPS) for (const c of dg.cats) if (!used.has(c)) out.find(g => g.id === dg.id)?.cats.push(c);
  return out;
}
export function getCategories(cfg) {
  const out = CATEGORIES.map(c => ({ ...c }));
  for (const c of (Array.isArray(cfg?.categories) ? cfg.categories : [])) {
    if (!c || !c.id) continue;
    const ex = out.find(x => x.id === c.id);
    if (ex) Object.assign(ex, c); else out.push({ ...c, custom: true });
  }
  return out;
}
export const groupOf = (cat, groups = GROUPS) => (groups.find(g => g.cats.includes(cat)) || groups.find(g => g.id === 'more') || groups[groups.length - 1] || { id: 'more' }).id;

export const BUILTIN_TOOLS = [
  { id: 'merge', category: 'organize', icon: 'combine', color: '#e5322d', title: 'دمج ملفات PDF', desc: 'اجمع عدة ملفات PDF في ملف واحد بالترتيب الذي تختاره.' },
  { id: 'split', category: 'organize', icon: 'scissors', color: '#e5322d', title: 'تقسيم ملف PDF', desc: 'افصل صفحات الملف إلى ملفات مستقلة، أو قسّمه حسب نطاقات تحددها.' },
  { id: 'remove-pages', category: 'organize', icon: 'file-minus', color: '#e5322d', title: 'حذف صفحات', desc: 'احذف الصفحات التي لا تحتاج إليها من ملف PDF.' },
  { id: 'extract-pages', category: 'organize', icon: 'file-output', color: '#e5322d', title: 'استخراج صفحات', desc: 'استخرج صفحات محددة من الملف في ملف PDF جديد.' },
  { id: 'organize', category: 'organize', icon: 'layout-grid', color: '#e5322d', title: 'ترتيب صفحات PDF', desc: 'أعد ترتيب الصفحات بالسحب والإفلات، أو احذف منها ما تشاء.' },
  { id: 'compress', category: 'organize', icon: 'minimize-2', color: '#2f9e44', title: 'ضغط ملف PDF', desc: 'قلّل حجم الملف مع الحفاظ على أفضل جودة ممكنة.' },

  { id: 'img-to-pdf', category: 'convert', icon: 'image', color: '#f59f00', title: 'تحويل الصور إلى PDF', desc: 'حوّل صور JPG و PNG و WEBP إلى ملف PDF واحد.' },
  { id: 'pdf-to-img', category: 'convert', icon: 'images', color: '#f59f00', title: 'تحويل PDF إلى صور', desc: 'حوّل كل صفحة من صفحات الملف إلى صورة عالية الجودة.' },
  { id: 'word-to-pdf', category: 'convert', icon: 'file-text', color: '#1c7ed6', title: 'تحويل وورد إلى PDF', desc: 'حوّل مستندات Word ‏(DOCX) إلى ملفات PDF.' },
  { id: 'pdf-to-word', category: 'convert', icon: 'file-type', color: '#1c7ed6', title: 'تحويل PDF إلى وورد', desc: 'حوّل ملف PDF إلى مستند Word قابل للتحرير.' },
  { id: 'excel-to-pdf', category: 'convert', icon: 'sheet', color: '#2b8a3e', title: 'تحويل إكسل إلى PDF', desc: 'حوّل جداول Excel إلى ملف PDF منسّق.' },
  { id: 'pdf-to-excel', category: 'convert', icon: 'sheet', color: '#2b8a3e', title: 'تحويل PDF إلى إكسل', desc: 'استخرج النصوص والجداول من ملف PDF إلى ملف Excel.' },

  { id: 'rotate', category: 'edit', icon: 'rotate-cw', color: '#7048e8', title: 'تدوير صفحات PDF', desc: 'دوّر جميع الصفحات أو صفحات بعينها بالزاوية التي تريدها.' },
  { id: 'watermark', category: 'edit', icon: 'stamp', color: '#7048e8', title: 'إضافة علامة مائية', desc: 'أضف نصًا أو صورة علامةً مائية على صفحات الملف.' },
  { id: 'page-numbers', category: 'edit', icon: 'list-ordered', color: '#7048e8', title: 'ترقيم صفحات PDF', desc: 'أضف أرقام الصفحات بالموضع والتنسيق اللذين تفضلهما.' },
  { id: 'remove-watermark', category: 'edit', icon: 'eraser', color: '#7048e8', badge: 'جديد', title: 'إزالة العلامة المائية والعناصر المكررة', desc: 'احذف العلامات المائية والأختام والشعارات والنصوص المكررة من كل صفحات PDF، أو غطِّ منطقة ثابتة، أو نظّف الصفحات الممسوحة ضوئيًا بالتفتيح أو بالذكاء الاصطناعي.' },
  { id: 'sign', category: 'edit', icon: 'pen-tool', color: '#7048e8', title: 'توقيع ملف PDF', desc: 'ارسم توقيعك أو ارفع صورته وضعه على الصفحات المطلوبة.' },

  { id: 'qr', category: 'codes', icon: 'qr-code', color: '#0f766e', title: 'مولّد رمز QR الدائم', desc: 'أنشئ رموز QR ثابتة تعمل مدى الحياة مجانًا، دون اشتراك ودون انتهاء صلاحية.' },
  { id: 'barcode', category: 'codes', icon: 'barcode', color: '#0f766e', title: 'مولّد الباركود الخطي', desc: 'أنشئ باركود المنتجات (EAN و UPC و Code 128 وغيرها) بصيغ PNG و SVG.' },

  { id: 'omr', category: 'exams', icon: 'clipboard-check', color: '#2456a6', badge: 'جديد', title: 'مصحح ورق التظليل', desc: 'صحّح أوراق الإجابة المظللة من صورها أو ملفات PDF، وأنشئ ورقة التظليل الرسمية من إجابات الطالب أيًّا كان شكلها، واستخرج الدرجة والأخطاء حسب القسم والكمي واللفظي إلى Excel وPDF وPowerPoint.' },
  { id: 'typing', category: 'skills', icon: 'keyboard', color: '#2456a6', badge: 'جديد', title: 'تعلّم الكتابة باللمس', desc: 'تعلّم الكتابة على لوحة المفاتيح دون النظر إليها بالعربية والإنجليزية: دروس متدرجة توضح الإصبع الصحيح لكل حرف، وتحدي كتابة الجمل بسرعات محددة في وقت محدد، واختبار سرعة، ولعبة الكلمات المتساقطة، وإحصائيات بأضعف الحروف، وشهادة إتمام.' },

  { id: 'loads', category: 'civil', icon: 'weight', color: '#b45309', title: 'حساب الأحمال', desc: 'احسب الأحمال الميتة والحية وحمل الحوائط، وتركيبات الأحمال المصعّدة حسب الكود، وحمل المبنى الكلي.' },
  { id: 'col-layout', category: 'civil', icon: 'grid-3x3', color: '#b45309', badge: 'جديد', title: 'توزيع الأعمدة على اللوحة المعمارية', desc: 'ارفع اللوحة صورةً أو PDF أو DXF، ليقترح الموقع مواضع الأعمدة ويصممها مع القواعد، ثم صدّرها إلى AutoCAD و Revit.' },
  { id: 'col-design', category: 'civil', icon: 'columns-3', color: '#b45309', title: 'تصميم الأعمدة', desc: 'احسب أبعاد العمود وعدد أسياخ الحديد وقطرها والكانات وخلطة الخرسانة، مع قطاع توضيحي.' },
  { id: 'footings', category: 'civil', icon: 'square-dashed-bottom', color: '#b45309', title: 'تصميم القواعد المنفصلة', desc: 'احسب أبعاد القاعدة وسماكتها وتسليحها، وتحقّق من الثقب والقص، مع مسقط وقطاع توضيحيين.' },
  { id: 'rebar', category: 'civil', icon: 'construction', color: '#b45309', title: 'حاسبة حديد التسليح', desc: 'احسب أوزان الحديد وعدد الأسياخ بالأقطار المتداولة، مع طول التراكب ونسبة الهالك والتكلفة.' },
  { id: 'concrete', category: 'civil', icon: 'cuboid', color: '#b45309', title: 'حاسبة الخرسانة والمواد', desc: 'احسب حجم الخرسانة للعناصر الإنشائية وكميات الأسمنت والرمل والركام والماء حسب الخلطة.' },
  { id: 'excavation', category: 'civil', icon: 'shovel', color: '#b45309', title: 'حاسبة الحفر والردم', desc: 'احسب حجم الحفر بميول جانبية، والردم المطلوب، والكمية الزائدة للنقل مع معامل الانتفاش.' },
  { id: 'sizing', category: 'civil', icon: 'columns-3', color: '#b45309', title: 'التقدير المبدئي للأبعاد', desc: 'قدّر سماكة البلاطات وعمق الكمرات ومساحة الأعمدة والقواعد تقديرًا أوليًا حسب الكود.' },
  { id: 'pipes', category: 'civil', icon: 'droplets', color: '#b45309', title: 'تصريف المواسير (مانينج)', desc: 'احسب سعة المواسير وسرعة الجريان عند الامتلاء الكامل والجزئي، أو القطر المطلوب لتصريف معيّن.' },
  { id: 'boq', category: 'civil', icon: 'clipboard-list', color: '#b45309', title: 'جدول الكميات (BOQ)', desc: 'أنشئ جدول كميات بالبنود والوحدات والأسعار، وصدّره إلى Excel بمعادلات حية.' },
  { id: 'build-cost', category: 'civil', icon: 'banknote', color: '#b45309', title: 'التكلفة التقديرية للبناء', desc: 'قدّر تكلفة البناء بالمتر المربع حسب الدولة ومستوى التشطيب وعدد الأدوار.' },

  { id: 'mat-studio', category: 'render', icon: 'palette', color: '#7c3aed', badge: 'جديد', title: 'خامات الريندر من الشوت أو المكتبة', desc: 'ارفع صورة الشوت ليتعرّف على خاماتها ويجلب مطابقاتها بجودة حتى 16K من مكتبات مجانية، مجهّزة لـ Corona و V-Ray بالشرح والسكربت، وتُحفظ في مكتبة خاماتك.' },
  { id: 'lighting', category: 'render', icon: 'lamp-ceiling', color: '#7c3aed', badge: 'جديد', title: 'الإضاءة وإعدادات الريندر', desc: 'خريطة HDRI مناسبة للقطة، وملفات IES للسبوتات، وسكربت يضبط الإضاءة والريندر في 3ds Max حسب نوع اللقطة.' },
  { id: 'viz', category: 'render', icon: 'sparkles', color: '#db2777', badge: 'احترافية', paid: true, title: 'استوديو الإظهار بالذكاء الاصطناعي (Viz)', desc: 'حوّل الريندر إلى صورة واقعية، أو الاسكتش والموديل الخام إلى ريندر، وغيّر الوقت والجو، وعدّل أي جزء تحدده في الصورة — بالذكاء الاصطناعي وحتى دقة 4K.' },
  { id: 'max-plugins', category: 'render', icon: 'puzzle', color: '#0f766e', badge: 'احترافية', paid: true, title: 'بلجنز 3ds Max من إتقان', desc: 'حزمة بلجنز جاهزة لـ 3ds Max بلوحات إعدادات كاملة: مولّد المباني والواجهات البارامتري، مولّد الأرضيات (أنماط باركيه وبلاط ورخام ببراويز)، أدوات الكاميرا وخطوط التكوين، التوزيع العشوائي، إعادة التسمية، وأدوات تنظيف المشهد — في ملف تثبيت واحد.' },
  { id: 'project-manager', category: 'render', icon: 'folder-kanban', color: '#0f766e', badge: 'احترافية', paid: true, title: 'مدير المشاريع لـ 3ds Max', desc: 'لوحة داخل 3ds Max تعرض مكتبات الموديلات والخامات والصور و HDRI و IES بصور مصغرة وبحث عربي، وتدرجها في المشهد بضغطة، وتكتشف الملفات المفقودة وتعيد ربطها، وتجمع المشروع كله في مجلد واحد.' },
  { id: 'plugin-maker', category: 'render', icon: 'factory', color: '#0f766e', badge: 'احترافية', paid: true, title: 'مصنع بلجنز 3ds Max', desc: 'صِف الأداة التي تريدها، فيقترح الذكاء الاصطناعي معاملاتها لتراجعها وتعدّلها، ثم يبني بلجن MAXScript كاملًا بلوحة إعدادات قابلة للتعديل في أي وقت، مع إصلاح الأخطاء بلصق رسالة الخطأ.' },
  { id: 'panorama', category: 'render', icon: 'rotate-3d', color: '#0e7490', badge: 'جديد', title: 'عارض البانوراما ٣٦٠° والجولات الافتراضية', desc: 'اعرض ريندرات البانوراما من Corona و V-Ray (كروية أو مكعّبة) وصور الجوال ٣٦٠°، واجمع الغرف في جولة بنقاط انتقال وملاحظات، مع التحريك بالجوال ونظارة VR، ثم صدّرها ملفًا واحدًا يعمل دون إنترنت أو شاركها برابط.' },
  { id: 'tex-maps', category: 'render', icon: 'layers', color: '#7c3aed', title: 'تحويل صورة الخامة إلى خرائط', desc: 'حوّل صورة أي خامة إلى خرائط Normal و Roughness و Displacement و AO متكررة دون فواصل، مع الشرح لـ Corona و V-Ray.' },

  { id: 'revit-tools', category: 'revit', icon: 'building-2', color: '#1d4ed8', badge: 'احترافية', paid: true, title: 'أدوات إتقان لـ Revit', desc: 'إضافة لـ Revit (عبر pyRevit) بتبويب خاص: ترقيم الغرف والأبواب، أرضيات وأسقف من الغرف، جدول الغرف إلى Excel، إنشاء اللوحات دفعة واحدة، تصدير PDF و DWG، وحذف المساقط غير المستخدمة.' },
  { id: 'desktop-app', category: 'custom', icon: 'monitor-down', color: '#0f766e', badge: 'جديد', title: 'برنامج أدوات إتقان لسطح المكتب', desc: 'كل أدوات الموقع في برنامج ويندوز يعمل دون إنترنت، مع مركز تنزيلات يحمّل أحدث بلجنات ماكس و Revit ومدير المشاريع بكودك مباشرة من أيقونة على سطح المكتب.' },
  { id: 'ps-library', category: 'photoshop', icon: 'swatch-book', color: '#db2777', badge: 'جديد', title: 'مكتبة المصمم لـ Photoshop', desc: 'كل ما يحتاجه المصمم في مكان واحد: آلاف الخطوط العربية والإنجليزية المجانية، وأكثر من 200 ألف أيقونة متجهة بلونك، وأنماط .pat من آلاف الخامات، ولوحات ألوان .aco و .ase، وصور وخلفيات بتراخيص مفتوحة، ودليل الموكب والفُرَش والأكشن.' },
  { id: 'ps-patterns', category: 'photoshop', icon: 'grid-3x3', color: '#2563eb', badge: 'جديد', title: 'صانع أنماط Photoshop (.pat)', desc: 'حوّل صور الخامات إلى ملف أنماط Photoshop جاهز، بمقاس تختاره ومعالجة تجعلها متكررة دون فواصل، مع معاينة التكرار.' },
  { id: 'ps-brushes', category: 'photoshop', icon: 'paintbrush', color: '#2563eb', badge: 'جديد', title: 'صانع فُرَش Photoshop (.abr)', desc: 'حوّل الصور (أشجار، أشخاص، توقيعك، شعار مكتبك) أو أي نص عربي إلى فُرَش Photoshop بمقاس حتى 2500 بكسل.' },
  { id: 'ps-styles', category: 'photoshop', icon: 'palette', color: '#2563eb', badge: 'جديد', title: 'صانع أنماط الطبقات (Layer Styles)', desc: 'صمّم أنماط طبقات (ظل، حدود، توهج، بروز، تدرّج) بمعاينة مباشرة أو اختر من أنماط جاهزة للوحات العرض المعمارية، وأضفها إلى Photoshop بسكربت.' },

  { id: 'font-maker', category: 'photoshop', icon: 'type', color: '#7c3aed', badge: 'جديد', title: 'صانع الخطوط من خط يدك', desc: 'حوّل خط يدك إلى خط حاسوب حقيقي (OTF) يعمل في ويندوز وماك وأدوبي وأوفيس: ارسم الحروف على الشاشة أو اطبع القالب واكتب عليه، مع اتصال الحروف العربية ولام ألف.' },

  { id: 'building-study', category: 'arch', icon: 'scan', color: '#0f766e', badge: 'جديد', title: 'دراسة المبنى من الصور', desc: 'ارفع صور مبنى من زاوية أو أكثر، فيفككه الذكاء الاصطناعي إلى كتل، وتحسب الأداة مقاساتها الحقيقية من المنظور وتدمج الزوايا، وتعرض نسبة التطابق وما ينقصها من صور، ثم تُخرج ملفًا يبنيه ITQ Building في 3ds Max بالمقاسات نفسها من أول مرة.' },
  { id: 'massing', category: 'arch', icon: 'building-2', color: '#1d4ed8', badge: 'جديد', title: 'مولّد الكتل والواجهات ثلاثي الأبعاد', desc: 'أنشئ مبنى ثلاثي الأبعاد في دقائق: شكل المسقط وعدد الطوابق وارتفاعاتها والبوديوم والتراجعات والالتواء، وتقسيم الواجهات والفتحات والشرفات والكاسرات والمشربيات والسقف والمدخل والخامات، مع حساب المسطحات ومعامل البناء والتحقق من الارتدادات، وتصدير OBJ لـ 3ds Max وإرسال اللقطة إلى Viz.' },
  { id: 'stairs', category: 'arch', icon: 'footprints', color: '#1d4ed8', title: 'حاسبة السلالم', desc: 'احسب عدد الدرجات وارتفاع القائمة وعرض النائمة وطول السلم، وتحقّق منها وفق الكود.' },
  { id: 'ramp-slope', category: 'arch', icon: 'triangle-right', color: '#1d4ed8', title: 'حاسبة الانحدار والمنحدرات', desc: 'حوّل بين النسبة المئوية والزاوية والنسبة، واحسب طول منحدر ذوي الإعاقة وفق الكود.' },
  { id: 'openings', category: 'arch', icon: 'sun-medium', color: '#1d4ed8', title: 'نسبة الفتحات للإضاءة والتهوية', desc: 'قارن مساحة النوافذ بمساحة أرضية الفراغ، وتحقّق من الحد الأدنى للإضاءة والتهوية الطبيعية.' },
  { id: 'scale', category: 'arch', icon: 'pencil-ruler', color: '#1d4ed8', title: 'حاسبة مقياس الرسم', desc: 'حوّل الأبعاد بين الرسم والطبيعة بأي مقياس، واعرف المقياس المناسب لحجم الورقة.' },
  { id: 'units', category: 'arch', icon: 'arrow-left-right', color: '#1d4ed8', title: 'محوّل الوحدات الهندسية', desc: 'حوّل الأطوال والمساحات (الفدان والقيراط والدونم) والحجوم والأوزان والإجهادات والقوى.' },

  { id: 'coord-area', category: 'survey', icon: 'land-plot', color: '#047857', title: 'مساحة الأرض من الإحداثيات', desc: 'أدخل إحداثيات أركان القطعة أو الصقها من Excel، واحصل على المساحة والمحيط وأطوال الأضلاع ورسم القطعة.' },
  { id: 'utm', category: 'survey', icon: 'locate-fixed', color: '#047857', title: 'تحويل الإحداثيات (UTM)', desc: 'حوّل بين الإحداثيات الجغرافية (خط الطول والعرض) وإحداثيات UTM، لنقطة واحدة أو لقائمة نقاط.' },
  { id: 'leveling', category: 'survey', icon: 'mountain', color: '#047857', title: 'حاسبة الميزانية والمناسيب', desc: 'احسب المناسيب من قراءات الميزان بطريقة سطح الميزان أو الارتفاع والانخفاض، مع التحقق الحسابي.' },
  { id: 'pdf-compare', category: 'survey', icon: 'git-compare', color: '#047857', title: 'مقارنة نسختين من المخطط', desc: 'قارن مراجعتين من مخطط PDF واعرض الفروق بالألوان: المحذوف بالأحمر والمضاف بالأخضر.' },
  { id: 'pdf-measure', category: 'survey', icon: 'ruler', color: '#047857', title: 'القياس على المخطط', desc: 'افتح مخطط PDF، واضبط مقياس الرسم، ثم قِس الأطوال والمساحات مباشرة على الصفحة.' },

  { id: 'feasibility', category: 'business', icon: 'sparkles', color: '#c2255c', title: 'دراسة الجدوى بالذكاء الاصطناعي', desc: 'أجب عن أسئلة مشروعك، واحصل على دراسة جدوى متكاملة بصيغتي Word و Excel، بالذكاء الاصطناعي وأحدث بيانات السوق أو بإدخال أرقامك يدويًا.' },
  { id: 'whatsapp', category: 'business', icon: 'message-circle', color: '#0b6b4f', badge: 'جديد', title: 'مُرسِل رسائل واتساب', desc: 'ارفع ملف Excel بالأرقام، واكتب رسالتك مرة واحدة، ثم أرسلها لكل رقم وقد امتلأت باسمه وبياناته تلقائيًا، مع معاينة وطابور إرسال يحفظ تقدّمك.' },
];

export const DEFAULT_FEASIBILITY_SECTIONS = [
  {
    id: 'basics', title: 'البيانات الأساسية للمشروع', fields: [
      { id: 'projectName', label: 'اسم المشروع', type: 'text', required: true, placeholder: 'مثال: مقهى مختص في حي النرجس' },
      { id: 'projectIdea', label: 'وصف فكرة المشروع', type: 'textarea', required: true, placeholder: 'اشرح الفكرة وما الذي سيقدمه المشروع ولمن' },
      { id: 'sector', label: 'قطاع المشروع', type: 'select', required: true, options: ['تجاري (بيع بالتجزئة أو الجملة)', 'مطاعم ومقاهٍ وأغذية', 'صناعي', 'خدمي', 'تقني وتطبيقات', 'تعليمي وتدريبي', 'صحي وطبي', 'زراعي وحيواني', 'سياحي وفندقي', 'عقاري ومقاولات', 'أخرى'] },
      { id: 'country', label: 'الدولة', type: 'select', required: true, options: ['المملكة العربية السعودية', 'جمهورية مصر العربية', 'الإمارات العربية المتحدة', 'الكويت', 'قطر', 'البحرين', 'سلطنة عُمان', 'الأردن', 'المغرب', 'دولة أخرى'] },
      { id: 'city', label: 'المدينة أو المنطقة', type: 'text', required: true, placeholder: 'مثال: الرياض' },
      { id: 'currency', label: 'عملة الدراسة', type: 'select', required: true, options: ['ريال سعودي (SAR)', 'جنيه مصري (EGP)', 'درهم إماراتي (AED)', 'دينار كويتي (KWD)', 'ريال قطري (QAR)', 'دينار بحريني (BHD)', 'ريال عُماني (OMR)', 'دينار أردني (JOD)', 'درهم مغربي (MAD)', 'دولار أمريكي (USD)'] },
    ]
  },
  {
    id: 'funding', title: 'رأس المال والتمويل', fields: [
      { id: 'capital', label: 'رأس المال المتاح للاستثمار', type: 'number', required: true, placeholder: 'المبلغ بعملة الدراسة' },
      { id: 'fundingSource', label: 'مصدر التمويل', type: 'select', required: true, options: ['تمويل ذاتي بالكامل', 'قرض أو تمويل بنكي', 'شركاء ومستثمرون', 'تمويل مختلط'] },
      { id: 'loanAmount', label: 'قيمة القرض أو التمويل (إن وجد)', type: 'number', required: false, placeholder: '0' },
      { id: 'loanRate', label: 'نسبة الفائدة أو المرابحة السنوية ٪ (إن وجدت)', type: 'number', required: false, placeholder: 'مثال: 7' },
      { id: 'loanYears', label: 'مدة السداد بالسنوات (إن وجدت)', type: 'number', required: false, placeholder: 'مثال: 5' },
    ]
  },
  {
    id: 'market', title: 'السوق والعملاء', fields: [
      { id: 'products', label: 'المنتجات أو الخدمات وأسعارها التقريبية', type: 'textarea', required: true, placeholder: 'مثال: قهوة مختصة بسعر 18، حلويات بسعر 22 ...' },
      { id: 'targetCustomers', label: 'العملاء المستهدفون', type: 'textarea', required: true, placeholder: 'من هم عملاؤك؟ أعمارهم، اهتماماتهم، قدرتهم الشرائية' },
      { id: 'competitors', label: 'المنافسون الذين تعرفهم', type: 'textarea', required: false, placeholder: 'اذكر أسماء المنافسين أو طبيعتهم إن وجدت' },
      { id: 'advantage', label: 'الميزة التنافسية لمشروعك', type: 'textarea', required: false, placeholder: 'ما الذي يميزك عن المنافسين؟' },
      { id: 'salesChannels', label: 'قنوات البيع', type: 'multiselect', required: false, options: ['محل أو فرع فعلي', 'متجر إلكتروني', 'تطبيقات التوصيل', 'وسائل التواصل الاجتماعي', 'البيع للشركات', 'الموزعون والوكلاء'] },
    ]
  },
  {
    id: 'operations', title: 'التشغيل', fields: [
      { id: 'premises', label: 'مقر المشروع', type: 'select', required: true, options: ['مقر مستأجر', 'مقر مملوك', 'من المنزل', 'إلكتروني بالكامل'] },
      { id: 'area', label: 'المساحة التقريبية بالمتر المربع', type: 'number', required: false, placeholder: 'مثال: 120' },
      { id: 'employees', label: 'عدد العاملين المتوقع', type: 'number', required: false, placeholder: 'مثال: 6' },
      { id: 'equipment', label: 'المعدات والتجهيزات التي تعرفها', type: 'textarea', required: false, placeholder: 'اذكر ما تعرفه من معدات أو تجهيزات وأسعارها إن توفرت' },
    ]
  },
  {
    id: 'goals', title: 'الأهداف والتوقعات', fields: [
      { id: 'studyYears', label: 'مدة الدراسة المالية', type: 'select', required: true, options: ['3 سنوات', '5 سنوات', '7 سنوات', '10 سنوات'] },
      { id: 'expectedSales', label: 'المبيعات الشهرية المتوقعة (إن كانت لديك تقديرات)', type: 'number', required: false, placeholder: 'اتركه فارغًا ليقدّرها النظام' },
      { id: 'goals', label: 'أهدافك من المشروع', type: 'textarea', required: false, placeholder: 'مثال: استرداد رأس المال خلال سنتين، التوسع إلى فرع ثانٍ ...' },
      { id: 'notes', label: 'ملاحظات إضافية', type: 'textarea', required: false, placeholder: 'أي معلومات أخرى تساعد على دقة الدراسة' },
    ]
  },
];

export const DEFAULT_CONFIG = {
  version: 1,
  site: {
    name: 'أدوات إتقان',
    nameEn: 'ITQAN Tools',
    tagline: 'أدوات PDF، ورموز QR دائمة، ومصحح للاختبارات، وحاسبات هندسية، ودراسات جدوى بالذكاء الاصطناعي — مجانًا وفي مكان واحد.',
    owner: 'المهندس/ أحمد خالد',
    primaryColor: '#0f766e',
    accentColor: '#f59e0b',
    announcement: '',
    contactEmail: '',
    about: 'منصة مجانية مفتوحة المصدر تقدم أدوات عملية للتعامل مع ملفات PDF، وإنشاء رموز QR والباركود الدائمة، وأداة لتصحيح أوراق الاختبارات المظللة، وحاسبات هندسية للمعماريين والمدنيين وفق الكود المصري والسعودي والعالمي، وإعداد دراسات الجدوى بمساعدة الذكاء الاصطناعي.',
    privacy: 'تُعالَج ملفات PDF والصور والمستندات والحسابات الهندسية داخل متصفحك مباشرة، ولا تُرفع إلى أي خادم. أما دراسة الجدوى فتُرسل إجاباتك عن الأسئلة إلى خدمة الذكاء الاصطناعي لإعداد الدراسة فقط، ولا تُحفظ لدينا. ولتحسين المنصة نحصي الزيارات واستخدام الأدوات إحصاءً مجهول الهوية، دون ملفات تعريف ارتباط ودون حفظ عناوين IP أو أي محتوى من ملفاتك.',
    footer: 'جميع الحقوق محفوظة',
  },
  // الملف التعريفي للمالك: الاسم وروابط التواصل فقط (اسم المستخدم أو الرابط الكامل)
  profile: {
    enabled: true,
    name: 'المهندس/ أحمد خالد',
    photo: '', // صورة شخصية مرفوعة من لوحة التحكم
    links: { whatsapp: '', phone: '', email: '', telegram: '', x: '', instagram: '', snapchat: '', tiktok: '', youtube: '', linkedin: '', facebook: '', threads: '', github: '', website: '' },
  },
  // قسم دعم استمرار الأدوات
  donation: {
    enabled: true,
    title: 'ادعم استمرار الأدوات المجانية',
    text: 'جميع الأدوات في المنصة مجانية، وستبقى كذلك. إن أفادتك، فمساهمتك مهما كانت تساعد على تغطية تكاليف التشغيل والذكاء الاصطناعي، وتطوير أدوات جديدة.',
    // طرق الدفع: { id, type: bank|wallet|link|other, name, logo, qr, fields: [{ label, value, ltr }], url, buttonText, note, enabled }
    methods: [],
    accounts: [], // (قديم) يُرحَّل تلقائيًا إلى methods
    links: [],    // (قديم) يُرحَّل تلقائيًا إلى methods
    thanks: 'شكرًا لدعمك، فبمساهمتك تستمر الأدوات مجانية للجميع.',
  },
  // إعدادات الأدوات الهندسية
  eng: {
    defaultCode: 'sa', // الكود الافتراضي عند أول زيارة: eg | sa | intl
    priceNote: 'أسعار استرشادية لسوق نوفمبر 2026، عدّلها من لوحة التحكم.',
    // أسعار المتر المربع لمسطحات البناء: العظم + إضافة التشطيب لكل مستوى
    costRates: {
      eg: { currency: 'جنيه', shell: 4500, finish: { none: 0, economy: 3500, standard: 5500, lux: 8000 } },
      sa: { currency: 'ريال', shell: 600, finish: { none: 0, economy: 500, standard: 1000, lux: 2000 } },
    },
  },
  // تخصيصات الأدوات المدمجة: { [id]: { enabled, title, desc, order } }
  tools: {},
  // التصميم العام للموقع
  theme: {
    font: 'Cairo',          // Cairo | Tajawal | Almarai | IBM Plex Sans Arabic | Readex Pro | Noto Kufi Arabic | El Messiri | system
    radius: 14,
    bg: '#f6f7f9', card: '#ffffff', ink: '#111827',
    headerBg: '#ffffff', footerBg: '#111827', footerInk: '#d1d5db',
    dark: 'off',            // off | auto | on
    logoIcon: 'layers', logoIconSvg: '', logoImage: '', favicon: '',
    customCss: '',
  },
  // الصفحة الرئيسية
  home: {
    heroTitle: '', heroText: '', // فارغ = اسم الموقع وشعاره النصي
    badges: [{ icon: 'infinity', text: 'مجاني بالكامل' }, { icon: 'shield-check', text: 'ملفاتك لا تغادر جهازك' }, { icon: 'zap', text: 'دون تسجيل أو اشتراك' }],
    showSearch: true, showJump: true, showGroupControls: true,
    groupsDefault: 'closed', // closed | open | first
    showProfile: true, showDonation: true,
    searchPlaceholder: 'ابحث عن أي أداة…',
  },
  // القائمة العلوية: auto = تُبنى من المجموعات تلقائيًا، custom = عناصر يحددها المالك
  nav: { mode: 'auto', items: [], showSupport: true },
  footer: { links: [{ label: 'الخصوصية', href: '#/privacy' }, { label: 'عن المنصة', href: '#/about' }, { label: 'ادعم المنصة', href: '#/support' }] },
  // تعديل المجموعات والأقسام (فارغ = الافتراضي)
  groups: [],
  categories: [],
  // خدمات يضيفها المالك من لوحة التحكم
  customServices: [],
  // الذكاء الاصطناعي داخل الأدوات: خيار إضافي بجانب المعالجة على الجهاز
  aiTools: {
    enabled: true,
    providers: { anthropic: { enabled: true, model: '' }, gemini: { enabled: true, model: '' } },
    autoFallback: true,         // الانتقال إلى المزوّد الآخر تلقائيًا عند تعذّر المختار
    dailyImagesPerIp: 60,       // عدد الصور (الأوراق أو الصفحات) المسموح به لكل مستخدم يوميًا، وتوليد الخامة يُحسب 3 صور
    imageModel: '',             // نموذج توليد صور الخامات (فارغ = gemini-2.5-flash-image)
  },
  // أداة تصحيح الاختبارات: الخدمات الظاهرة، وأوضاع الذكاء الاصطناعي المتاحة فيها، والحد الأقصى للصور في المرة الواحدة
  grader: {
    services: { classic: true, sheet: true, explain: true, solved: true },
    modes: { gemini: true, anthropic: true },
    maxAiPerRun: 40,
  },
  // الاشتراك في الأدوات الاحترافية المدفوعة (تُحدَّد من تبويب «الأدوات» بخيار «مدفوعة»)
  subs: {
    enabled: true,
    whatsapp: '+201000904702',
    title: 'الأدوات الاحترافية',
    intro: 'أدوات متقدمة للمعماريين والمصممين تعمل بكود اشتراك. اختر الأدوات التي تحتاجها، وتواصل معنا عبر واتساب للاتفاق على الاشتراك واستلام كود التفعيل.',
    lockText: 'هذه الأداة من الأدوات الاحترافية، وتعمل بكود اشتراك. إن كان لديك كود فأدخله، أو اطلب كودك عبر واتساب.',
    // {tools} = أسماء الأدوات المختارة، {name} = اسم العميل، {duration} = المدة المطلوبة
    message: 'السلام عليكم م. أحمد،\nأرغب في الاشتراك في: {tools}\nالاسم: {name}\nمدة الاشتراك المطلوبة: {duration}',
    durations: ['شهر', '3 أشهر', '6 أشهر', 'سنة', 'مدى الحياة'],
    navLink: true,
  },
  // استوديو الإظهار بالذكاء الاصطناعي (Viz): محركات Gemini للصور وحدود الاستخدام
  viz: {
    engines: [
      { id: 'std', label: 'متوازن (موصى به)', model: 'gemini-nano-banana-2.1', cost: 1, enabled: true },
      { id: 'pro', label: 'أعلى جودة (Pro)', model: 'gemini-3-pro-image', cost: 3, enabled: true },
      { id: 'lite', label: 'سريع واقتصادي', model: 'gemini-3.1-flash-lite-image', cost: 1, enabled: true },
    ],
    defaultEngine: 'std',
    maxSize: '4K',        // أعلى دقة مسموح بها: 1K | 2K | 4K
    sizeCost: { '1K': 0, '2K': 0, '4K': 1 }, // وحدات إضافية حسب الدقة
    dailyPerCode: 40,     // وحدات يومية لكل كود اشتراك (يمكن تخصيصها لكل كود)
    freeDailyPerIp: 3,    // إن جُعلت الأداة مجانية: وحدات يومية لكل زائر
    freeNeurons: 10000,   // رصيد النماذج المجانية اليومي (Workers AI) ويُقسَّم على الأكواد المفعّلة
  },
  desktopApp: {
    downloadUrl: '', // رابط ملف تثبيت برنامج سطح المكتب (عام للجميع)
    version: '',
  },
  pmApp: {
    downloadUrl: '', // رابط ملف تثبيت برنامج مدير المشاريع لويندوز (يظهر للمشتركين فقط)
    version: '',
  },
  models: {
    sketchfabClientId: '', // معرّف تطبيق OAuth من Sketchfab (اختياري). بدونه يلصق المستخدم مفتاح API من حسابه.
  },
  pluginMaker: {
    provider: 'anthropic', // المزوّد المفضل لكتابة الكود (مع التحويل التلقائي للآخر)
    dailyPerCode: 30,      // وحدات يومية لكل كود: المواصفات = 1، الكود أو الإصلاح = 2
  },
  feasibility: {
    enabled: true,
    // طبقات الخدمة الثلاث: يختار المستخدم بينها، وتُعطَّل الطبقة غير المتاحة تلقائيًا
    modes: {
      anthropic: { enabled: true, model: '' }, // فارغ = النموذج الافتراضي
      gemini: { enabled: true, model: '' },
      manual: { enabled: true },
    },
    defaultMode: 'anthropic', // anthropic | gemini | manual
    autoFallback: true,       // الانتقال تلقائيًا إلى Gemini إذا تعذّر Claude أثناء الإعداد
    webSearch: true,
    dailyLimitPerIp: 3,
    extraInstructions: '',
    sections: DEFAULT_FEASIBILITY_SECTIONS,
  },
};

export const MODE_IDS = ['anthropic', 'gemini', 'manual'];
export const MODE_INFO = {
  anthropic: { title: 'Claude', sub: 'الأدق تحليلًا', desc: 'تحليل معمّق وأرقام من أحدث بيانات السوق عبر البحث في الويب.' },
  gemini: { title: 'Gemini', sub: 'مجاني', desc: 'دراسة كاملة مع البحث في Google، بحصة استخدام يومية مجانية.' },
  manual: { title: 'الوضع اليدوي', sub: 'دون ذكاء اصطناعي', desc: 'تُدخل الأرقام بنفسك، ويحسب الموقع النموذج المالي ويُخرج الدراسة فورًا.' },
};

export const DEFAULT_MODELS = {
  anthropic: 'claude-sonnet-5-5',
  gemini: 'gemini-3.5-flash',
  openai: 'gpt-5',
};

function isObj(v) { return v && typeof v === 'object' && !Array.isArray(v); }

export function deepMerge(base, over) {
  if (!isObj(over)) return over === undefined ? base : over;
  const out = { ...base };
  for (const k of Object.keys(over)) {
    out[k] = isObj(base?.[k]) && isObj(over[k]) ? deepMerge(base[k], over[k]) : over[k];
  }
  return out;
}

export function mergeConfig(saved) {
  const cfg = deepMerge(structuredClone(DEFAULT_CONFIG), saved || {});
  if (!Array.isArray(cfg.feasibility.sections) || !cfg.feasibility.sections.length) cfg.feasibility.sections = structuredClone(DEFAULT_FEASIBILITY_SECTIONS);
  if (!Array.isArray(cfg.customServices)) cfg.customServices = [];
  if (!Array.isArray(cfg.donation.accounts)) cfg.donation.accounts = [];
  if (!Array.isArray(cfg.donation.links)) cfg.donation.links = [];
  if (!['eg', 'sa', 'intl'].includes(cfg.eng.defaultCode)) cfg.eng.defaultCode = 'sa';
  for (const k of ['groups', 'categories']) if (!Array.isArray(cfg[k])) cfg[k] = [];
  if (!Array.isArray(cfg.home.badges)) cfg.home.badges = structuredClone(DEFAULT_CONFIG.home.badges);
  if (!Array.isArray(cfg.nav.items)) cfg.nav.items = [];
  if (!Array.isArray(cfg.footer.links)) cfg.footer.links = structuredClone(DEFAULT_CONFIG.footer.links);
  if (!Array.isArray(cfg.subs.durations)) cfg.subs.durations = structuredClone(DEFAULT_CONFIG.subs.durations);
  if (!Array.isArray(cfg.viz.engines) || !cfg.viz.engines.length) cfg.viz.engines = structuredClone(DEFAULT_CONFIG.viz.engines);
  // ترحيل الحسابات والروابط القديمة إلى نظام طرق الدفع
  const d = cfg.donation;
  if (!Array.isArray(d.methods)) d.methods = [];
  if (!d.methods.length && (d.accounts.length || d.links.length)) {
    d.accounts.forEach((a, i) => d.methods.push({ id: 'acc' + i, type: 'bank', name: a.bank || 'حساب بنكي', logo: '', qr: a.qr || '', note: [a.country, a.note].filter(Boolean).join(' — '), enabled: true,
      fields: [['اسم المستفيد', a.holder, false], ['رقم الآيبان', a.iban, true], ['رقم الحساب', a.number, true]].filter(f => f[1]).map(([label, value, ltr]) => ({ label, value, ltr })) }));
    d.links.forEach((l, i) => l.url && d.methods.push({ id: 'lnk' + i, type: 'link', name: l.label || 'رابط دعم', url: l.url, buttonText: l.label || 'ادعم', logo: '', qr: '', fields: [], note: '', enabled: true }));
    d.accounts = []; d.links = [];
  }
  // ترحيل الإعدادات القديمة (مزوّد واحد) إلى نظام الطبقات
  const f = cfg.feasibility;
  if (f.provider && MODE_IDS.includes(f.provider)) {
    if (!saved?.feasibility?.defaultMode) f.defaultMode = f.provider;
    if (f.model && !f.modes[f.provider].model) f.modes[f.provider].model = f.model;
  }
  delete f.provider; delete f.model;
  if (!MODE_IDS.includes(f.defaultMode)) f.defaultMode = 'anthropic';
  return cfg;
}

// قائمة الأدوات النهائية بعد تطبيق تخصيصات المالك (للعرض في الصفحة الرئيسية)
export function resolveTools(cfg) {
  const list = BUILTIN_TOOLS.map((t, i) => {
    const o = cfg.tools?.[t.id] || {};
    return { ...t, builtin: true, enabled: o.enabled !== false, title: o.title || t.title, desc: o.desc || t.desc, order: Number.isFinite(o.order) ? o.order : i, badge: o.badge ?? t.badge ?? '',
      icon: o.icon || t.icon, iconSvg: o.iconSvg || '', image: o.image || '', color: o.color || t.color, category: o.category || t.category, paid: !!(o.paid ?? t.paid) };
  });
  (cfg.customServices || []).forEach((s, i) => {
    list.push({ id: 's-' + s.id, serviceId: s.id, builtin: false, category: s.category || 'custom', icon: s.icon || 'zap', color: s.color || '#495057', title: s.title, desc: s.desc || '', enabled: s.enabled !== false, order: Number.isFinite(s.order) ? s.order : 100 + i, type: s.type, url: s.url, badge: s.badge || '', iconSvg: s.iconSvg || '', image: s.image || '' });
  });
  if (cfg.feasibility?.enabled === false) list.forEach(t => { if (t.id === 'feasibility') t.enabled = false; });
  return list.sort((a, b) => a.order - b.order);
}
