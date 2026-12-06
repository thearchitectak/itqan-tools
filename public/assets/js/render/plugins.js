// بلجنز 3ds Max: الحزمة الجاهزة (تنزيل محمي) ومصنع البلجنز بالذكاء الاصطناعي.
import { h, ico, toast, seg, select, download, libs } from '../ui.js';
import { licenseToken } from '../license.js';
import { CONFIG } from '../app.js';
import { lintMaxScript } from './mslint.js';

const READY = [
  { icon: 'layers', title: 'مولّد الأرضيات ITQ Floor Generator', kind: 'معدِّل (Modifier)', desc: 'يحوّل أي أرضية مستوية بأي شكل (حتى غرفة على شكل L أو بها فتحات) إلى باركيه أو بلاط أو رخام حقيقي مقصوص على حدودها بالضبط، بتقسيمات نظيفة لا تظهر فيها إلا حدود كل بلاطة.', params: ['باركيه: مستقيم بأطوال عشوائية، طوبي ½ و⅓ و¼، متراص، هيرينغبون مفرد ومزدوج وثلاثي، شيفرون بزاوية تختارها، سلة، عروض مختلطة', 'بلاط ورخام: شبكة، متعاقب ½ و⅓، قطري 45°، سداسي، مثمن مع قطعة صغيرة، فرساي بمقاسات مختلطة، دوّامة، هيرينغبون، سلة، شيفرون', 'براويز (إطارات) حتى 6 أشرطة بعرض تختاره، بقطع زوايا مربعة أو زوايا مشطوفة 45°، وطول قطعة البرواز', 'عرض الفاصل وسُمك البلاطة، وتعبئة الفواصل بالمونة', 'شكل حافة البلاطة: حادّة، أو شطف مستقيم، أو منحنى دائري (Fillet)، أو مقعّر، أو حرف S (Ogee)، أو درجات، بمقاس وارتفاع وعدد تقسيمات تختارها، وتطبيقها على البلاط أو البراويز أو كليهما', 'لحام النقاط لكل بلاطة بمسافة تحددها، وغلق قاع البلاط، وقاعدة مونة مغلقة بسُمك تختاره، وتنعيم تلقائي بزاوية', 'تفاوت الارتفاع وميل خفيف عشوائي لكل بلاطة', 'أرقام الخامات (Material IDs) بتوزيع عشوائي أو بنِسب تحددها (مثل 60٪ و30٪ و10٪)، أو بلا تكرار بين البلاطات المتجاورة، أو بالتسلسل، أو صفوفًا وأشرطة باتجاه تختاره، أو تدرّجًا عبر الأرضية، أو شطرنج، مع نسبة خلط عشوائي، ورقم مستقل للبرواز والقطع الصغيرة والمونة', 'عشوائية لكل بلاطة في عرض الفاصل وفي مقاس حافة البلاطة', 'UV لكل بلاطة يتبع اتجاه اللوح (الخشب يمشي مع الهيرينغبون والشيفرون) أو مستمر عبر البلاط، مع دوران 90° عشوائي ومقاس الخامة الحقيقي', 'الدوران والإزاحة والبذرة العشوائية (Seed)'], use: 'حدّد أرضية (Plane أو Editable Poly) ثم أضف «ITQ Floor Generator» من قائمة المعدِّلات أو من زر Floor Gen، واختر نوع الأرضية والنمط. كل الإعدادات تبقى قابلة للتعديل في لوحة Modify في أي وقت.' },
  { icon: 'building-2', title: 'مولّد المباني ITQ Building', kind: 'كائن بارامتري (Create)', desc: 'ينشئ مبنى كاملًا داخل 3ds Max في ثوانٍ: الكتلة والطوابق والواجهات والفتحات والشرفات والكاسرات والسقف والمدخل، بستة طرز معمارية وطرز فرعية، وكل قيمة تبقى قابلة للتعديل في لوحة Modify. تُحسب مقاسات كل عنصر لتناسب مكانه فلا تتداخل العناصر، ويُبنى المبنى العضوي كتلة واحدة ناعمة إن شئت.', params: ['الطرز: حديث (بسيط، عضوي، تفكيكي، بارامتري)، كلاسيكي (كلاسيكي، كلاسيكي محدث، آرت ديكو)، إسلامي (تقليدي، نجدي، أندلسي، حجازي)، متوسطي (إسباني، يوناني، توسكاني)، روماني، فرعوني', 'المسقط: مستطيل، L، U، T، H، فناء داخلي، دائري، مثلث، أو من Spline مغلق مفرد أو مزدوج (بفناء)', 'العضوي: نعومة الحواف، والانتفاخات حول المبنى، والانتفاخ أو الخصر مع الارتفاع، والموجات الرأسية، والميل، وتموج البلاطات وتغيّرها بين الطوابق', 'الكتلة الناعمة (بأسلوب SubD): سطح واحد متصل بواجهة زجاجية بخطوط طوابق، أو أشرطة أفقية، أو زعانف تتبع الانحناء، أو جدار مصمت بشرائط نوافذ، مع اتساع القاعدة وقبة علوية', 'عدد الطوابق وارتفاعاتها، وبوديوم وبرج، وتراجعات متدرجة، وتدرّج الحجم، والتواء، وطابق مرتد، ودوران وإزاحة لكل طابق في الطراز التفكيكي', 'الواجهة: نوافذ منفصلة أو شريطية أو مقوسة أو من الأرض للسقف، وحائط ستاري، وفتحات ضيقة، مع إطارات وزخارف تناسب الطراز', 'الطابق الأرضي: واجهة زجاجية، أو رواق بأعمدة أو بأقواس على أعمدة بتيجان، أو أعمدة مفتوحة، أو مثل باقي الطوابق، أو مصمت؛ والأعمدة على شبكة الواجهة نفسها مع عمود في كل ركن', 'المدخل تكوين مستقل بطراز المبنى: رواق بأعمدة كلاسيكية وجبهة مثلثة، أو إطار بقوس، أو بوابة صرحية، أو بوابة متوسطية ببرجولة، أو إطار حديث؛ ومظلة تحملها كوابيل أو شدادات أو أعمدة، ولا تُثبَّت على الزجاج', 'الشرفات بباب لكل شرفة حتى في الحائط الستاري، ومسافة دنيا بين الدرابزين والمبنى، ودرابزين واحد للتراسات، ولا يمر كاسر أو زعنفة أمام باب', 'الكاسرات والزعانف والمشربيات بخمسة أنماط، والسقف المسطح أو البرجولة أو الأخضر أو المائل، وغرف مضاءة ليلًا', 'أداة «Buildings along Spline» لتوزيع المباني على طول الشارع مع التنويع العشوائي، وزر خامات Multi/Sub-Object لكل الأجزاء أو للمستخدم منها فقط', 'المباني الجاهزة: أكثر من ثلاثين نوعًا (فيلا، فيلا توأم، تاون هاوس، برج، مسجد، كنيسة، مدرسة، مستشفى، محطة وقود…) بثلاثة عشر طرازًا، وكل قيمة تبقى قابلة للتعديل', 'التفكيكي الجذري: الكتلة أولًا ثم الطوابق منها، بكتل مائلة ومتقاطعة وحوائط شفرة، أو من كتل ترسمها بنفسك', 'ملف وصف المبنى (.itqb): ابنِ مبنى من ملف نصي يصف الطراز والنوع والمساقط والواجهات والفتحات والكتل، أو احفظ أي مبنى في ملف لتعيد بناءه — أساس أداة بناء المباني من الصور', 'الموقع والحدائق، وغرف داخل المبنى خلف النوافذ، واللافتات والقباب والمآذن وأبراج الأجراس', 'كل المقاسات بالمتر مهما كانت وحدات المشهد، مع UV بالمقاس الحقيقي'], use: 'من لوحة ITQAN اضغط «Building Generator» فيُنشأ مبنى بخاماته، أو من Create ← Geometry ← ITQAN Tools ← ITQ Building ثم انقر في الفيوبورت. اختر الطراز ثم الطراز الفرعي وعدّل الباقي من لوحة Modify. ولتوزيع المباني على شارع اضغط «Buildings along Spline».' },
  { icon: 'map', title: 'أدوات المدينة والبيئة ITQ Environment', kind: '4 كائنات بارامترية (Create)', desc: 'تبني ما حول المباني لتبدو اللقطة واقعية: الشوارع من Spline بكل تفاصيلها، والتضاريس والجبال والكثبان، والبحيرات والأنهار، وأفق المدينة البعيد بمبانيه وأشجاره وجباله. كل كائن يبقى قابلًا للتعديل في لوحة Modify، ويتحدّث الشارع والنهر تلقائيًا عند تعديل الـ Spline.', params: ['الشارع ITQ Road: عدد الحارات وعرضها، واتجاه واحد أو اتجاهان، وجزيرة وسطى مزروعة أو مرسومة أو حاجز خرساني، والأرصفة وارتفاع البردورة، وحارة مواقف على الجانبين', 'شبكة شوارع كاملة: كل الـ Splines في شكل واحد تصير شبكة، وتُبنى التقاطعات تلقائيًا حيث تتقاطع الشوارع أو تلتقي (تقاطع رباعي، أو حرف T، أو زاوية) بأركان أرصفة منحنية بنصف قطر تختاره، أو دوّارات بجزيرة مزروعة', 'خطوط الطريق: خطوط الحواف، والخطوط المتقطعة بين الحارات، وخط المنتصف المزدوج أو المفرد أو المتقطع، وخطوط المواقف، وممرات المشاة وخطوط التوقف عند كل تقاطع وعند الأطراف وعلى مسافات منتظمة', 'أثاث الشارع: مقاعد وسلال مهملات ومظلات انتظار للحافلات على الأرصفة بمسافات تحددها، وزر يوزّع المباني على جانبي الشارع خلف الأرصفة مباشرة', 'أعمدة الإنارة على الجانبين أو جانب واحد أو على الجزيرة بذراعين، بمسافة وارتفاع تختارهما، ورأس مضيء', 'الأشجار في أحواض على الأرصفة وعلى الجزيرة: عريضة الأوراق، أو صنوبرية، أو نخيل، بتنويع عشوائي', 'التضاريس ITQ Terrain: تلال، أو جبال حادة، أو كثبان صحراوية باتجاه الرياح، أو أرض منبسطة، مع منطقة مستوية للمدينة في المنتصف، وحافة مرتفعة اختيارية، ومنسوب للمياه', 'توزيع تلقائي للأسطح: عشب، وصخر على المنحدرات، وثلج على القمم، ورمل عند المياه وفي الصحراء', 'المياه ITQ Water: بحيرة أو بحر من Spline مغلق، أو نهر بعرض تختاره، بحافة طبيعية أو رصيف حجري أو شاطئ رملي، مع العمق وقاع مرئي وشريط عشب', 'الأفق ITQ Horizon: خط سماء من مبانٍ بعيدة بارتفاعات متنوعة، وحزام أشجار عند حافة المدينة، وسلاسل جبال متتالية، وأرض حتى الجبال، على كامل الدائرة أو خلف الكاميرا فقط', 'زر خامات جاهزة Multi/Sub-Object لكل كائن (أسفلت، علامات، بردورة، رصيف، إنارة، أشجار، عشب، صخر، ثلج، رمل، ماء)'], use: 'من لوحة ITQAN في قسم City & Environment: حدّد Spline ثم اضغط «Road from Spline» أو «Water»، أو اضغط «Terrain & Mountains» أو «Horizon & City Edge». وتجدها أيضًا في Create ← Geometry ← ITQAN Tools.' },
  { icon: 'camera', title: 'أدوات الكاميرا وخطوط التكوين', kind: 'لوحة أدوات', desc: 'كاميرا من المنظور الحالي بارتفاع عين محدد، وتصحيح الخطوط الرأسية، ومقاسات عدسات ونِسب ريندر جاهزة، وخطوط تكوين داخل إطار الريندر.', params: ['إنشاء كاميرا من المنظور بارتفاع العين (160 سم افتراضيًا)', 'تصحيح رأسي (منظور نقطتين) وتسوية الكاميرا', 'البعد البؤري: 16 / 20 / 24 / 28 / 35 / 50 مم', 'نِسب الريندر: 16:9، 4:3، 3:2، 1:1، 4:5، 9:16 مع طول الضلع الأكبر', 'خطوط التكوين: الأثلاث، الشبكة الذهبية، التقاطع الذهبي، الأقطار، المثلثات الذهبية، المنتصف، الحلزون الذهبي، دوائر فيبوناتشي — يمكن الجمع بينها', 'قلب الخطوط أفقيًا ورأسيًا لوضع مركز الحلزون على العنصر المهم، وسماكة الخط ولونه'], use: 'افتح لوحة Camera من الأدوات. خطوط التكوين تُرسم في المنظور الحالي داخل إطار الريندر ولا تظهر في الصورة النهائية.' },
  { icon: 'shuffle', title: 'التوزيع العشوائي ITQ Randomizer', kind: 'لوحة أدوات', desc: 'تنويع الكائنات المحددة لتبدو طبيعية: الدوران والحجم والموضع وأرقام الخامات وإزاحة الخامة ولون الإطار.', params: ['دوران عشوائي حول المحاور الثلاثة', 'حجم عشوائي بين حدين، موحّد أو لكل محور', 'إزاحة الموضع', 'رقم خامة عشوائي وإزاحة UV عشوائية', 'بذرة عشوائية وتراجع (Undo) كامل'], use: 'حدّد مجموعة كائنات (أشجار، كراسٍ، كتب…) ثم اضبط القيم واضغط Apply.' },
  { icon: 'pencil', title: 'إعادة التسمية الجماعية', kind: 'لوحة أدوات', desc: 'تسمية الكائنات المحددة دفعة واحدة بالاسم والبادئة واللاحقة والترقيم، مع البحث والاستبدال وترتيب الترقيم.', params: ['اسم أساسي أو الإبقاء على الاسم الأصلي', 'بادئة ولاحقة وترقيم بعدد خانات محدد', 'بحث واستبدال', 'ترتيب الترقيم: حسب التحديد أو المحاور أو أبجديًا'], use: 'حدّد الكائنات وافتح لوحة Rename.' },
  { icon: 'wrench', title: 'أدوات المشهد', kind: 'لوحة أدوات', desc: 'أدوات يومية: إسقاط على الأرض أو السطح، نقطة الارتكاز، إعادة ضبط التحويلات، اختيار الكائنات بالخامة نفسها، الخرائط المفقودة، وحذف الطبقات الفارغة.', params: ['إسقاط الكائن على السطح الذي تحته', 'نقطة الارتكاز في أسفل المنتصف أو المنتصف', 'Reset XForm مع التحويل إلى Editable Poly', 'قائمة الخرائط المفقودة في نافذة Listener', 'حذف الطبقات الفارغة والكائنات بلا أوجه'], use: 'افتح لوحة Scene من الأدوات.' },
];

const STEPS = [
  'نزّل ملف الحزمة (.mzp).',
  'اسحب الملف وأفلته داخل منظور 3ds Max، أو من قائمة Scripting اختر Run Script واختره.',
  'تظهر لوحة ITQAN Tools ورسالة نجاح التثبيت. تُحمَّل الأدوات تلقائيًا في كل مرة تفتح فيها 3ds Max.',
  'لإضافة الأزرار إلى شريط الأدوات: Customize ← Customize User Interface ← Toolbars ← Category: ITQAN Tools، واسحب الأزرار إلى أي شريط.',
  'المعدِّل «ITQ Floor Generator» يظهر في قائمة المعدِّلات (Modifier List).',
  'مولّد المباني «ITQ Building» في Create ← Geometry ← ITQAN Tools، أو من زر Building Generator في لوحة ITQAN.',
  'أدوات المدينة والبيئة «ITQ Road / Terrain / Water / Horizon» في Create ← Geometry ← ITQAN Tools، أو من قسم City & Environment في لوحة ITQAN.',
];

async function postJson(url, body) {
  const r = await fetch(url, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  const ct = r.headers.get('content-type') || '';
  if (!r.ok) { const d = ct.includes('json') ? await r.json().catch(() => ({})) : {}; const e = new Error(d.error || 'تعذّر الاتصال بالخادم.'); e.data = d; throw e; }
  return ct.includes('json') ? r.json() : r.blob();
}

/* ---------- الحزمة الجاهزة ---------- */
export function renderMaxPlugins(body) {
  const ver = h('span', { class: 'muted' }, '');
  fetch('/api/plugins', { cache: 'no-store' }).then(r => r.json()).then(d => { ver.textContent = 'الإصدار ' + d.version; }).catch(() => { });
  const btn = h('button', { class: 'btn', type: 'button' }, ico('download', 18), 'تنزيل حزمة البلجنز (.mzp)');
  btn.onclick = async () => {
    btn.disabled = true;
    try {
      const blob = await postJson('/api/plugins', { token: licenseToken() });
      download(blob, 'ITQAN_Tools_Max.mzp');
      toast('تم التنزيل. اسحب الملف داخل 3ds Max لتثبيته.');
    } catch (e) { toast(e.message, true); }
    btn.disabled = false;
  };
  body.append(
    h('div', { class: 'panel pg-hero' },
      h('div', {}, h('h2', { style: { margin: '0 0 6px' } }, 'حزمة ITQAN Tools لـ 3ds Max'), h('p', { class: 'muted', style: { margin: 0 } }, 'بلجنز مكتوبة بـ MAXScript تعمل على 3ds Max من 2016 إلى 2027، مع Corona و V-Ray وأي ريندر. '), ver),
      btn),
    h('div', { class: 'pg-grid' }, ...READY.map(p => h('div', { class: 'panel pg-card' },
      h('div', { class: 'pg-card-h' }, ico(p.icon, 22), h('div', {}, h('b', {}, p.title), h('div', { class: 'muted', style: { fontSize: '12px' } }, p.kind))),
      h('p', {}, p.desc),
      h('ul', { class: 'pg-list' }, ...p.params.map(x => h('li', {}, x))),
      h('p', { class: 'muted', style: { fontSize: '13px', margin: 0 } }, h('b', {}, 'الاستخدام: '), p.use),
      h('small', { class: 'compat-chip' }, '✓ ', h('bdi', { dir: 'ltr' }, '3ds Max 2016 – 2027'))))),
    h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'طريقة التثبيت'), h('ol', { class: 'pg-list' }, ...STEPS.map(s => h('li', {}, s))),
      h('p', { class: 'muted', style: { margin: '8px 0 0', fontSize: '13px' } }, 'لإزالة الأدوات: افتح لوحة ITQAN واضغط Uninstall ثم أعد تشغيل 3ds Max. المشاهد التي استُخدم فيها مولّد الأرضيات تحتاج إلى وجود البلجن عند فتحها، فاحتفظ بالحزمة أو حوّل الأرضية إلى Editable Poly قبل مشاركة الملف.')));
}

/* ---------- مدير المشاريع ---------- */
const PM_FEATURES = [
  ['folder-open', 'مكتباتك كلها في لوحة واحدة', 'أضف مجلدات مكتباتك (موديلات، خامات إتقان، صور وخرائط، HDRI، IES، مشاهد ماكس، مكتبات .mat) فتظهر بصور مصغرة، مع شجرة المجلدات والمفضلة والأحدث استخدامًا.'],
  ['search', 'بحث بالعربية والإنجليزية', 'اكتب «كنبة» أو «sofa»، وصفِّ النتائج حسب النوع، وكبّر الصور المصغرة أو صغّرها.'],
  ['mouse-pointer-2', 'إدراج بضغطة أو بالسحب', 'نقرتان على الموديل لإدراجه (Merge لملفات ماكس، واستيراد FBX و OBJ، وتشغيل سكربت استيراد موديلات إتقان)، أو اسحبه إلى المنظور.'],
  ['palette', 'تطبيق الخامات مباشرة', 'خامات مكتبة إتقان تُبنى لـ Corona أو V-Ray حسب الريندر الحالي وتُطبّق على الكائنات المحددة، وأي صورة تصبح خامة بضغطة.'],
  ['sun', 'HDRI و IES بضغطة', 'اجعل أي HDRI خلفية المشهد وإضاءته، وطبّق ملف IES على الإضاءات المحددة أو أنشئ إضاءة جديدة به.'],
  ['search', 'الملفات المفقودة', 'افحص المشهد لترى كل الخرائط وملفات IES المستخدمة وحالتها، وأعد ربط المفقود منها تلقائيًا بالبحث في أي مجلد.'],
  ['folder-down', 'تجميع المشروع', 'انسخ كل ملفات المشهد إلى مجلد المشروع (maps و ies) وأعد توجيه المسارات واحفظ المشهد هناك، لتسليم المشروع أو نقله إلى جهاز آخر دون نقص.'],
  ['settings', 'مجلد المشروع', 'عيّن مجلد مشروع ماكس، أو أنشئ مجلداته القياسية بضغطة، وتنقّل بين مشاريعك الأخيرة من قائمة واحدة.'],
  ['panel-right', 'لوحة تفاصيل لكل عنصر', 'معاينة كبيرة مع النوع والحجم وتاريخ التعديل وأبعاد الصورة والمسار، وعرض شبكة أو قائمة، وترتيب بالاسم أو الأحدث أو الحجم أو النوع أو التقييم.'],
  ['tags', 'وسوم وتقييم ومجموعات', 'صنّف مكتبتك بوسوم (خشب، مطبخ…) وقيّم العناصر من نجمة إلى خمس، واجمع ما تحتاجه لكل مشروع في مجموعة باسمه، مع ملاحظة خاصة لكل عنصر. الوسوم مشتركة مع البرنامج المستقل.'],
  ['link', 'إدراج كمرجع XRef', 'أدرج مشاهد ماكس كمرجع XRef للمشهد أو لكائناته بدل دمجها، وأعد تسمية الملفات من داخل اللوحة دون أن تفقد وسومها ومفضلتها.'],
  ['git-branch', 'حفظ بالإصدارات ومسار الرندر', 'احفظ المشهد في مجلد scenes بإصدار جديد (v001، v002…) أو زِد رقم الإصدار بضغطة، واضبط مسار حفظ الرندر داخل المشروع تلقائيًا.'],
  ['bar-chart-3', 'معلومات المشهد', 'عدد الكائنات والمجسمات والأوجه والنقاط والإضاءات والكاميرات والخامات والمخفي ومراجع XRef، والوحدات والريندر وحجم الملف.'],
  ['file-archive', 'أدوات المسارات والأرشفة', 'حدد الكائنات التي تستخدم أي خريطة، ووجّه الملفات إلى مجلد آخر، واجعل المسارات نسبية للمشروع أو كاملة، وأرشف المشهد بكل ملفاته في ZIP واحد دون أن يتغير مشهدك المفتوح.'],
];
export function renderProjectManager(body) {
  const ver = h('span', { class: 'muted' }, '');
  fetch('/api/plugins', { cache: 'no-store' }).then(r => r.json()).then(d => { if (d.pm) ver.textContent = 'الإصدار ' + d.pm; }).catch(() => { });
  const btn = h('button', { class: 'btn', type: 'button' }, ico('download', 18), 'تنزيل مدير المشاريع (.mzp)');
  btn.onclick = async () => {
    btn.disabled = true;
    try { const blob = await postJson('/api/plugins', { token: licenseToken(), pack: 'pm' }); download(blob, 'ITQAN_ProjectManager.mzp'); toast('تم التنزيل. اسحب الملف داخل 3ds Max لتثبيته.'); }
    catch (e) { toast(e.message, true); }
    btn.disabled = false;
  };
  body.append(
    h('div', { class: 'panel pg-hero' },
      h('div', {}, h('h2', { style: { margin: '0 0 6px' } }, 'مدير المشاريع — ITQAN Project Manager'), h('p', { class: 'muted', style: { margin: 0 } }, 'لوحة تُثبَّت داخل 3ds Max من 2025 إلى 2027، بواجهة عربية (أو إنجليزية)، وتعمل مع Corona و V-Ray. '), ver),
      btn),
    pmAppPanel(),
    h('div', { class: 'pm-shots' }, h('img', { src: '/assets/img/pm-library.jpg', alt: 'تبويب المكتبة', loading: 'lazy' }), h('img', { src: '/assets/img/pm-scene.jpg', alt: 'تبويب المشهد والمشروع', loading: 'lazy' })),
    h('div', { class: 'pg-grid' }, ...PM_FEATURES.map(([ic, t, d]) => h('div', { class: 'panel pg-card' }, h('div', { class: 'pg-card-h' }, ico(ic, 22), h('b', {}, t)), h('p', { style: { margin: '6px 0 0' } }, d)))),
    h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'التثبيت والتفعيل'), h('ol', { class: 'pg-list' },
      h('li', {}, 'نزّل الملف واسحبه داخل منظور 3ds Max، أو افتحه من Scripting ← Run Script.'),
      h('li', {}, 'تظهر اللوحة وتطلب كود الاشتراك أول مرة. الكود يعمل على عدد الأجهزة المحدد في اشتراكك.'),
      h('li', {}, 'أضف مجلدات مكتباتك من زر «+». ويُستحسن إضافة مجلد مكتبة إتقان (ITQAN_Materials) الذي تحفظ فيه الخامات والموديلات من الموقع.'),
      h('li', {}, 'لفتحها لاحقًا: Customize ← Customize User Interface ← Toolbars ← Category: ITQAN Tools ← Project Manager، واسحب الزر إلى أي شريط.')),
      h('p', { class: 'muted', style: { margin: '8px 0 0', fontSize: '13px' } }, 'يتحقق من الاشتراك عبر الإنترنت مرة كل 12 ساعة، ويستمر في العمل دون إنترنت لعدة أيام. يعمل على 3ds Max من 2025 إلى 2027 (Python 3 و PySide6 مضمّنان فيها)، ولا يعمل على الإصدارات الأقدم لأنها لا تحتوي عليهما.')));
}

function pmAppPanel() {
  const av = CONFIG.pmApp?.available;
  const btn = h('button', { class: 'btn', type: 'button', disabled: !av }, ico('download', 18), av ? 'تنزيل البرنامج لويندوز' : 'قريبًا');
  btn.onclick = async () => {
    btn.disabled = true;
    try { const d = await postJson('/api/plugins', { token: licenseToken(), pack: 'pm-app' }); window.location.href = d.url; toast('بدأ التنزيل. شغّل ملف التثبيت ثم أدخل كودك عند أول تشغيل.', false, 7000); }
    catch (e) { toast(e.message, true); }
    btn.disabled = false;
  };
  return h('div', { class: 'panel pg-hero' },
    h('div', {}, h('h3', { style: { margin: '0 0 6px' } }, 'البرنامج المستقل لويندوز' + (CONFIG.pmApp?.version ? ' — الإصدار ' + CONFIG.pmApp.version : '')),
      h('p', { class: 'muted', style: { margin: 0 } }, 'يعمل دون فتح 3ds Max: فهرس دائم وبحث لحظي في مكتباتك الضخمة، ووسوم وتصنيفات خاصة بك، والبحث عن المكررات، وإعادة التسمية الجماعية، وصفحة لمشاريعك تقرأ ملفات ماكس وتكتشف الملفات المفقودة دون فتحها وتؤرشف المشروع في ZIP. ويرسل أي عنصر إلى 3ds Max المفتوح بضغطة، أو اسحبه إلى أي برنامج. الكود نفسه يعمل في البرنامج وفي اللوحة داخل ماكس.'),
      h('p', { class: 'compat-line', style: { marginTop: '8px' } }, h('b', {}, 'يعمل على: '), 'Windows 10 / 11 (64-bit) — والإدراج المباشر في 3ds Max من 2025 إلى 2027')),
    btn);
}

/* ---------- مصنع البلجنز ---------- */
const TYPE_OPTS = [['', 'تلقائي'], ['modifier', 'معدِّل يغيّر الشكل'], ['deform', 'معدِّل تشويه'], ['object', 'كائن بارامتري'], ['tool', 'لوحة أدوات']];
const TYPE_AR = { modifier: 'معدِّل (simpleMeshMod) — يظهر في قائمة المعدِّلات', deform: 'معدِّل تشويه (simpleMod) — يظهر في قائمة المعدِّلات', object: 'كائن بارامتري (simpleObject) — في Create ← Geometry ← ITQAN Tools', tool: 'لوحة أدوات مع زر في شريط الأدوات (macroScript)' };
const KIND_OPTS = [['float', 'رقم عشري'], ['integer', 'عدد صحيح'], ['worldUnits', 'مسافة'], ['percent', 'نسبة ٪'], ['angle', 'زاوية'], ['boolean', 'تفعيل/إيقاف'], ['list', 'قائمة اختيار'], ['color', 'لون']];
const EXAMPLES = [
  'مولّد أسقف معلقة جبس بورد بفتحات سبوتات قابلة للتحكم في عددها وقطرها والمسافات بينها وعمق الكرانيش',
  'مولّد ستائر (Curtains) بعدد طيات وعمقها وارتفاع الستارة وفتحها من الجانبين',
  'معدِّل يحوّل أي سطح إلى تكسية حجر أو طوب بأحجام عشوائية وفواصل ومونة',
  'كائن سلم بارامتري: عدد الدرجات، القائمة والنائمة، العرض، البسطة، الدرابزين',
  'أداة توزيع كائنات على سطح محدد (Scatter) بعدد وكثافة ودوران وحجم عشوائي وتجنّب التداخل',
  'معدِّل بلاطات خارجية (Pavers) بأنماط: متعامد، متداخل، شبكة سمكة، مع حواف مشطوفة',
];
const STORE = 'itq-pm-projects';
const loadProjects = () => { try { return JSON.parse(localStorage.getItem(STORE) || '[]'); } catch { return []; } };
const saveProjects = (a) => { try { localStorage.setItem(STORE, JSON.stringify(a.slice(0, 20))); } catch { toast('تعذّر الحفظ في المتصفح (المساحة ممتلئة).', true); } };

function mzpFor(spec, code) {
  const cls = spec.className || 'ITQ_Plugin';
  const file = cls + '.ms';
  const run = ['name "' + (spec.name || cls).replace(/"/g, '') + '"', 'version 1.0', 'extract to "$userScripts\\ITQAN\\Custom\\"', `run "$userScripts\\ITQAN\\Custom\\${cls}_install.ms"`, `drop "$userScripts\\ITQAN\\Custom\\${cls}_install.ms"`, 'clear temp on MAX exit'].join('\r\n') + '\r\n';
  const nm = (spec.name || cls).replace(/["\\]/g, ''), where = spec.type === 'tool' ? 'Customize User Interface > Toolbars > Category: ITQAN Tools' : spec.type === 'object' ? 'Create panel > Geometry > ITQAN Tools' : 'Modifier List';
  const inst = [
    `-- ITQAN Tools | installer for ${nm}`, '-- Supported: 3ds Max 2020 - 2027', '(', '	try (if heapSize < 536870912 then heapSize = 536870912) catch ()',
    String.raw`	local s = (getDir #userStartupScripts) + "\\ITQ_Custom_` + cls + '.ms"',
    '	local f = createFile s',
    String.raw`	format "try (if heapSize < 536870912 then heapSize = 536870912) catch ()\n" to:f`,
    String.raw`	format "fileIn ((getDir #userScripts) + \"\\\\ITQAN\\\\Custom\\\\` + file + String.raw`\")\n" to:f`,
    '	close f',
    String.raw`	fileIn ((getDir #userScripts) + "\\ITQAN\\Custom\\` + file + '")',
    `	messageBox "${nm} installed.\\n${where}" title:"ITQAN Tools"`, ')', ''].join('\r\n');
  return { run, inst, file, cls };
}

export function renderPluginMaker(body) {
  let spec = null, code = '', desc = '', projId = null;
  const usage = h('span', { class: 'muted', style: { fontSize: '13px' } });
  const showUsage = (d) => { if (d?.limit) usage.textContent = `المستخدم اليوم: ${d.used} من ${d.limit} وحدة`; };

  // الخطوة 1: الوصف
  const ta = h('textarea', { class: 'input', rows: 4, placeholder: 'صِف البلجن الذي تريده بالتفصيل: ماذا يفعل، وما الإعدادات التي تريد التحكم فيها…' });
  const typeSeg = seg(TYPE_OPTS, '', () => { });
  const exRow = h('div', { class: 'chips' }, ...EXAMPLES.map(x => { const b = h('button', { type: 'button', class: 'chip' }, x.length > 46 ? x.slice(0, 46) + '…' : x); b.title = x; b.onclick = () => { ta.value = x; }; return b; }));
  const specBtn = h('button', { class: 'btn', type: 'button' }, ico('sparkles', 16), 'اقتراح المعاملات');

  const specBox = h('div', { class: 'panel hidden' });
  const codeBox = h('div', { class: 'panel hidden' });
  const projBox = h('div', { class: 'panel' });

  async function call(payload, btn) {
    const old = btn?.innerHTML; if (btn) { btn.disabled = true; btn.innerHTML = 'جارٍ العمل… قد يستغرق دقيقة'; }
    try { const d = await postJson('/api/plugin-gen', { ...payload, token: licenseToken() }); showUsage(d); return d; }
    catch (e) { toast(e.message, true); return null; }
    finally { if (btn) { btn.disabled = false; btn.innerHTML = old; } }
  }

  specBtn.onclick = async () => {
    desc = ta.value.trim();
    if (desc.length < 8) return toast('اكتب وصفًا أوضح للبلجن.', true);
    const d = await call({ step: 'spec', description: desc, type: typeSeg.value }, specBtn);
    if (!d) return;
    spec = d.spec; code = ''; projId = null; drawSpec(); codeBox.classList.add('hidden');
    specBox.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };

  // الخطوة 2: مراجعة المعاملات
  function paramRow(p, i) {
    const inp = (v, attrs = {}) => { const e = h('input', { class: 'input', value: v ?? '', ...attrs }); return e; };
    const lab = inp(p.label, { dir: 'ltr', placeholder: 'UI label' }); lab.oninput = () => p.label = lab.value;
    const ar = inp(p.label_ar, { placeholder: 'الاسم بالعربية' }); ar.oninput = () => p.label_ar = ar.value;
    const kind = select(KIND_OPTS, p.kind); kind.onchange = () => { p.kind = kind.value; drawSpec(); };
    const def = inp(Array.isArray(p.default) ? p.default.join(',') : p.default, { dir: 'ltr', placeholder: 'الافتراضي' });
    def.oninput = () => { const v = def.value.trim(); p.default = p.kind === 'boolean' ? /^(1|true|yes|نعم)$/i.test(v) : p.kind === 'color' || p.kind === 'list' ? v : (Number(v) || 0); };
    const mn = inp(p.min, { type: 'number', dir: 'ltr', placeholder: 'أدنى' }); mn.oninput = () => p.min = mn.value === '' ? undefined : +mn.value;
    const mx = inp(p.max, { type: 'number', dir: 'ltr', placeholder: 'أعلى' }); mx.oninput = () => p.max = mx.value === '' ? undefined : +mx.value;
    const grp = inp(p.group, { dir: 'ltr', placeholder: 'Group' }); grp.oninput = () => p.group = grp.value;
    const items = p.kind === 'list' ? (() => { const e = inp((p.items || []).join(' | '), { dir: 'ltr', placeholder: 'Item 1 | Item 2' }); e.oninput = () => p.items = e.value.split('|').map(s => s.trim()).filter(Boolean); return e; })() : null;
    const del = h('button', { type: 'button', class: 'btn light sm', title: 'حذف' }, ico('trash-2', 15)); del.onclick = () => { spec.params.splice(i, 1); drawSpec(); };
    const up = h('button', { type: 'button', class: 'btn light sm', title: 'لأعلى' }, ico('arrow-up', 15)); up.onclick = () => { if (i > 0) { [spec.params[i - 1], spec.params[i]] = [spec.params[i], spec.params[i - 1]]; drawSpec(); } };
    const rangeless = ['boolean', 'list', 'color'].includes(p.kind);
    return h('div', { class: 'pm-row' }, ar, lab, kind, def, rangeless ? (items || h('span')) : mn, rangeless ? h('span') : mx, grp, h('div', { class: 'pm-act' }, up, del));
  }
  function drawSpec() {
    specBox.classList.remove('hidden'); specBox.innerHTML = '';
    const nm = h('input', { class: 'input', dir: 'ltr', value: spec.name }); nm.oninput = () => spec.name = nm.value;
    const tp = select(TYPE_OPTS.slice(1), spec.type); tp.onchange = () => { spec.type = tp.value; drawSpec(); };
    const add = h('button', { type: 'button', class: 'btn light sm' }, ico('plus', 15), 'إضافة معامل');
    add.onclick = () => { spec.params.push({ id: 'param' + (spec.params.length + 1), label: 'New param', label_ar: '', kind: 'float', default: 0, min: 0, max: 100, group: spec.params.at(-1)?.group || 'Parameters' }); drawSpec(); };
    const build = h('button', { type: 'button', class: 'btn' }, ico('factory', 16), code ? 'إعادة بناء البلجن بالمعاملات الحالية' : 'بناء البلجن');
    build.onclick = async () => {
      spec.params.forEach(p => { if (!/^[a-z_]\w*$/i.test(p.id)) p.id = String(p.label || 'param').replace(/[^\w]/g, '') || 'param'; });
      const d = await call({ step: 'code', description: desc, spec }, build);
      if (!d) return;
      spec = d.spec; setCode(d.code, d.lint); saveCurrent();
    };
    specBox.append(...[
      h('h3', { style: { marginTop: 0 } }, '٢. راجِع المعاملات وعدّلها'),
      spec.summary_ar ? h('p', {}, spec.summary_ar) : null,
      h('div', { class: 'opts' }, h('label', { class: 'field' }, h('span', {}, 'اسم البلجن'), nm), h('label', { class: 'field' }, h('span', {}, 'النوع'), tp)),
      h('p', { class: 'muted', style: { fontSize: '13px' } }, TYPE_AR[spec.type] || ''),
      h('div', { class: 'pm-row pm-head' }, ...['الاسم', 'اسم الواجهة', 'النوع', 'الافتراضي', 'أدنى / العناصر', 'أعلى', 'المجموعة', ''].map(x => h('span', {}, x))),
      ...spec.params.map(paramRow),
      h('div', { class: 'row', style: { marginTop: '10px', gap: '8px', flexWrap: 'wrap' } }, add, build),
      spec.notes_ar?.length ? h('ul', { class: 'pg-list muted', style: { fontSize: '13px' } }, ...spec.notes_ar.map(n => h('li', {}, n))) : null].filter(Boolean));
  }

  // الخطوة 3: الكود والتنزيل والإصلاح
  const codeTa = h('textarea', { class: 'input pm-code', dir: 'ltr', spellcheck: 'false', rows: 22 });
  const lintBox = h('div');
  codeTa.oninput = () => { code = codeTa.value; drawLint(lintMaxScript(code)); };
  function drawLint(l) {
    lintBox.innerHTML = '';
    if (!l) return;
    if (l.ok && !l.warnings.length) { lintBox.append(h('div', { class: 'note ok' }, 'الفحص الآلي: لا توجد أخطاء ظاهرة. جرّبه في 3ds Max.')); return; }
    lintBox.append(h('div', { class: 'note ' + (l.ok ? 'warn' : 'err') },
      h('b', {}, l.ok ? 'ملاحظات الفحص الآلي:' : 'أخطاء وجدها الفحص الآلي (استخدم «إصلاح» أو أعد البناء):'),
      h('ul', { class: 'pg-list' }, ...[...l.errors, ...l.warnings].map(e => h('li', {}, `السطر ${e.line}: ${e.msg}`)))));
  }
  function setCode(c, lint) { code = c; codeTa.value = c; drawLint(lint || lintMaxScript(c)); drawCode(); }
  function saveCurrent() {
    const a = loadProjects();
    const rec = { id: projId || Date.now().toString(36), name: spec.name, desc, spec, code, at: new Date().toISOString() };
    projId = rec.id;
    const i = a.findIndex(x => x.id === rec.id); if (i >= 0) a.splice(i, 1);
    a.unshift(rec); saveProjects(a); drawProjects();
  }
  const errTa = h('textarea', { class: 'input', dir: 'ltr', rows: 3, placeholder: '-- Error occurred in … (الصق رسالة الخطأ من 3ds Max أو من نافذة MAXScript Listener)' });
  const chTa = h('textarea', { class: 'input', rows: 3, placeholder: 'مثال: أضف خيار شطف حواف الألواح بمقدار قابل للتحكم' });
  function drawCode() {
    codeBox.classList.remove('hidden'); codeBox.innerHTML = '';
    const dlMs = h('button', { type: 'button', class: 'btn light sm' }, ico('file-code', 15), 'تنزيل ملف .ms');
    dlMs.onclick = () => download(new Blob([code.replace(/\r?\n/g, '\r\n')], { type: 'text/plain' }), (spec.className || 'ITQ_Plugin') + '.ms');
    const dlMzp = h('button', { type: 'button', class: 'btn' }, ico('package', 15), 'تنزيل حزمة التثبيت (.mzp)');
    dlMzp.onclick = async () => {
      const JSZip = await libs.jszip(), z = new JSZip(), m = mzpFor(spec, code);
      z.file('mzp.run', m.run); z.file(m.file, code.replace(/\r?\n/g, '\r\n')); z.file(m.cls + '_install.ms', m.inst);
      download(await z.generateAsync({ type: 'blob' }), m.cls + '.mzp');
    };
    const cp = h('button', { type: 'button', class: 'btn light sm' }, ico('copy', 15), 'نسخ الكود');
    cp.onclick = () => navigator.clipboard.writeText(code).then(() => toast('تم النسخ.'));
    const fixBtn = h('button', { type: 'button', class: 'btn light sm' }, ico('bug', 15), 'إصلاح الخطأ');
    fixBtn.onclick = async () => {
      if (!errTa.value.trim()) return toast('الصق رسالة الخطأ أولًا.', true);
      const d = await call({ step: 'fix', spec, code, error: errTa.value }, fixBtn);
      if (d) { setCode(d.code, d.lint); errTa.value = ''; saveCurrent(); toast('تم تحديث الكود. نزّله وجرّبه مرة أخرى.'); }
    };
    const chBtn = h('button', { type: 'button', class: 'btn light sm' }, ico('wand-sparkles', 15), 'تطبيق التعديل');
    chBtn.onclick = async () => {
      if (!chTa.value.trim()) return toast('اكتب التعديل المطلوب.', true);
      const d = await call({ step: 'change', spec, code, change: chTa.value }, chBtn);
      if (d) { setCode(d.code, d.lint); chTa.value = ''; saveCurrent(); toast('تم تطبيق التعديل.'); }
    };
    codeBox.append(
      h('h3', { style: { marginTop: 0 } }, '٣. البلجن جاهز'),
      h('div', { class: 'row', style: { gap: '8px', flexWrap: 'wrap' } }, dlMzp, dlMs, cp),
      h('p', { class: 'muted', style: { fontSize: '13px' } }, 'اسحب ملف .mzp داخل 3ds Max لتثبيته؛ يُحمَّل تلقائيًا عند كل تشغيل. ' + (TYPE_AR[spec.type] || '')),
      lintBox,
      h('details', {}, h('summary', {}, 'عرض الكود وتحريره يدويًا'), codeTa),
      h('div', { class: 'pm-two' },
        h('div', {}, h('b', {}, 'ظهر خطأ في 3ds Max؟'), h('p', { class: 'muted', style: { fontSize: '13px', margin: '4px 0' } }, 'انسخ رسالة الخطأ كاملة (مع رقم السطر) والصقها هنا.'), errTa, fixBtn),
        h('div', {}, h('b', {}, 'تريد تعديلًا أو إضافة؟'), h('p', { class: 'muted', style: { fontSize: '13px', margin: '4px 0' } }, 'اكتب ما تريد تغييره، ويُعدَّل البلجن مع الحفاظ على معرّفه فتبقى المشاهد القديمة تعمل.'), chTa, chBtn)));
  }

  function drawProjects() {
    const a = loadProjects();
    projBox.innerHTML = '';
    projBox.append(h('h3', { style: { marginTop: 0 } }, 'بلجنزي'));
    if (!a.length) { projBox.append(h('p', { class: 'muted' }, 'تُحفظ البلجنز التي تبنيها هنا في متصفحك لتعود إليها وتعدّلها.')); return; }
    for (const p of a) {
      const open = h('button', { type: 'button', class: 'btn light sm' }, 'فتح');
      open.onclick = () => { spec = p.spec; code = p.code; desc = p.desc; projId = p.id; ta.value = desc; drawSpec(); if (code) setCode(code); codeBox.scrollIntoView({ behavior: 'smooth' }); };
      const del = h('button', { type: 'button', class: 'btn light sm' }, ico('trash-2', 14));
      del.onclick = () => { if (confirm('حذف هذا البلجن من القائمة؟')) { saveProjects(loadProjects().filter(x => x.id !== p.id)); drawProjects(); } };
      projBox.append(h('div', { class: 'pm-proj', style: { gridTemplateColumns: '1fr auto auto auto' } },
        h('div', {}, h('b', { dir: 'ltr' }, p.name), h('div', { class: 'muted', style: { fontSize: '12px' } }, p.desc.slice(0, 90))),
        h('span', { class: 'muted', style: { fontSize: '12px' } }, new Date(p.at).toLocaleDateString('ar-EG-u-nu-latn')), open, del));
    }
  }

  body.append(
    h('div', { class: 'panel' },
      h('div', { class: 'row', style: { justifyContent: 'space-between', alignItems: 'center' } }, h('h3', { style: { margin: 0 } }, '١. صِف البلجن'), usage),
      h('p', { class: 'muted' }, 'يُبنى البلجن كأداة كاملة: كل ما قد تحتاج إلى تغييره يصبح معاملًا في لوحة الإعدادات داخل 3ds Max، فتعدّله في أي وقت دون العودة إلى هنا.'),
      ta, h('div', { style: { margin: '10px 0' } }, h('span', { class: 'muted', style: { fontSize: '13px' } }, 'نوع البلجن: '), typeSeg),
      h('div', { class: 'muted', style: { fontSize: '13px', marginBottom: '6px' } }, 'أمثلة:'), exRow,
      h('div', { style: { marginTop: '12px' } }, specBtn)),
    specBox, codeBox, projBox,
    h('p', { class: 'muted', style: { fontSize: '13px' } }, 'الكود الناتج يُفحص آليًا قبل التسليم، لكن جرّبه أولًا على مشهد تجريبي. البلجنز المعقدة جدًا قد تحتاج إلى جولة إصلاح أو اثنتين.'));
  drawProjects();
}
