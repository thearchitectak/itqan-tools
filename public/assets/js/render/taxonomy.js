// تصنيف الخامات: كل خامة تأخذ قسمًا رئيسيًا واحدًا وقسمًا فرعيًا واحدًا فقط (لا تداخل).
// المصدر الأول للتصنيف هو تصنيف المكتبة نفسها (بادئة معرّف ambientCG وفئات Poly Haven)، ثم اسم الخامة.
// الأقسام الفرعية تُحدَّد بقواعد مرتبة داخل القسم الرئيسي فقط، فلا تنتقل خامة إلى قسم رئيسي آخر.

export const TAX = [
  { id: 'wood', ar: 'خشب', en: 'wood', subs: [['floor', 'أرضيات خشب وباركيه'], ['planks', 'ألواح خشب'], ['natural', 'خشب طبيعي وقشرة'], ['painted', 'خشب مدهون'], ['engineered', 'ألواح مصنّعة (MDF وكونتر وحبيبي)'], ['siding', 'تكسيات وأسوار خشبية'], ['bark', 'لحاء وجذوع'], ['bamboo', 'بامبو'], ['chips', 'نشارة ورقائق خشب']] },
  { id: 'stone', ar: 'حجر ورخام', en: 'stone', subs: [['marble', 'رخام'], ['granite', 'جرانيت'], ['onyx', 'أونكس'], ['travertine', 'ترافرتين'], ['limestone', 'حجر جيري ورملي'], ['slate', 'أردواز'], ['terrazzo', 'تيرازو وحجر صناعي'], ['wall', 'حوائط حجرية'], ['rock', 'صخور طبيعية']] },
  { id: 'tiles', ar: 'بلاط وسيراميك', en: 'tiles', subs: [['ceramic', 'سيراميك وبورسلين'], ['mosaic', 'موزاييك'], ['patterned', 'بلاط منقوش وزخرفي'], ['shapes', 'أشكال هندسية (سداسي وهيرينغبون…)'], ['subway', 'بلاط حوائط (ميترو)'], ['terracotta', 'تيراكوتا ومزجج'], ['general', 'بلاط متنوع']] },
  { id: 'paving', ar: 'أرصفة وممرات', en: 'paving', subs: [['pavers', 'إنترلوك وبلاط أرصفة'], ['cobble', 'حجر مرصوف (كوبل)'], ['tactile', 'بلاط إرشادي'], ['path', 'ممرات'], ['edge', 'بردورات وحواف']] },
  { id: 'asphalt', ar: 'أسفلت وطرق', en: 'asphalt', subs: [['asphalt', 'أسفلت'], ['road', 'طرق بخطوط وعلامات'], ['damage', 'أسفلت تالف ومرقّع'], ['manhole', 'أغطية صرف وغرف تفتيش']] },
  { id: 'concrete', ar: 'خرسانة', en: 'concrete', subs: [['exposed', 'خرسانة مكشوفة (فير فيس)'], ['smooth', 'خرسانة ناعمة ومصقولة'], ['blocks', 'بلوك وخرسانة مسبقة الصب'], ['raw', 'خرسانة خشنة ومتسخة']] },
  { id: 'plaster', ar: 'محارة ودهانات وورق حائط', en: 'plaster', subs: [['plaster', 'محارة وستوكو'], ['painted', 'دهانات'], ['wallpaper', 'ورق حائط'], ['ceiling', 'أسقف معلقة']] },
  { id: 'brick', ar: 'طوب', en: 'brick', subs: [['painted', 'طوب مدهون'], ['white', 'طوب أبيض ورمادي وفاتح'], ['red', 'طوب أحمر'], ['old', 'طوب قديم ومتآكل'], ['stone', 'طوب حجري'], ['general', 'طوب متنوع']] },
  { id: 'facade', ar: 'واجهات مباني', en: 'facade', subs: [] },
  { id: 'metal', ar: 'معادن', en: 'metal', subs: [['steel', 'حديد وصلب'], ['stainless', 'ستانلس وكروم'], ['aluminium', 'ألومنيوم'], ['copper', 'نحاس أحمر'], ['brass', 'نحاس أصفر وبرونز'], ['gold', 'ذهبي'], ['silver', 'فضي'], ['rust', 'صدأ ومعادن متآكلة'], ['painted', 'معادن مدهونة'], ['corrugated', 'صاج مموج'], ['diamond', 'صاج مضلع (شيكر)'], ['mesh', 'شبكي ومخرّم وجريلات'], ['sheet', 'صاج وألواح معدنية'], ['general', 'معادن متنوعة']] },
  { id: 'fabric', ar: 'أقمشة', en: 'fabric', subs: [['cotton', 'قطن وكتان وخيش'], ['wool', 'صوف وتريكو'], ['velvet', 'مخمل وساتان'], ['denim', 'جينز'], ['fur', 'فرو'], ['patterned', 'أقمشة منقوشة'], ['weave', 'خوص وحصير وحبال وشباك'], ['general', 'أقمشة متنوعة']] },
  { id: 'leather', ar: 'جلود', en: 'leather', subs: [] },
  { id: 'carpet', ar: 'سجاد وموكيت', en: 'carpet', subs: [] },
  { id: 'ground', ar: 'أرض وطبيعة', en: 'ground', subs: [['soil', 'تربة وطين'], ['sand', 'رمل'], ['grass', 'نجيل وعشب'], ['moss', 'طحالب'], ['gravel', 'حصى وزلط'], ['rocks', 'صخور متناثرة'], ['leaves', 'أوراق شجر وأرض غابات'], ['snow', 'ثلج وجليد'], ['lava', 'حمم'], ['terrain', 'تضاريس (تصوير جوي)']] },
  { id: 'roofing', ar: 'أسطح وقرميد', en: 'roofing', subs: [['tiles', 'قرميد'], ['shingles', 'شينجل'], ['thatched', 'قش'], ['metal', 'أسطح معدنية']] },
  { id: 'other', ar: 'مواد أخرى', en: 'other', subs: [['plastic', 'بلاستيك ومطاط'], ['glass', 'زجاج'], ['acoustic', 'عزل صوتي وفوم وإسفنج'], ['cork', 'فلين'], ['paper', 'ورق وكرتون'], ['solar', 'ألواح شمسية'], ['misc', 'متفرقات']] },
];
export const TAX_BY = Object.fromEntries(TAX.map(t => [t.id, t]));
export const subLabel = (cat, sub) => (TAX_BY[cat]?.subs.find(s => s[0] === sub) || [])[1] || '';
export const catLabel = (cat) => TAX_BY[cat]?.ar || '';

// بادئة معرّف ambientCG (مثل WoodFloor051 → WoodFloor) ← [القسم، القسم الفرعي أو فارغ ليُحدَّد بالقواعد]
const ACG = {
  Wood: ['wood', 'natural'], WoodFloor: ['wood', 'floor'], Planks: ['wood', 'planks'], PaintedWood: ['wood', 'painted'], Chipboard: ['wood', 'engineered'],
  WoodSiding: ['wood', 'siding'], Bark: ['wood', 'bark'], Logs: ['wood', 'bark'], TreeEnd: ['wood', 'bark'], Bamboo: ['wood', 'bamboo'], WoodChips: ['wood', 'chips'],
  Marble: ['stone', 'marble'], Granite: ['stone', 'granite'], Onyx: ['stone', 'onyx'], Travertine: ['stone', 'travertine'], Terrazzo: ['stone', 'terrazzo'], Rock: ['stone', ''],
  Tiles: ['tiles', ''], GlazedTerracotta: ['tiles', 'terracotta'], Porcelain: ['tiles', 'ceramic'],
  PavingStones: ['paving', ''], TactilePaving: ['paving', 'tactile'], Pathway: ['paving', 'path'], PavingEdge: ['paving', 'edge'],
  Asphalt: ['asphalt', 'asphalt'], Road: ['asphalt', 'road'], RoadLines: ['asphalt', 'road'], AsphaltDamage: ['asphalt', 'damage'], ManholeCover: ['asphalt', 'manhole'],
  Concrete: ['concrete', ''],
  Plaster: ['plaster', 'plaster'], PaintedPlaster: ['plaster', 'painted'], Paint: ['plaster', 'painted'], Wallpaper: ['plaster', 'wallpaper'], OfficeCeiling: ['plaster', 'ceiling'],
  Bricks: ['brick', ''], PaintedBricks: ['brick', 'painted'], Facade: ['facade', ''],
  Metal: ['metal', ''], MetalPlates: ['metal', 'sheet'], SheetMetal: ['metal', 'sheet'], PaintedMetal: ['metal', 'painted'], CorrugatedSteel: ['metal', 'corrugated'], DiamondPlate: ['metal', 'diamond'],
  MetalWalkway: ['metal', 'mesh'], Chainmail: ['metal', 'mesh'], Grate: ['metal', 'mesh'], Rust: ['metal', 'rust'], Foil: ['metal', 'silver'], Pipe: ['metal', ''], Rails: ['metal', 'steel'], Screw: ['metal', ''],
  Fabric: ['fabric', ''], Wicker: ['fabric', 'weave'], Rope: ['fabric', 'weave'], Net: ['fabric', 'weave'], Tatami: ['fabric', 'weave'],
  Leather: ['leather', ''], Carpet: ['carpet', ''],
  Ground: ['ground', ''], Clay: ['ground', 'soil'], Gravel: ['ground', 'gravel'], Grass: ['ground', 'grass'], Moss: ['ground', 'moss'], Rocks: ['ground', 'rocks'], Snow: ['ground', 'snow'], Ice: ['ground', 'snow'],
  Lava: ['ground', 'lava'], Terrain: ['ground', 'terrain'], ScatteredLeaves: ['ground', 'leaves'], PineNeedles: ['ground', 'leaves'], Foliage: ['ground', 'leaves'], Leaf: ['ground', 'leaves'], LeafSet: ['ground', 'leaves'],
  RoofingTiles: ['roofing', ''], ThatchedRoof: ['roofing', 'thatched'],
  Plastic: ['other', 'plastic'], Rubber: ['other', 'plastic'], AcousticFoam: ['other', 'acoustic'], Foam: ['other', 'acoustic'], Styrofoam: ['other', 'acoustic'], Sponge: ['other', 'acoustic'],
  Cork: ['other', 'cork'], Paper: ['other', 'paper'], Cardboard: ['other', 'paper'], SolarPanel: ['other', 'solar'],
};
export const acgPrefix = (id) => String(id || '').replace(/Substance/, '').replace(/\d+[A-Z]?(_.*)?$/, '').replace(/\d+$/, '');

// كلمات بحدود كاملة (حتى لا تطابق "tile" داخل "textile")
const RX = new Map();
const rx = (w) => RX.get(w) || (RX.set(w, new RegExp('(^|[^a-z])' + w.replace(/ /g, '[ _-]') + '($|[^a-z])')), RX.get(w));
const has = (txt, words) => words.some(w => rx(w).test(txt));

// قواعد الأقسام الفرعية داخل كل قسم رئيسي — أول قاعدة مطابقة تفوز
const SUB_RULES = {
  wood: [['bamboo', ['bamboo']], ['bark', ['bark', 'log', 'logs', 'stump', 'trunk']], ['chips', ['chips', 'woodchips', 'sawdust', 'mulch']], ['engineered', ['plywood', 'mdf', 'chipboard', 'osb', 'particle', 'particleboard', 'laminated']],
    ['painted', ['painted', 'paint']], ['siding', ['siding', 'cladding', 'fence', 'shiplap']], ['floor', ['floor', 'flooring', 'parquet', 'floorboards', 'laminate', 'herringbone', 'deck', 'decking']],
    ['planks', ['planks', 'plank', 'boards', 'board', 'beams', 'beam']], ['natural', []]],
  stone: [['marble', ['marble']], ['granite', ['granite']], ['onyx', ['onyx']], ['travertine', ['travertine']], ['terrazzo', ['terrazzo']], ['slate', ['slate']],
    ['limestone', ['limestone', 'sandstone', 'lime']], ['wall', ['wall', 'masonry', 'stonewall']], ['rock', []]],
  tiles: [['mosaic', ['mosaic']], ['terracotta', ['terracotta', 'glazed', 'saltillo']], ['shapes', ['hexagon', 'hexagonal', 'hex', 'octagon', 'herringbone', 'chevron', 'fishscale', 'scale', 'penny', 'diamond']],
    ['subway', ['subway', 'metro']], ['patterned', ['pattern', 'patterned', 'ornament', 'ornamental', 'decorative', 'moroccan', 'encaustic', 'victorian', 'arabesque']], ['ceramic', ['ceramic', 'porcelain', 'glossy']], ['general', []]],
  paving: [['cobble', ['cobblestone', 'cobblestones', 'cobble', 'setts']], ['tactile', ['tactile']], ['edge', ['edge', 'curb', 'kerb']], ['path', ['path', 'pathway', 'walkway', 'stepping']], ['pavers', []]],
  asphalt: [['manhole', ['manhole']], ['damage', ['damage', 'damaged', 'patched', 'cracked', 'pothole']], ['road', ['road', 'lines', 'line', 'marking', 'markings', 'crosswalk', 'zebra']], ['asphalt', []]],
  concrete: [['exposed', ['formwork', 'exposed', 'board', 'boardformed', 'tie', 'shuttering', 'fairface']], ['blocks', ['block', 'blocks', 'precast', 'panel', 'panels', 'cinder']], ['smooth', ['smooth', 'polished', 'clean', 'floor']], ['raw', []]],
  plaster: [['wallpaper', ['wallpaper']], ['ceiling', ['ceiling']], ['painted', ['paint', 'painted']], ['plaster', []]],
  brick: [['painted', ['painted', 'paint']], ['stone', ['stone']], ['old', ['old', 'weathered', 'damaged', 'broken', 'dirty', 'ruined', 'worn', 'aged']], ['white', ['white', 'grey', 'gray', 'light', 'yellow', 'beige', 'cream']], ['red', ['red', 'orange', 'terracotta']], ['general', []]],
  metal: [['rust', ['rust', 'rusted', 'rusty', 'corroded', 'corrosion']], ['painted', ['painted', 'paint', 'coated', 'powder']], ['corrugated', ['corrugated']], ['diamond', ['diamond', 'tread', 'checker', 'checkered']],
    ['mesh', ['mesh', 'grate', 'grating', 'grid', 'perforated', 'chain', 'chainlink', 'walkway', 'wire', 'expanded']], ['stainless', ['stainless', 'chrome', 'chromed']], ['aluminium', ['aluminium', 'aluminum']],
    ['copper', ['copper']], ['brass', ['brass', 'bronze']], ['gold', ['gold', 'golden']], ['silver', ['silver', 'foil']], ['steel', ['steel', 'iron', 'cast', 'galvanized', 'forged']], ['sheet', ['sheet', 'plate', 'plates', 'panel']], ['general', []]],
  fabric: [['weave', ['wicker', 'rattan', 'weave', 'woven', 'rope', 'net', 'netting', 'tatami', 'jute', 'basket']], ['denim', ['denim', 'jeans']], ['fur', ['fur', 'faux']], ['velvet', ['velvet', 'satin', 'silk', 'velour', 'suede']],
    ['wool', ['wool', 'knit', 'knitted', 'fleece', 'felt', 'tweed', 'stretchy']], ['patterned', ['pattern', 'patterned', 'plaid', 'floral', 'stripe', 'stripes', 'striped', 'jacquard', 'check', 'checked', 'tartan']],
    ['cotton', ['cotton', 'linen', 'hessian', 'burlap', 'canvas', 'crepe']], ['general', []]],
  ground: [['snow', ['snow', 'ice', 'frost']], ['lava', ['lava']], ['moss', ['moss']], ['grass', ['grass', 'lawn', 'turf']], ['gravel', ['gravel', 'pebble', 'pebbles', 'shingle']], ['sand', ['sand', 'beach', 'dune', 'desert']],
    ['leaves', ['leaves', 'leaf', 'forest', 'needles', 'foliage']], ['terrain', ['aerial', 'terrain']], ['rocks', ['rocks', 'rocky', 'stones', 'boulder']], ['soil', []]],
  roofing: [['shingles', ['shingle', 'shingles']], ['thatched', ['thatch', 'thatched', 'straw']], ['metal', ['metal', 'corrugated', 'tin', 'zinc']], ['tiles', []]],
  other: [['plastic', ['plastic', 'rubber', 'vinyl', 'pvc']], ['glass', ['glass']], ['acoustic', ['foam', 'acoustic', 'sponge', 'styrofoam']], ['cork', ['cork']], ['paper', ['paper', 'cardboard', 'carton']], ['solar', ['solar']], ['misc', []]],
};
function subOf(cat, txt) {
  const rules = SUB_RULES[cat]; if (!rules) return '';
  for (const [sub, words] of rules) if (!words.length || has(txt, words)) return sub;
  return '';
}

// تحديد القسم الرئيسي من الاسم فقط (احتياطي) — مرتب من الأخص إلى الأعم
const NAME_MAIN = [
  ['roofing', ['roof', 'roofing', 'shingles', 'thatch']], ['carpet', ['carpet', 'rug']], ['leather', ['leather', 'suede']], ['facade', ['facade']],
  ['paving', ['cobblestone', 'cobblestones', 'paving', 'pavers', 'pavement', 'sidewalk', 'tactile']], ['asphalt', ['asphalt', 'road', 'tarmac', 'manhole']],
  ['tiles', ['tile', 'tiles', 'tiled', 'mosaic', 'ceramic', 'porcelain']],
  ['stone', ['marble', 'granite', 'onyx', 'travertine', 'terrazzo', 'limestone', 'sandstone', 'slate', 'quartzite']],
  ['brick', ['brick', 'bricks']], ['metal', ['metal', 'steel', 'iron', 'copper', 'brass', 'bronze', 'aluminium', 'aluminum', 'rust', 'chrome', 'gold', 'silver']],
  ['wood', ['wood', 'wooden', 'plank', 'planks', 'parquet', 'plywood', 'oak', 'walnut', 'pine', 'bark', 'bamboo', 'timber']],
  ['concrete', ['concrete', 'cement']], ['plaster', ['plaster', 'stucco', 'paint', 'painted', 'wallpaper']],
  ['fabric', ['fabric', 'cloth', 'textile', 'linen', 'cotton', 'velvet', 'wool', 'denim', 'wicker', 'rattan']],
  ['ground', ['ground', 'soil', 'dirt', 'mud', 'sand', 'grass', 'moss', 'gravel', 'snow', 'forest', 'leaves', 'terrain', 'rocks', 'rocky']],
  ['stone', ['stone', 'rock', 'cliff']], ['other', ['plastic', 'rubber', 'glass', 'foam', 'cork', 'paper', 'cardboard']],
];
function mainByName(txt) { for (const [c, w] of NAME_MAIN) if (has(txt, w)) return c; return 'other'; }

const PH_FABRIC = ['fabric', 'cotton', 'denim', 'wool', 'fleece', 'knitted', 'fur', 'hessian', 'crepe', 'jacquard', 'woven', 'satin', 'corduroy', 'velvet', 'stretchy'];
function phMain(cats, txt) {
  const c = new Set(cats);
  if (c.has('leather') || c.has('suede')) return 'leather';
  if (c.has('carpet')) return 'carpet';
  if (PH_FABRIC.some(x => c.has(x))) return 'fabric';
  if (c.has('roofing')) return 'roofing';
  if (c.has('tiles')) return 'tiles';
  if (c.has('cobblestone')) return 'paving';
  if (c.has('asphalt') || c.has('road')) return has(txt, ['cobblestone', 'cobble', 'paving', 'pavers']) ? 'paving' : 'asphalt';
  if (c.has('brick')) return 'brick';
  if (c.has('metal')) return 'metal';
  if (c.has('bark')) return 'wood';
  if (c.has('wood') || c.has('raw wood')) return 'wood';
  if (c.has('plaster')) return 'plaster';
  if (c.has('concrete')) return 'concrete';
  if (c.has('plaster-concrete')) return has(txt, ['plaster', 'stucco', 'paint', 'painted', 'whitewash']) ? 'plaster' : 'concrete';
  if (c.has('sand') || c.has('snow') || c.has('gravel')) return 'ground';
  if (c.has('terrain') || c.has('aerial')) return has(txt, ['cliff', 'rock face', 'boulder']) ? 'stone' : 'ground';
  if (c.has('rock') || c.has('sandstone')) return has(txt, ['ground', 'gravel', 'pebbles', 'trail', 'path']) ? 'ground' : 'stone';
  if (c.has('food')) return 'other';
  return mainByName(txt);
}

// يضيف cat و sub لعنصر من الفهرس (ph أو acg)
export function classify(m) {
  const txt = (String(m.name || '') + ' ' + String(m.id || '').replace(/[_\d]+/g, ' ') + ' ' + (m.tags || []).join(' ')).toLowerCase();
  const nameTxt = (String(m.name || '') + ' ' + String(m.id || '').replace(/[_\d]+/g, ' ')).toLowerCase();
  let cat = '', sub = '';
  if (m.src === 'acg') {
    const p = acgPrefix(m.id);
    if (p === 'Fence') { cat = has(txt, ['metal', 'chain', 'chainlink', 'wire', 'steel', 'iron']) ? 'metal' : 'wood'; sub = cat === 'metal' ? 'mesh' : 'siding'; }
    else if (ACG[p]) [cat, sub] = ACG[p];
    else cat = mainByName(nameTxt);
  } else cat = phMain(m.phCats || [], nameTxt);
  if (!sub && SUB_RULES[cat]) {
    // الاسم أدق من الوسوم: نأخذ القسم الفرعي من الاسم، فإن لم يحدده نلجأ إلى الوسوم، ثم الافتراضي
    const dflt = SUB_RULES[cat].at(-1)[0], fromName = subOf(cat, nameTxt);
    sub = fromName !== dflt ? fromName : subOf(cat, txt);
  }
  m.cat = cat; m.sub = sub;
  return m;
}

// أنواع الملصقات والأطالس (ambientCG) بأسماء عربية
export const DECAL_AR = { Leaking: 'تسريبات وبقع', Fingerprints: 'بصمات', Smear: 'لطخات', Scratches: 'خدوش', Footsteps: 'آثار أقدام', SurfaceImperfections: 'عيوب أسطح', GraffitiSet: 'جرافيتي', Sticker: 'ملصقات', TireTracks: 'آثار إطارات', AsphaltDamageSet: 'تلف أسفلت', WrinklesBrush: 'تجاعيد', Chip: 'تقشّر', Sign: 'لافتات', Tape: 'شريط لاصق', RoadLines: 'خطوط طرق', ManholeCover: 'أغطية صرف', Painting: 'لوحات', LeafSet: 'أوراق شجر', Foliage: 'نباتات', Leaf: 'أوراق', FlowerSet: 'زهور', ScatteredLeaves: 'أوراق متناثرة', StickSet: 'أغصان', ShellSet: 'أصداف', FoodCrossSectionSet: 'طعام', CookieSet: 'طعام', ColdCutsSet: 'طعام', ScrewSet: 'مسامير', CardboardSet: 'كرتون', HDRIElement: 'عناصر سماء' };
