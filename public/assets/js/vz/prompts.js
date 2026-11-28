// مكتبة البرومبتات في استوديو Viz: آلاف البرومبتات المنظمة حسب الأداة ونوع الفراغ والطراز والوقت،
// ولكل برومبت ثلاثة مستويات إبداع، وتُضاف إليها شروط أساسية ثابتة لكل أداة عند التنفيذ.

export const LEVELS = [
  ['conservative', 'محافظ', 'يحافظ على كل معالم الأصل ويغيّر المطلوب فقط'],
  ['balanced', 'متوسط', 'يحافظ على التصميم ويضيف تفاصيل ولمسات واقعية'],
  ['creative', 'إبداعي', 'يعيد التصميم على نفس الفكرة والخطوط الرئيسية'],
];
export const LEVEL_TEXT = {
  conservative: 'CREATIVITY: NONE. Preserve the source exactly: identical camera position, lens, perspective, framing and composition; identical architecture, geometry, proportions, openings and layout; every object stays in the same place with the same shape, size and color. Change only what is explicitly requested.',
  balanced: 'CREATIVITY: MODERATE. Keep the design intent, layout, camera, proportions and all main elements recognizable and in place. You may refine materials, add tasteful realistic details (decor, plants, textiles, lighting accents, life) and improve composition subtly, without redesigning.',
  creative: 'CREATIVITY: HIGH. Reimagine the scene freely while keeping the core concept, massing, main lines and overall composition of the source. New materials, styling, details, lighting and atmosphere are welcome, as long as the result clearly evolves from the original idea.',
};
const NO_TEXT = 'No text, labels, watermarks, logos or signatures. Physically plausible, high-end architectural photography quality.';
// قواعد الواقعية ضد «هلوسة» النماذج: سيارات وأشخاص وأشجار حقيقية، وخطوط مستقيمة، وعدم اختراع ما لا يقنع
export const GUARD = 'REALISM RULES (mandatory): every object must be a real, correctly built, physically plausible object at true real-world scale. Vehicles must look like real production cars: correct proportions, symmetric body, four round wheels touching the ground, proper headlights, mirrors and windows; never melted, merged, bent, stretched or half-formed. People must have natural anatomy and poses (one head, two arms, two legs, five fingers per hand), realistic clothing and undistorted faces. Trees and plants must have natural branching and real leaves. Keep straight architectural lines straight and verticals vertical, with one consistent perspective, light direction and shadow logic. No duplicated, floating, cut-off or morphing objects, no gibberish text or fake signage, no smeared textures or AI artifacts. If something cannot be rendered convincingly, keep it simple or softly out of focus in the distance, or leave it out, instead of inventing details.';
export const GUARD_SHORT = 'Realism: real correctly-built cars (four round wheels, symmetric), natural people anatomy, natural trees, straight lines, consistent perspective and shadows; no melted, merged or morphing objects, no gibberish text, no AI artifacts; leave out anything that cannot look real.';
const KEEP_OBJECTS = 'Keep every existing vehicle, person, tree and object exactly where it is, with the same type, model, color and size; only make them look more real and detailed. Do not add new objects that are not in the source.';
const PRESERVE_TOOLS = ['realism', 'edit', 'atmos', 'material', 'inpaint', 'declutter', 'mood', 'upscale', 'render'];

/* ---------------- الأدوات ---------------- */
// need: image = تحتاج صورة مصدر، mask = تحديد جزء، ref = صورة مرجعية مطلوبة
export const IMAGE_TOOLS = [
  { id: 'render', ar: 'من الفيوبورت أو الاسكتش إلى ريندر', icon: 'wand-sparkles', need: 'image', ess: 'The source is a 3D viewport capture, clay/white model, line drawing or sketch of an architectural design. Turn it into a finished photorealistic architectural visualization: realistic materials, global illumination, soft shadows, reflections and depth. Follow its lines, proportions, openings and composition exactly as the design.' },
  { id: 'realism', ar: 'تحسين الواقعية', icon: 'sparkles', need: 'image', ess: 'The source is a 3D render. Transform it into a professional photorealistic architectural photograph shot on a full-frame camera with a high-quality lens: accurate global illumination, natural light falloff, realistic reflections and glossiness, rich material micro-detail, subtle imperfections, realistic vegetation and fabrics.' },
  { id: 'edit', ar: 'تحرير حر للصورة', icon: 'image', need: 'image', ess: 'Edit this architectural image as instructed.' },
  { id: 'inpaint', ar: 'تعديل جزء محدد', icon: 'paintbrush', need: 'image', mask: true, ess: 'Apply the change only inside the marked region, blending seamlessly with the surrounding perspective, lighting, shadows and reflections. Everything outside the region must stay pixel-identical.' },
  { id: 'atmos', ar: 'الوقت والجو والإضاءة', icon: 'sun', need: 'image', ess: 'Change ONLY the time of day, weather and lighting atmosphere as described: sky, sun direction, shadows, artificial lights, reflections and color grading. Do not change the design, materials or objects.' },
  { id: 'style', ar: 'تغيير الطراز', icon: 'palette', need: 'image', ess: 'Restyle this space in the described design style through materials, colors, furniture style, decor and lighting, keeping the room architecture, openings and camera.' },
  { id: 'material', ar: 'تغيير الخامات', icon: 'layers', need: 'image', ess: 'Change the materials as described with realistic scale, texture, reflections and correct perspective mapping; keep shapes, objects and lighting.' },
  { id: 'staging', ar: 'تأثيث فراغ فارغ', icon: 'armchair', need: 'image', ess: 'The source shows an empty or unfinished interior. Furnish and decorate it realistically in the described style with correctly scaled furniture placed according to the room function, plausible circulation, rugs, lighting fixtures, art and plants. Keep walls, windows, doors, floor and ceiling as they are.' },
  { id: 'declutter', ar: 'تنظيف المشهد', icon: 'eraser', need: 'image', ess: 'Remove clutter, temporary objects, construction debris, cables, people and distractions, and reconstruct the hidden surfaces realistically. Keep the architecture, furniture that belongs to the design and the lighting.' },
  { id: 'people', ar: 'إضافة أشخاص وحياة', icon: 'users', need: 'image', ess: 'Add life to the scene as described (people, activity, plants, cars or animals) with correct scale, perspective, lighting, shadows and natural poses, placed where they make sense in the architecture. Do not change the architecture.' },
  { id: 'landscape', ar: 'لاندسكيب وتنسيق خارجي', icon: 'trees', need: 'image', ess: 'Design or enhance the exterior landscape as described: planting, trees, lawns, paving, water features, outdoor furniture and landscape lighting, realistic for the climate, keeping the building unchanged.' },
  { id: 'mood', ar: 'مطابقة أجواء صورة مرجعية', icon: 'contrast', need: 'image', ref: true, ess: 'Transfer the lighting, color grading, atmosphere and mood of the reference image(s) onto the source image, keeping the source architecture, layout and objects.' },
  { id: 'views', ar: 'زاوية أخرى لنفس الفراغ', icon: 'rotate-3d', need: 'image', ess: 'Show the same space and design from a new camera viewpoint as described, keeping every material, furniture piece, color and lighting consistent with the source so both images clearly depict the same project.' },
  { id: 'plan', ar: 'من المسقط إلى ريندر', icon: 'map', need: 'image', ess: 'The source is a 2D architectural floor plan. Produce the described visualization of exactly this plan: same walls, rooms, openings and furniture layout, with realistic materials and soft shadows.' },
  { id: 'elevation', ar: 'تلوين الواجهات والقطاعات', icon: 'building-2', need: 'image', ess: 'The source is an architectural elevation or section drawing. Render it as the described presentation image with realistic materials, glazing reflections, shadows, sky and entourage, following the drawing exactly.' },
  { id: 'pano', ar: 'بانوراما 360', icon: 'globe', need: 'image', ess: 'Create a seamless 360-degree equirectangular panorama (2:1) of the same space and design as the source, continuing materials, lighting and style consistently in every direction, with straight verticals and no seams.' },
  { id: 'create', ar: 'إنشاء صورة من النص', icon: 'pencil', need: '', ess: 'Create a photorealistic architectural visualization as described.' },
  { id: 'upscale', ar: 'توضيح وتكبير', icon: 'scan', need: 'image', ess: 'Recreate this exact image at a higher resolution with sharper, cleaner, more detailed textures and edges; remove noise, blur and compression artifacts. Do not change content, colors, lighting or composition.' },
];
export const TOOL_BY = Object.fromEntries(IMAGE_TOOLS.map(t => [t.id, t]));

/* ---------------- البيانات المكوِّنة للمكتبة ---------------- */
export const SPACES = [
  ['living', 'غرفة معيشة', 'living room', 'in'], ['majlis', 'مجلس عربي', 'Arabic majlis reception room', 'in'], ['bedroom', 'غرفة نوم رئيسية', 'master bedroom', 'in'], ['kids', 'غرفة أطفال', "children's bedroom", 'in'],
  ['kitchen', 'مطبخ', 'kitchen', 'in'], ['dining', 'غرفة طعام', 'dining room', 'in'], ['bath', 'حمام', 'bathroom', 'in'], ['dressing', 'غرفة ملابس', 'walk-in dressing room', 'in'],
  ['office', 'مكتب منزلي', 'home office', 'in'], ['workplace', 'مكاتب شركة', 'open-plan corporate office', 'in'], ['meeting', 'قاعة اجتماعات', 'meeting room', 'in'], ['lobby', 'لوبي فندق', 'hotel lobby', 'in'],
  ['restaurant', 'مطعم', 'restaurant interior', 'in'], ['cafe', 'كافيه', 'specialty coffee shop', 'in'], ['retail', 'محل تجاري', 'retail store', 'in'], ['clinic', 'عيادة', 'medical clinic', 'in'],
  ['gym', 'نادٍ رياضي', 'fitness gym', 'in'], ['classroom', 'فصل دراسي', 'classroom', 'in'], ['mosque-in', 'مصلى ومسجد (داخلي)', 'mosque prayer hall interior', 'in'], ['salon', 'صالون تجميل', 'beauty salon', 'in'],
  ['villa', 'فيلا سكنية', 'modern residential villa exterior', 'out'], ['tower', 'برج سكني', 'residential high-rise tower', 'out'], ['commercial', 'مبنى تجاري وإداري', 'commercial office building', 'out'], ['mall', 'مول تجاري', 'shopping mall facade', 'out'],
  ['hotel', 'منتجع وفندق', 'resort hotel', 'out'], ['mosque', 'مسجد', 'mosque exterior', 'out'], ['school', 'مدرسة', 'school campus', 'out'], ['hospital', 'مستشفى', 'hospital building', 'out'],
  ['garden', 'حديقة منزلية', 'private garden and backyard', 'out'], ['pool', 'مسبح خارجي', 'outdoor swimming pool area', 'out'], ['street', 'شارع وواجهات', 'urban street with facades', 'out'], ['aerial', 'منظور جوي لمشروع', 'aerial view of a masterplan', 'out'],
];
export const STYLES = [
  ['modern', 'مودرن', 'modern minimalist'], ['contemporary', 'معاصر', 'contemporary luxury'], ['neoclassic', 'نيوكلاسيك', 'neoclassical with moldings and marble'], ['classic', 'كلاسيكي فاخر', 'classic luxury with gold accents and ornate details'],
  ['scandi', 'اسكندنافي', 'Scandinavian with light oak and soft neutrals'], ['japandi', 'جابندي', 'Japandi calm natural wood and stone'], ['industrial', 'صناعي', 'industrial with exposed concrete, brick and black metal'], ['boho', 'بوهو', 'bohemian with rattan, textiles and plants'],
  ['najdi', 'نجدي تراثي', 'traditional Najdi Saudi with mud-plaster, triangular openings and palm wood'], ['hijazi', 'حجازي', 'traditional Hijazi with wooden rawasheen screens'], ['islamic', 'إسلامي معاصر', 'contemporary Islamic with geometric patterns and arches'], ['andalusian', 'أندلسي', 'Andalusian with zellige tiles and arches'],
  ['mediterranean', 'متوسطي', 'Mediterranean with white plaster, terracotta and arches'], ['wabisabi', 'وابي سابي', 'wabi-sabi with textured plaster and raw materials'], ['artdeco', 'آرت ديكو', 'Art Deco with brass, geometric patterns and velvet'], ['midcentury', 'منتصف القرن', 'mid-century modern with walnut and bold accents'],
  ['luxury-dark', 'فاخر داكن', 'dark moody luxury with black marble and warm lighting'], ['coastal', 'ساحلي', 'coastal with light blues, linen and natural textures'], ['farmhouse', 'ريفي حديث', 'modern farmhouse with shiplap and warm wood'], ['biophilic', 'بيوفيلك', 'biophilic with abundant plants and natural light'],
  ['brutalist', 'بروتالي', 'brutalist with board-formed concrete'], ['parametric', 'بارامتري', 'parametric futuristic with flowing curves'], ['minimal-white', 'أبيض بسيط', 'all-white minimal gallery-like'], ['warm-minimal', 'بسيط دافئ', 'warm minimalism with travertine and beige tones'],
];
export const ATMOS = [
  ['day', 'نهار مشمس', 'bright clear midday with soft natural sunlight and a blue sky'], ['morning', 'صباح باكر', 'early morning with soft warm low sunlight and long gentle shadows'], ['golden', 'الساعة الذهبية', 'golden hour with warm orange sunlight and long shadows'],
  ['sunset', 'غروب', 'colorful sunset sky with warm glow'], ['bluehour', 'الساعة الزرقاء', 'blue hour dusk with deep blue sky and all artificial lights glowing warmly'], ['night', 'ليل', 'night with all interior, facade and landscape lights on and a dark sky'],
  ['overcast', 'غائم', 'overcast day with soft diffuse shadowless light'], ['rain', 'ممطر', 'rainy day with wet reflective surfaces, puddles and moody sky'], ['snow', 'ثلجي', 'winter with fresh snow on surfaces and cold soft light'],
  ['fog', 'ضبابي', 'misty foggy atmosphere with soft depth haze'], ['storm', 'عاصف', 'dramatic stormy sky with strong contrast'], ['autumn', 'خريف', 'autumn with orange and red foliage'], ['spring', 'ربيع', 'spring with blossoming trees and fresh greenery'], ['desert', 'صحراوي حار', 'hot desert daylight with warm sandy haze'],
];
export const MATERIALS = [
  ['floor-marble', 'أرضية رخام أبيض', 'polished white Carrara marble floor with subtle grey veins'], ['floor-travertine', 'أرضية ترافرتين', 'honed beige travertine floor tiles'], ['floor-oak', 'باركيه بلوط', 'natural oak herringbone parquet floor'], ['floor-concrete', 'أرضية خرسانة مصقولة', 'polished concrete floor'],
  ['floor-terrazzo', 'تيرازو', 'terrazzo floor with fine colored chips'], ['floor-porcelain', 'بورسلين كبير', 'large-format matte grey porcelain tiles'], ['wall-wood', 'جدار خشب طولي', 'vertical natural oak wood slat wall'], ['wall-stone', 'جدار حجر طبيعي', 'natural stacked stone wall cladding'],
  ['wall-microcement', 'مايكروسمنت', 'seamless warm microcement wall finish'], ['wall-limewash', 'دهان جيري', 'soft limewash plaster walls'], ['wall-marble', 'جدار رخام كالاكاتا', 'book-matched Calacatta marble wall'], ['wall-wallpaper', 'ورق جدران', 'elegant textured fabric wallpaper'],
  ['sofa-velvet', 'كنبة مخمل أخضر', 'deep green velvet upholstery'], ['sofa-boucle', 'كنبة بوكليه', 'cream boucle upholstery'], ['sofa-leather', 'كنبة جلد', 'cognac leather upholstery'], ['sofa-linen', 'كنبة كتان', 'natural linen upholstery'],
  ['kitchen-walnut', 'خزائن جوز', 'walnut kitchen cabinets'], ['kitchen-white', 'خزائن بيضاء مطفية', 'matte white handleless cabinets'], ['counter-quartz', 'سطح كوارتز', 'white quartz countertop with waterfall edge'], ['counter-granite', 'سطح جرانيت أسود', 'black granite countertop'],
  ['facade-stone', 'واجهة حجر', 'beige limestone facade cladding'], ['facade-glass', 'واجهة زجاج', 'floor-to-ceiling glass curtain wall'], ['facade-hpl', 'واجهة HPL خشبي', 'wood-look HPL facade panels'], ['facade-white', 'واجهة لياسة بيضاء', 'smooth white render facade'],
  ['facade-brick', 'واجهة طوب', 'red clay brick facade'], ['facade-metal', 'واجهة معدن', 'perforated bronze metal screens'], ['ceiling-wood', 'سقف خشب', 'wooden slat ceiling'], ['ceiling-gypsum', 'سقف جبس بإضاءة مخفية', 'gypsum ceiling with hidden cove lighting'],
];
const PLAN_STYLES = [['iso', 'منظور أيزومتري ثلاثي الأبعاد', 'a 3D isometric cutaway of the plan with walls at full height and furnished rooms'], ['topdown', 'مسقط ملون واقعي من أعلى', 'a realistic top-down colored plan with materials and furniture textures'], ['sketch', 'مسقط مرسوم بالألوان المائية', 'a hand-drawn watercolor presentation plan'], ['marketing', 'مسقط تسويقي أنيق', 'a clean marketing floor plan with soft shadows and muted colors'], ['night', 'مسقط ليلي بإضاءة', 'a top-down 3D plan with interior lights at night']];
const ELEV_STYLES = [['photo', 'واقعي فوتوغرافي', 'a photorealistic elevation with sky, shadows and landscaping'], ['dusk', 'مسائي بإضاءة', 'a dusk elevation with interior lights glowing'], ['watercolor', 'ألوان مائية', 'an architectural watercolor elevation'], ['diagram', 'لوحة عرض أنيقة', 'a clean presentation elevation with soft shadows and minimal colors'], ['section', 'قطاع منظوري', 'a perspective section showing interior life']];
const PEOPLE = [['family', 'عائلة', 'a family enjoying the space'], ['business', 'رجال أعمال', 'professionals in business attire, some walking, some talking'], ['few', 'أشخاص قليلون بشكل طبيعي', 'a few people naturally posed, slight motion blur'], ['crowd', 'حركة كثيفة', 'a lively crowd of people'],
  ['saudi', 'أشخاص بزي سعودي', 'people in Saudi traditional attire (thobe, abaya)'], ['kids', 'أطفال يلعبون', 'children playing'], ['cars', 'سيارات', 'modern cars parked and driving'], ['pets', 'حيوانات أليفة', 'a pet dog and cat'], ['birds', 'طيور', 'birds in the sky and on trees']];
const VIEWS = [['wide', 'زاوية واسعة', 'a wide-angle view from the room corner'], ['eye', 'مستوى العين', 'an eye-level view'], ['detail', 'لقطة تفاصيل قريبة', 'a close-up detail shot with shallow depth of field'], ['top', 'من أعلى', 'a high-angle view from above'],
  ['reverse', 'الاتجاه المعاكس', 'the reverse view looking back toward the camera position'], ['aerial', 'منظور جوي', 'an aerial drone view'], ['street', 'من مستوى الشارع', 'a street-level view'], ['worm', 'من الأسفل', "a low worm's-eye view"]];
const PANO = [['in', 'بانوراما داخلية', 'an interior 360 panorama from the center of the room'], ['out', 'بانوراما خارجية', 'an exterior 360 panorama from the garden or street'], ['roof', 'من السطح', 'a 360 panorama from the rooftop terrace']];

/* ---------------- بناء المكتبة ---------------- */
// كل عنصر: { id, tool, group, ar, en, levels: [..] } ويُعرض بالمستويات الثلاثة
let LIB = null;
export function library() {
  if (LIB) return LIB;
  const L = []; const add = (tool, group, ar, en, id) => L.push({ id: `${tool}:${id}`, tool, group, ar, en });
  for (const [k, ar, en, io] of SPACES) {
    add('render', io === 'in' ? 'داخلي' : 'خارجي', `${ar} — ريندر واقعي`, `a ${en}, photorealistic, realistic materials and lighting appropriate to its function`, k);
    add('realism', io === 'in' ? 'داخلي' : 'خارجي', `${ar} — واقعية فوتوغرافية`, `a ${en} photographed for an architecture magazine, balanced exposure, natural color`, k);
    add('create', io === 'in' ? 'داخلي' : 'خارجي', `${ar} — تصميم جديد`, `a beautifully designed ${en}, photographed with natural light`, k);
    for (const [sk, sar, sen] of STYLES) {
      add('style', io === 'in' ? 'داخلي' : 'خارجي', `${ar} — ${sar}`, `${sen} style ${en}`, `${k}-${sk}`);
      if (io === 'in') add('staging', sar, `تأثيث ${ar} — ${sar}`, `a fully furnished ${en} in ${sen} style`, `${k}-${sk}`);
      if (io === 'in' && ['modern', 'contemporary', 'warm-minimal', 'japandi', 'scandi', 'najdi', 'islamic', 'luxury-dark'].includes(sk)) add('create', sar, `${ar} ${sar}`, `a ${sen} ${en}`, `${k}-${sk}`);
      if (io === 'out' && ['modern', 'contemporary', 'najdi', 'hijazi', 'islamic', 'mediterranean', 'brutalist', 'parametric', 'warm-minimal'].includes(sk)) add('create', sar, `${ar} ${sar}`, `a ${sen} ${en}`, `${k}-${sk}`);
    }
    for (const [vk, var_, ven] of VIEWS) if ((io === 'in') !== ['aerial', 'street', 'worm'].includes(vk)) add('views', var_, `${ar} — ${var_}`, `${ven} of this ${en}`, `${k}-${vk}`);
    if (io === 'out') add('landscape', 'خارجي', `${ar} — تنسيق خارجي`, `lush landscape design around the ${en}: native trees, lawns, stone paving, landscape lighting`, k);
    add('declutter', io === 'in' ? 'داخلي' : 'خارجي', `تنظيف ${ar}`, `a clean, tidy ${en} ready for a professional photo shoot`, k);
  }
  for (const [k, ar, en] of ATMOS) for (const io of ['in', 'out']) add('atmos', io === 'in' ? 'داخلي' : 'خارجي', `${ar} — ${io === 'in' ? 'داخلي' : 'خارجي'}`, en + (io === 'in' ? ', seen through the windows and in the interior light' : ''), `${k}-${io}`);
  for (const [k, ar, en] of MATERIALS) { add('material', k.split('-')[0], ar, `change to ${en}`, k); add('inpaint', 'خامات', ar, `change this area to ${en}`, k); }
  for (const [k, ar, en] of PEOPLE) add('people', 'حياة', ar, `add ${en}`, k);
  for (const [k, ar, en] of [['plant', 'إضافة نباتات', 'add realistic indoor plants'], ['remove', 'حذف العنصر وإكمال الخلفية', 'remove the object and realistically reconstruct the background'], ['window', 'إضافة نافذة', 'add a large window with a garden view'], ['lamp', 'إضافة إضاءة', 'add an elegant pendant light fixture'], ['art', 'إضافة لوحة', 'add a large abstract artwork'], ['person', 'إضافة شخص', 'add a naturally posed person'], ['sky', 'استبدال السماء', 'replace with a beautiful realistic sky']]) add('inpaint', 'إضافة وحذف', ar, en, k);
  for (const [k, ar, en] of PLAN_STYLES) add('plan', 'مساقط', ar, `render ${en}`, k);
  for (const [k, ar, en] of ELEV_STYLES) add('elevation', 'واجهات', ar, `render ${en}`, k);
  for (const [k, ar, en] of PANO) add('pano', 'بانوراما', ar, en, k);
  for (const [k, ar, en] of [['ref', 'مطابقة كاملة', 'match the reference lighting, color grading and mood closely'], ['light', 'الإضاءة فقط', 'match only the lighting direction, softness and color temperature of the reference'], ['grade', 'الألوان فقط', 'match only the color grading and tonality of the reference'], ['cinematic', 'أجواء سينمائية', 'cinematic mood inspired by the reference']]) add('mood', 'مطابقة', ar, en, k);
  for (const [k, ar, en] of [['2x', 'توضيح عام', 'sharper details and cleaner textures'], ['faces', 'تحسين الوجوه والأشخاص', 'natural, detailed faces and hands for any people'], ['textures', 'تفاصيل الخامات', 'richer material micro-detail and texture'], ['denoise', 'إزالة التشويش', 'remove noise, banding and compression artifacts']]) add('upscale', 'تكبير', ar, en, k);
  for (const [k, ar, en] of [['edit-photo', 'جعلها فوتوغرافية', 'make it look like a real photograph'], ['edit-warm', 'أجواء دافئة', 'warm cozy evening mood with interior lamps on'], ['edit-magazine', 'أسلوب مجلة', 'architectural magazine look, neutral grading, crisp details'], ['edit-watercolor', 'رسم مائي', 'turn into an elegant architectural watercolor illustration'], ['edit-sketch', 'اسكتش يدوي', 'turn into a hand-drawn architectural pencil sketch'], ['edit-clay', 'موديل أبيض', 'turn into a white clay model render']]) add('edit', 'أساليب', ar, en, k);
  LIB = L; return L;
}
export const libraryFor = (tool) => library().filter(x => x.tool === tool);

/* ---------------- تجميع البرومبت النهائي ---------------- */
// content: وصف المستخدم أو المكتبة. يضاف قبله شرط الأداة ومستوى الإبداع، وبعده تعليمات القناع والمراجع.
export function assemble({ tool, level = 'balanced', content = '', hasMask = false, refs = 0, raw = false }) {
  if (raw) return content;
  const t = TOOL_BY[tool] || TOOL_BY.edit;
  const lvl = ['inpaint', 'upscale', 'atmos', 'declutter'].includes(tool) && level === 'creative' ? 'balanced' : level;
  const parts = [t.ess, content ? `REQUEST: ${content}` : '', tool === 'create' ? '' : LEVEL_TEXT[lvl]];
  if (hasMask) parts.push('The image after the source is a black-and-white mask: modify ONLY the white region, keep the black region identical, return the full image without the mask.');
  if (refs) parts.push(`The last ${refs > 1 ? refs + ' images are references' : 'image is a reference'}: use ${refs > 1 ? 'them' : 'it'} only for the style, materials, mood or elements they show, not for layout.`);
  if (PRESERVE_TOOLS.includes(tool) && lvl !== 'creative' && tool !== 'declutter') parts.push(KEEP_OBJECTS);
  parts.push(GUARD, NO_TEXT);
  return parts.filter(Boolean).join('\n');
}

/* ---------------- المكتبة المشتركة (يضيف إليها المستخدمون تلقائيًا) ---------------- */
const cache = {};
export async function community(kind, tool) {
  const k = kind + ':' + tool; if (cache[k]) return cache[k];
  try { const d = await (await fetch(`/api/vzlib?kind=${kind}&tool=${encodeURIComponent(tool)}`)).json(); cache[k] = d.items || []; } catch { cache[k] = []; }
  return cache[k];
}
export function share({ kind, tool, prompt, title, level, ok }) {
  try { if (JSON.parse(localStorage.getItem('itq-vz-settings') || '{}').private) return; } catch { }
  const known = library().some(x => x.en === prompt);
  if (known || !prompt || prompt.length < 25) return;
  fetch('/api/vzlib', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ action: 'add', kind, tool, prompt, title, level, ok }) }).catch(() => { });
}
