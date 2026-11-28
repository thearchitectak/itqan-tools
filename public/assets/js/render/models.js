// مكتبة الموديلات: Poly Haven (CC0، تنزيل مباشر FBX) + Sketchfab (أكثر من مليون موديل مجاني بتراخيص Creative Commons)
// بتصنيف موحّد عربي/إنجليزي، وبحث بالعربية، وتحويل glTF إلى OBJ بخاماته وسكربت استيراد إلى 3ds Max.
import { h, ico, toast, select } from '../ui.js';
import { models as phModels, modelFiles, smartFetch } from './lib.js';
import { keyOf } from './pack.js';
import { CONFIG } from '../app.js';

/* ---------- التصنيف ---------- */
// كل عقدة: [المعرّف، الاسم العربي، كلمات البحث الإنجليزية (الأولى هي كلمة البحث في Sketchfab)]
export const MTAX = [
  { id: 'furniture', ar: 'أثاث', sf: 'furniture-home', subs: [['sofas', 'كنب وأرائك', ['sofa', 'couch', 'sectional', 'loveseat', 'chaise']], ['chairs', 'كراسي ومقاعد', ['chair', 'armchair', 'stool', 'seat', 'bench', 'ottoman', 'pouf']], ['tables', 'طاولات', ['table', 'coffee table', 'dining table', 'side table', 'console']],
    ['beds', 'أسرّة', ['bed', 'bunk', 'crib']], ['storage', 'خزائن ودواليب وكومودينو', ['cabinet', 'wardrobe', 'dresser', 'sideboard', 'drawer', 'nightstand', 'cupboard', 'commode', 'tv unit']], ['shelves', 'أرفف ومكتبات', ['shelf', 'shelves', 'bookshelf', 'bookcase', 'rack']],
    ['office', 'أثاث مكتبي', ['office desk', 'desk', 'office chair', 'workstation']], ['outdoor', 'أثاث خارجي', ['outdoor furniture', 'garden furniture', 'patio', 'sun lounger', 'deck chair']]] },
  { id: 'lighting', ar: 'إضاءة', sf: 'furniture-home', subs: [['chandeliers', 'نجف', ['chandelier']], ['pendants', 'إضاءة معلقة', ['pendant lamp', 'pendant', 'hanging lamp']], ['floor', 'أباجورات أرضية', ['floor lamp', 'standing lamp']], ['table', 'أباجورات طاولة ومكتب', ['table lamp', 'desk lamp', 'bedside lamp']],
    ['wall', 'آبليكات حائط', ['wall lamp', 'sconce', 'wall light']], ['spots', 'سبوتات وكشافات', ['spotlight', 'downlight', 'spot light', 'track light']], ['outdoor', 'إضاءة خارجية', ['street lamp', 'street light', 'lantern', 'bollard light', 'garden light']], ['general', 'إضاءة متنوعة', ['lamp', 'light', 'lighting']]] },
  { id: 'decor', ar: 'ديكور وإكسسوارات', sf: 'furniture-home', subs: [['vases', 'مزهريات', ['vase']], ['art', 'لوحات وبراويز', ['painting', 'picture frame', 'frame', 'wall art', 'poster']], ['mirrors', 'مرايا', ['mirror']], ['rugs', 'سجاد', ['rug', 'carpet']], ['curtains', 'ستائر', ['curtain', 'drapes', 'blinds']],
    ['textiles', 'وسائد ومفروشات', ['pillow', 'cushion', 'blanket', 'throw']], ['books', 'كتب', ['book', 'books']], ['clocks', 'ساعات', ['clock']], ['sculptures', 'منحوتات وتماثيل', ['sculpture', 'statue', 'figurine', 'bust']],
    ['tableware', 'أدوات مائدة', ['tableware', 'plate', 'cup', 'mug', 'bowl', 'glass', 'bottle', 'dishes', 'teapot']], ['candles', 'شموع وفوانيس', ['candle', 'candlestick']], ['general', 'ديكور متنوع', ['decor', 'decoration', 'ornament']]] },
  { id: 'plants', ar: 'نباتات وأشجار', sf: 'nature-plants', subs: [['potted', 'نباتات أصص داخلية', ['potted plant', 'houseplant', 'plant pot', 'indoor plant', 'succulent', 'cactus']], ['trees', 'أشجار', ['tree']], ['palms', 'نخيل', ['palm tree', 'palm']], ['shrubs', 'شجيرات', ['shrub', 'bush', 'hedge']],
    ['flowers', 'زهور', ['flower', 'flowers', 'bouquet']], ['grass', 'نجيل وغطاء أرضي', ['grass', 'ground cover', 'fern', 'weed']], ['general', 'نباتات متنوعة', ['plant', 'foliage', 'leaves']]] },
  { id: 'kitchen', ar: 'مطبخ وأجهزة منزلية', sf: 'furniture-home', subs: [['appliances', 'أجهزة منزلية', ['refrigerator', 'fridge', 'oven', 'microwave', 'washing machine', 'dishwasher', 'stove', 'cooker', 'hood', 'appliance']], ['units', 'وحدات مطبخ', ['kitchen', 'kitchen cabinet', 'counter', 'island']],
    ['cookware', 'أدوات طبخ', ['pot', 'pan', 'kettle', 'cookware', 'cutting board', 'knife']], ['food', 'طعام وفاكهة', ['food', 'fruit', 'bread', 'vegetable']]] },
  { id: 'bathroom', ar: 'حمامات', sf: 'furniture-home', subs: [['toilets', 'مراحيض', ['toilet', 'wc', 'bidet']], ['sinks', 'أحواض', ['sink', 'washbasin', 'basin', 'vanity']], ['bathtubs', 'بانيوهات', ['bathtub', 'bath tub', 'tub']], ['showers', 'دُش وكابينات', ['shower']],
    ['faucets', 'خلاطات وحنفيات', ['faucet', 'tap', 'mixer']], ['accessories', 'إكسسوارات حمام', ['towel', 'soap', 'bathroom accessories', 'toilet paper']]] },
  { id: 'electronics', ar: 'إلكترونيات', sf: 'electronics-gadgets', subs: [['screens', 'شاشات وتلفزيونات', ['tv', 'television', 'monitor', 'screen']], ['computers', 'كمبيوتر ولابتوب', ['computer', 'laptop', 'keyboard', 'pc']], ['audio', 'صوتيات', ['speaker', 'headphones', 'radio']],
    ['ac', 'تكييف ومراوح', ['air conditioner', 'ac unit', 'fan', 'ceiling fan']], ['phones', 'هواتف وأجهزة صغيرة', ['phone', 'smartphone', 'tablet', 'camera']], ['general', 'إلكترونيات متنوعة', ['electronics', 'device']]] },
  { id: 'architecture', ar: 'عناصر معمارية', sf: 'architecture', subs: [['doors', 'أبواب', ['door', 'gate']], ['windows', 'نوافذ', ['window']], ['stairs', 'سلالم', ['stairs', 'staircase', 'stair']], ['columns', 'أعمدة', ['column', 'pillar']], ['railings', 'درابزين', ['railing', 'balustrade', 'handrail']],
    ['ornaments', 'كرانيش وزخارف', ['molding', 'moulding', 'cornice', 'ornament', 'arch']], ['fireplaces', 'مدافئ', ['fireplace']], ['buildings', 'مبانٍ', ['building', 'house', 'villa', 'tower']], ['general', 'عناصر متنوعة', ['architecture', 'structure']]] },
  { id: 'outdoor', ar: 'تنسيق خارجي وشوارع', sf: 'architecture', subs: [['street', 'أثاث شوارع', ['bench', 'trash bin', 'bollard', 'bus stop', 'street furniture', 'fire hydrant']], ['fences', 'أسوار وبوابات', ['fence', 'gate', 'wall']], ['shade', 'مظلات وبرجولات', ['umbrella', 'parasol', 'pergola', 'gazebo', 'canopy']],
    ['pools', 'حمامات سباحة ونوافير', ['pool', 'fountain', 'jacuzzi']], ['playground', 'ألعاب أطفال', ['playground', 'swing', 'slide']], ['planters', 'أحواض زرع', ['planter', 'flower pot']]] },
  { id: 'vehicles', ar: 'مركبات', sf: 'cars-vehicles', subs: [['cars', 'سيارات', ['car', 'suv', 'sedan']], ['bikes', 'دراجات', ['bicycle', 'bike', 'motorcycle', 'scooter']], ['other', 'مركبات أخرى', ['truck', 'bus', 'van', 'boat']]] },
  { id: 'people', ar: 'أشخاص', sf: 'people', subs: [['standing', 'وقوف', ['standing person', 'person standing', 'man standing', 'woman standing']], ['sitting', 'جلوس', ['sitting person', 'person sitting']], ['walking', 'مشي', ['walking person', 'people walking']], ['general', 'أشخاص متنوعون', ['person', 'people', 'human']]] },
  { id: 'nature', ar: 'طبيعة وصخور', sf: 'nature-plants', subs: [['rocks', 'صخور وأحجار', ['rock', 'stone', 'boulder', 'pebble']], ['wood', 'جذوع وأخشاب', ['log', 'stump', 'branch', 'driftwood']], ['other', 'طبيعة متنوعة', ['nature', 'terrain']]] },
  { id: 'props', ar: 'متفرقات وأدوات', sf: '', subs: [['tools', 'أدوات وعدد', ['tool', 'hammer', 'wrench', 'drill', 'ladder']], ['containers', 'صناديق وحاويات', ['box', 'crate', 'barrel', 'basket', 'container', 'bucket', 'jar']], ['industrial', 'صناعي', ['industrial', 'pallet', 'pipe', 'machine', 'generator']],
    ['sports', 'رياضة', ['gym', 'fitness', 'ball', 'sports']], ['music', 'آلات موسيقية', ['piano', 'guitar', 'instrument', 'drum']], ['general', 'متفرقات', ['prop', 'object']]] },
];
// قسم المشاهد الكاملة (غرف وصالات وبيئات) منفصل عن أقسام الموديلات
MTAX.push({ id: 'scenes', ar: 'مشاهد', sf: '', subs: [['living', 'غرف معيشة وصالونات', ['living room', 'lounge', 'salon']], ['bedrooms', 'غرف نوم', ['bedroom']], ['kitchens', 'مطابخ كاملة', ['kitchen interior', 'kitchen room', 'kitchen']],
  ['bathrooms', 'حمامات كاملة', ['bathroom interior', 'bathroom scene', 'bathroom', 'toilet room']], ['offices', 'مكاتب وقاعات', ['office interior', 'classroom', 'meeting room', 'conference room', 'lobby', 'hall', 'class room', 'office']], ['commercial', 'مطاعم ومحلات', ['restaurant interior', 'cafe interior', 'shop interior', 'store interior', 'restaurant', 'cafe', 'shop', 'store']],
  ['exteriors', 'مشاهد خارجية ومدن', ['exterior scene', 'street scene', 'city', 'town', 'village', 'courtyard', 'garden', 'house', 'street']], ['environments', 'بيئات وطبيعة', ['environment', 'landscape']], ['dioramas', 'ديوراما وغرف مصغرة', ['diorama', 'isometric room', 'low poly scene']],
  ['general', 'مشاهد متنوعة', ['interior scene', 'interior', 'scene', 'room']]] });
// كلمة البحث الافتراضية لكل قسم حتى لا تتكرر النتائج نفسها بين الأقسام التي تشترك في قسم Sketchfab واحد
const CAT_Q = { furniture: 'furniture', lighting: 'lamp', decor: 'decor', plants: 'plant', kitchen: 'kitchen appliance', bathroom: 'bathroom fixture', electronics: '', architecture: 'door window', outdoor: 'street furniture',
  vehicles: '', people: 'realistic people', nature: 'rock', props: 'prop', scenes: 'interior scene' };
export const MTAX_BY = Object.fromEntries(MTAX.map(t => [t.id, t]));
const mSubLabel = (c, s) => (MTAX_BY[c]?.subs.find(x => x[0] === s) || [])[1] || '';

const RX = new Map();
const rx = (w) => RX.get(w) || (RX.set(w, new RegExp('(^|[^a-z])' + w.replace(/ /g, '[ _-]?') + 's?($|[^a-z])')), RX.get(w));
// أولوية المطابقة بالاسم: الإضاءة والحمامات والمطبخ قبل الأثاث (لأن "table lamp" ليست طاولة، و"kitchen cabinet" ليست خزانة غرفة)
const ORDER = ['lighting', 'bathroom', 'kitchen', 'electronics', 'plants', 'vehicles', 'people', 'architecture', 'furniture', 'decor', 'outdoor', 'nature', 'props'];
const RULES = ORDER.flatMap(c => MTAX_BY[c].subs.filter(s => s[0] !== 'general').map(([s, , words]) => [c, s, words]));
const PH_MAP = { seating: 'furniture', table: 'furniture', bed: 'furniture', shelves: 'furniture', furniture: 'furniture', office: 'furniture', lighting: 'lighting', vases: 'decor', 'wall decoration': 'decor', decorative: 'decor', books: 'decor', dishes: 'decor',
  plants: 'plants', 'potted plants': 'plants', flowers: 'plants', trees: 'plants', grass: 'plants', 'ground cover': 'plants', succulent: 'plants', appliances: 'kitchen', food: 'kitchen', electronics: 'electronics', buildings: 'architecture', structures: 'architecture',
  rocks: 'nature', nature: 'nature', tools: 'props', containers: 'props', industrial: 'props', instrument: 'props', props: 'props', ships: 'vehicles', weapons: 'props', firearms: 'props', creature: 'props' };
const DEFAULT_SUB = Object.fromEntries(MTAX.map(t => [t.id, (t.subs.find(s => s[0] === 'general') || t.subs.at(-1))[0]]));
// كشف المشاهد الكاملة: كلمات قوية في الاسم، أو كلمات أماكن عامة لا يرافقها اسم قطعة محددة
const SC_STRONG = ['scene', 'sceene', 'diorama', 'environment', 'interior', 'archviz', 'apartment', 'loft', 'full room'];
const SC_ROOM = ['room', 'bedroom', 'living room', 'classroom', 'lobby', 'hall', 'lounge', 'studio apartment'];
const SC_WEAK = ['bathroom', 'kitchen', 'office', 'restaurant', 'cafe', 'shop', 'store', 'city', 'town', 'village', 'courtyard', 'house', 'home', 'landscape', 'island', 'garden'];
const SC_TAGS = ['diorama', 'scene', 'environment', 'archviz', 'interior design', 'room', 'interior'];
const OBJ_HINT = ['furniture', 'set', 'pack', 'kit', 'collection', 'props', 'asset', 'assets', 'utensils', 'appliances'];
export function isScene(name, tags = []) {
  const nm = String(name || '').toLowerCase().replace(/[_\d()\[\]]+/g, ' ');
  const obj = RULES.some(([c, , words]) => words.some(w => rx(w).test(nm))) || OBJ_HINT.some(w => rx(w).test(nm));
  if (SC_STRONG.some(w => rx(w).test(nm))) return true;
  if (obj) return false;
  if (SC_ROOM.some(w => rx(w).test(nm)) || SC_WEAK.some(w => rx(w).test(nm))) return true;
  const tg = tags.join(' ').toLowerCase();
  return SC_TAGS.some(w => rx(w).test(tg)) && !RULES.some(([c, , words]) => words.some(w => rx(w).test(tg)));
}
export function classifyModel(name, tags = [], cats = [], sceneCheck = false) {
  const nm = String(name || '').toLowerCase().replace(/[_\d]+/g, ' '), tg = tags.join(' ').toLowerCase();
  if (sceneCheck && isScene(name, tags)) {
    for (const txt of [nm, tg]) for (const [s, , words] of MTAX_BY.scenes.subs) if (s !== 'general' && words.some(w => rx(w).test(txt))) return { cat: 'scenes', sub: s, scene: true };
    return { cat: 'scenes', sub: 'general', scene: true };
  }
  for (const txt of [nm, tg]) for (const [c, s, words] of RULES) if (words.some(w => rx(w).test(txt))) return { cat: c, sub: s };
  for (const k of cats) if (PH_MAP[k]) return { cat: PH_MAP[k], sub: DEFAULT_SUB[PH_MAP[k]] };
  return { cat: 'props', sub: 'general' };
}

/* ---------- البحث بالعربية ---------- */
const AR = {
  'غرفة نوم': 'bedroom', 'غرفة معيشة': 'living room', 'غرفة': 'room', 'غرف': 'room', 'صالة': 'living room', 'ريسبشن': 'living room', 'مشهد': 'scene', 'مشاهد': 'scene', 'مشهد داخلي': 'interior scene', 'مشهد خارجي': 'exterior scene', 'ديوراما': 'diorama', 'مكتب كامل': 'office interior', 'مطعم': 'restaurant interior', 'كافيه': 'cafe interior', 'محل': 'shop interior', 'فصل': 'classroom', 'قاعة': 'hall', 'مدينة': 'city', 'شارع': 'street scene', 'بيئة': 'environment',
  'كنبة': 'sofa', 'كنب': 'sofa', 'كنبه': 'sofa', 'أريكة': 'sofa', 'اريكة': 'sofa', 'انتريه': 'sofa', 'كرسي': 'chair', 'كراسي': 'chair', 'فوتيه': 'armchair', 'بوف': 'pouf', 'طاولة': 'table', 'ترابيزة': 'table', 'سفرة': 'dining table', 'مكتب': 'desk',
  'سرير': 'bed', 'دولاب': 'wardrobe', 'خزانة': 'cabinet', 'كومودينو': 'nightstand', 'تسريحة': 'dresser', 'مكتبة': 'bookshelf', 'رف': 'shelf', 'أرفف': 'shelves', 'بوفيه': 'sideboard',
  'نجفة': 'chandelier', 'نجف': 'chandelier', 'ثريا': 'chandelier', 'أباجورة': 'lamp', 'اباجورة': 'lamp', 'أباجورة أرضية': 'floor lamp', 'مصباح': 'lamp', 'إضاءة': 'light', 'اضاءة': 'light', 'سبوت': 'spotlight', 'آبليك': 'sconce', 'ابليك': 'sconce', 'فانوس': 'lantern', 'كشاف': 'spotlight', 'عمود إنارة': 'street lamp',
  'مزهرية': 'vase', 'فازة': 'vase', 'لوحة': 'painting', 'برواز': 'frame', 'مرآة': 'mirror', 'مراية': 'mirror', 'سجادة': 'rug', 'سجاد': 'rug', 'ستارة': 'curtain', 'ستائر': 'curtain', 'وسادة': 'pillow', 'مخدة': 'pillow', 'كتب': 'books', 'كتاب': 'book', 'ساعة': 'clock', 'تمثال': 'statue', 'منحوتة': 'sculpture', 'شمعة': 'candle', 'أطباق': 'plate', 'كوب': 'cup', 'فنجان': 'cup',
  'نبات': 'plant', 'نباتات': 'plant', 'زرع': 'plant', 'شجرة': 'tree', 'أشجار': 'tree', 'نخلة': 'palm tree', 'نخيل': 'palm tree', 'شجيرة': 'bush', 'زهور': 'flowers', 'ورد': 'flowers', 'صبار': 'cactus', 'عشب': 'grass', 'نجيل': 'grass',
  'ثلاجة': 'refrigerator', 'فرن': 'oven', 'بوتاجاز': 'stove', 'ميكروويف': 'microwave', 'غسالة': 'washing machine', 'مطبخ': 'kitchen', 'شفاط': 'hood', 'حلة': 'pot', 'طعام': 'food', 'فاكهة': 'fruit',
  'مرحاض': 'toilet', 'تواليت': 'toilet', 'حوض': 'sink', 'بانيو': 'bathtub', 'دش': 'shower', 'دوش': 'shower', 'خلاط': 'faucet', 'حنفية': 'faucet', 'حمام': 'bathroom',
  'تلفزيون': 'tv', 'شاشة': 'tv', 'كمبيوتر': 'computer', 'لابتوب': 'laptop', 'سماعة': 'speaker', 'تكييف': 'air conditioner', 'مكيف': 'air conditioner', 'مروحة': 'fan', 'موبايل': 'phone',
  'باب': 'door', 'بوابة': 'gate', 'شباك': 'window', 'نافذة': 'window', 'سلم': 'stairs', 'درج': 'stairs', 'عمود': 'column', 'درابزين': 'railing', 'كرنيش': 'cornice', 'مدفأة': 'fireplace', 'دفاية': 'fireplace', 'مبنى': 'building', 'بيت': 'house', 'فيلا': 'villa',
  'مقعد': 'bench', 'دكة': 'bench', 'سور': 'fence', 'مظلة': 'umbrella', 'برجولة': 'pergola', 'نافورة': 'fountain', 'مسبح': 'pool', 'حمام سباحة': 'pool', 'مرجيحة': 'swing', 'صندوق قمامة': 'trash bin',
  'سيارة': 'car', 'عربية': 'car', 'دراجة': 'bicycle', 'موتوسيكل': 'motorcycle', 'شخص': 'person', 'أشخاص': 'people', 'ناس': 'people', 'رجل': 'man', 'امرأة': 'woman', 'طفل': 'child',
  'صخرة': 'rock', 'صخور': 'rock', 'حجر': 'stone', 'جذع': 'log', 'صندوق': 'box', 'برميل': 'barrel', 'سلة': 'basket', 'أدوات': 'tools', 'سلم خشبي': 'ladder', 'بيانو': 'piano', 'جيتار': 'guitar',
  'خشب': 'wooden', 'خشبي': 'wooden', 'معدني': 'metal', 'جلد': 'leather', 'قماش': 'fabric', 'زجاج': 'glass', 'رخام': 'marble', 'مودرن': 'modern', 'حديث': 'modern', 'كلاسيك': 'classic', 'كلاسيكي': 'classic', 'فخم': 'luxury', 'فاخر': 'luxury', 'قديم': 'vintage', 'خارجي': 'outdoor', 'داخلي': 'indoor', 'مكتبي': 'office',
  'أبيض': 'white', 'ابيض': 'white', 'أسود': 'black', 'اسود': 'black', 'رمادي': 'grey', 'بيج': 'beige', 'بني': 'brown', 'ذهبي': 'gold',
};
export function toModelQuery(text) {
  const words = String(text || '').toLowerCase().replace(/[،,]/g, ' ').split(/\s+/).filter(Boolean), out = [];
  for (let i = 0; i < words.length; i++) {
    const two = words[i] + ' ' + (words[i + 1] || '');
    if (AR[two]) { out.push(AR[two]); i++; continue; }
    const w = words[i].replace(/^ال/, '');
    if (AR[words[i]]) out.push(AR[words[i]]); else if (AR[w]) out.push(AR[w]); else if (/[a-z0-9]/.test(w)) out.push(w);
  }
  return [...new Set(out)].join(' ');
}

/* ---------- Poly Haven ---------- */
let phCache = null;
async function phList() {
  if (!phCache) phCache = phModels().then(list => list.map(x => ({ ...x, ...classifyModel(x.name, x.tags, x.cats), author: 'Poly Haven', license: 'CC0', licSlug: 'cc0', faces: x.polycount || 0 }))).catch(e => { phCache = null; throw e; });
  return phCache;
}

/* ---------- Sketchfab ---------- */
const SF = 'https://api.sketchfab.com/v3';
const COMMERCIAL = ['cc0', 'by', 'by-sa', 'by-nd'];
const LIC_AR = { cc0: 'CC0 (بلا شروط)', by: 'CC BY (اذكر المؤلف)', 'by-sa': 'CC BY-SA', 'by-nd': 'CC BY-ND', 'by-nc': 'CC BY-NC (غير تجاري)', 'by-nc-sa': 'CC BY-NC-SA (غير تجاري)', 'by-nc-nd': 'CC BY-NC-ND (غير تجاري)' };
const licSlugOf = (l) => {
  if (!l) return '';
  if (typeof l === 'string') return l;
  if (l.slug) return l.slug;
  const s = String(l.label || l.fullName || '').toLowerCase();
  if (s.includes('cc0') || s.includes('public domain')) return 'cc0';
  if (!/attribution|cc[ -]by|creative/.test(s)) return s ? 'other' : '';
  return 'by' + (s.includes('noncommercial') || s.includes('non-commercial') ? '-nc' : '') + (s.includes('sharealike') || s.includes('share-alike') ? '-sa' : '') + (s.includes('noderivatives') || s.includes('no-derivatives') || s.includes('noderivs') ? '-nd' : '');
};
function sfNorm(r) {
  const imgs = (r.thumbnails?.images || []).slice().sort((a, b) => a.width - b.width);
  const th = imgs.find(i => i.width >= 256) || imgs.at(-1) || {};
  const lic = licSlugOf(r.license);
  const tags = (r.tags || []).map(t => String(t.name || t.slug || t).toLowerCase()), cats = (r.categories || []).map(c => String(c.name || c.slug || c).toLowerCase());
  return { src: 'sf', id: r.uid, name: r.name || 'Model', thumb: th.url || '', author: r.user?.displayName || r.user?.username || '', authorUrl: r.user?.profileUrl || (r.user?.username ? `https://sketchfab.com/${r.user.username}` : ''),
    url: r.viewerUrl || `https://sketchfab.com/3d-models/${r.uid}`, license: LIC_AR[lic] || (r.license?.label || ''), licSlug: lic, faces: r.faceCount || 0, pop: r.likeCount || 0, tags, hasSource: !!(r.archives?.source?.length || r.archives?.source?.size), ...classifyModel(r.name, tags, [], true) };
}
async function sfSearch({ q = '', cat = '', cursorUrl = '', commercial = true, staff = false, sort = '', tag = '' }) {
  let p;
  if (cursorUrl) p = new URL(cursorUrl).searchParams;
  else {
    p = new URLSearchParams({ type: 'models', downloadable: 'true', count: '24' });
    if (q) p.set('q', q);
    if (cat) p.set('categories', cat);
    if (staff) p.set('staffpicked', 'true');
    if (sort) p.set('sort_by', sort);
    if (tag) p.set('tags', tag);
    p.set('archives_flavours', 'true');
  }
  // عبر خادم الموقع (حتى لا يمنع المتصفح الاتصال المباشر بـ Sketchfab)
  const r = await fetch('/api/sketchfab?' + p);
  if (!r.ok) throw new Error('تعذّر الاتصال بمكتبة Sketchfab (' + r.status + ').');
  const d = await r.json();
  const url = d.next || '';
  let items = (d.results || []).map(sfNorm);
  if (commercial) items = items.filter(x => !x.licSlug || COMMERCIAL.includes(x.licSlug));
  return { items, next: url };
}

// تسجيل الدخول: OAuth (إذا ضبط المدير معرّف التطبيق) أو مفتاح API الشخصي من حساب المستخدم
const AUTH_KEY = 'itq-sf-auth';
const getAuth = () => { try { const a = JSON.parse(localStorage.getItem(AUTH_KEY) || 'null'); if (a && (!a.exp || a.exp > Date.now())) return a; } catch { } return null; };
const setAuth = (a) => { try { a ? localStorage.setItem(AUTH_KEY, JSON.stringify(a)) : localStorage.removeItem(AUTH_KEY); } catch { } };
function oauthLogin(clientId) {
  return new Promise((res, rej) => {
    const redirect = location.origin + '/sketchfab-callback.html';
    const w = window.open(`https://sketchfab.com/oauth2/authorize/?response_type=token&client_id=${encodeURIComponent(clientId)}&redirect_uri=${encodeURIComponent(redirect)}`, 'sfauth', 'width=520,height=720');
    if (!w) return rej(new Error('اسمح بالنوافذ المنبثقة لتسجيل الدخول.'));
    const onMsg = (e) => {
      if (e.origin !== location.origin || e.data?.type !== 'sf-auth') return;
      window.removeEventListener('message', onMsg);
      if (e.data.token) { const a = { type: 'oauth', value: e.data.token, exp: Date.now() + (Number(e.data.expires) || 2592000) * 1000 }; setAuth(a); res(a); } else rej(new Error('لم يكتمل تسجيل الدخول.'));
    };
    window.addEventListener('message', onMsg);
  });
}
async function sfDownloadInfo(uid, auth) {
  const r = await fetch('/api/sketchfab', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ uid, auth: (auth.type === 'oauth' ? 'Bearer ' : 'Token ') + auth.value }) });
  if (r.status === 401 || r.status === 403) { setAuth(null); throw new Error('انتهت صلاحية تسجيل الدخول إلى Sketchfab أو المفتاح غير صحيح. سجّل الدخول مرة أخرى.'); }
  if (!r.ok) throw new Error('تعذّر طلب التنزيل من Sketchfab (' + r.status + ').');
  return r.json();
}
async function sfModelInfo(uid) { try { const r = await fetch('/api/sketchfab?model=' + encodeURIComponent(uid)); if (r.ok) return r.json(); } catch { } return null; }

/* ---------- تحويل glTF إلى OBJ + MTL + خرائط PBR ---------- */
const safe = (s) => String(s || 'mat').normalize('NFKD').replace(/[^\w-]/g, '_').replace(/_+/g, '_').slice(0, 40) || 'mat';
async function canvasPng(c) { return new Promise(res => c.toBlob(res, 'image/png')); }
function imgCanvas(img) { const c = document.createElement('canvas'); c.width = img.width; c.height = img.height; c.getContext('2d').drawImage(img, 0, 0); return c; }
function channelCanvas(src, ch) {
  const c = document.createElement('canvas'); c.width = src.width; c.height = src.height;
  const x = c.getContext('2d'), d = src.getContext('2d').getImageData(0, 0, src.width, src.height), o = x.createImageData(src.width, src.height);
  for (let i = 0; i < d.data.length; i += 4) { const v = d.data[i + ch]; o.data[i] = o.data[i + 1] = o.data[i + 2] = v; o.data[i + 3] = 255; }
  x.putImageData(o, 0, 0); return c;
}
export async function gltfZipToObj(zipBlob, baseName, onStep = () => { }) {
  const [{ GLTFLoader }, THREE, { libs }] = await Promise.all([import('/vendor/three/GLTFLoader.js'), import('/vendor/three/three.module.min.js'), import('../ui.js')]);
  const JSZip = await libs.jszip();
  let urls = {}, mainUrl = '', isGlb = false;
  const name = (zipBlob.name || '').toLowerCase();
  if (name.endsWith('.glb')) { mainUrl = URL.createObjectURL(zipBlob); isGlb = true; }
  else {
    const zip = await JSZip.loadAsync(zipBlob);
    for (const [p, f] of Object.entries(zip.files)) {
      if (f.dir) continue;
      const b = await f.async('blob'); const u = URL.createObjectURL(b);
      urls[p.replace(/\\/g, '/')] = u; urls[p.split('/').pop()] = urls[p.split('/').pop()] || u;
      if (/\.gltf$/i.test(p)) mainUrl = u; else if (!mainUrl && /\.glb$/i.test(p)) { mainUrl = u; isGlb = true; }
    }
  }
  if (!mainUrl) throw new Error('لم أجد ملف glTF داخل الحزمة.');
  onStep('جارٍ قراءة الموديل…');
  const mgr = new THREE.LoadingManager();
  const known = new Set(Object.values(urls).concat(mainUrl));
  mgr.setURLModifier((u) => {
    if (known.has(u) || u.startsWith('data:')) return u;
    // المسارات النسبية تُحل على رابط blob الرئيسي، فنستخرج المسار ونطابقه بملفات الحزمة
    const rel = decodeURIComponent(u.replace(/^blob:/, '').replace(/^[a-z]+:\/\/[^/]+\//i, '').split('?')[0]);
    const base = rel.split('/').pop();
    return urls[rel] || urls[rel.replace(/^\.\//, '')] || urls[base] || u;
  });
  const gltf = await new Promise((res, rej) => new GLTFLoader(mgr).load(mainUrl, res, undefined, rej));
  const scene = gltf.scene; scene.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(scene), size = box.getSize(new THREE.Vector3());
  // الكتابة
  onStep('جارٍ التحويل إلى OBJ…');
  const lines = [`# ITQAN Tools — converted from glTF (${baseName})`, `mtllib ${baseName}.mtl`], mats = new Map(), files = [];
  let vOff = 1, tOff = 1, nOff = 1, meshN = 0;
  const v = new THREE.Vector3(), n = new THREE.Vector3(), nm = new THREE.Matrix3();
  const matName = (m) => { if (!mats.has(m)) mats.set(m, safe(m.name || 'mat') + '_' + mats.size); return mats.get(m); };
  scene.traverse((o) => {
    if (!o.isMesh || !o.geometry?.attributes?.position) return;
    const g = o.geometry, pos = g.attributes.position, nor = g.attributes.normal, uv = g.attributes.uv, idx = g.index;
    nm.getNormalMatrix(o.matrixWorld);
    lines.push(`o ${safe(o.name || 'mesh')}_${meshN++}`);
    for (let i = 0; i < pos.count; i++) { v.fromBufferAttribute(pos, i).applyMatrix4(o.matrixWorld); lines.push(`v ${v.x.toFixed(6)} ${v.y.toFixed(6)} ${v.z.toFixed(6)}`); }
    if (uv) for (let i = 0; i < uv.count; i++) lines.push(`vt ${uv.getX(i).toFixed(6)} ${(1 - uv.getY(i)).toFixed(6)}`);
    if (nor) for (let i = 0; i < nor.count; i++) { n.fromBufferAttribute(nor, i).applyMatrix3(nm).normalize(); lines.push(`vn ${n.x.toFixed(4)} ${n.y.toFixed(4)} ${n.z.toFixed(4)}`); }
    const mlist = Array.isArray(o.material) ? o.material : [o.material];
    const groups = g.groups.length ? g.groups : [{ start: 0, count: idx ? idx.count : pos.count, materialIndex: 0 }];
    const flip = o.matrixWorld.determinant() < 0;
    for (const gr of groups) {
      lines.push(`usemtl ${matName(mlist[gr.materialIndex] || mlist[0])}`);
      const end = Math.min(gr.start + gr.count, idx ? idx.count : pos.count);
      for (let k = gr.start; k + 2 < end; k += 3) {
        let a = idx ? idx.getX(k) : k, b = idx ? idx.getX(k + 1) : k + 1, c = idx ? idx.getX(k + 2) : k + 2;
        if (flip) [b, c] = [c, b];
        const f = (i) => `${i + vOff}/${uv ? i + tOff : ''}/${nor ? i + nOff : ''}`.replace(/\/\/$/, '').replace(/\/$/, '');
        lines.push(`f ${f(a)} ${f(b)} ${f(c)}`);
      }
    }
    vOff += pos.count; if (uv) tOff += uv.count; if (nor) nOff += nor.count;
  });
  // الخامات والخرائط
  onStep('جارٍ تجهيز الخامات…');
  const mtl = [], table = [];
  for (const [m, mn] of mats) {
    const t = { name: mn, base: '', normal: '', rough: '', metal: '', ao: '', opacity: '', color: m.color ? m.color.getHexString() : 'cccccc', roughness: m.roughness ?? 0.6, metalness: m.metalness ?? 0, alpha: m.opacity ?? 1 };
    const save = async (tex, suffix, conv) => {
      const img = tex?.image; if (!img || !img.width) return '';
      let c = imgCanvas(img); if (conv) c = conv(c);
      const f = `textures/${mn}_${suffix}.png`; files.push([f, await canvasPng(c)]); return f;
    };
    t.base = await save(m.map, 'basecolor');
    t.normal = await save(m.normalMap, 'normal');
    if (m.roughnessMap) { t.rough = await save(m.roughnessMap, 'roughness', c => channelCanvas(c, 1)); }
    if (m.metalnessMap) { t.metal = await save(m.metalnessMap, 'metalness', c => channelCanvas(c, 2)); }
    if (m.aoMap) t.ao = await save(m.aoMap, 'ao', c => channelCanvas(c, 0));
    if (m.alphaMap) t.opacity = await save(m.alphaMap, 'opacity');
    const col = m.color || { r: 0.8, g: 0.8, b: 0.8 };
    mtl.push(`newmtl ${mn}`, `Kd ${col.r.toFixed(4)} ${col.g.toFixed(4)} ${col.b.toFixed(4)}`, 'Ks 0.04 0.04 0.04', `d ${(m.opacity ?? 1).toFixed(3)}`);
    if (t.base) mtl.push(`map_Kd ${t.base}`);
    mtl.push('');
    table.push(t);
  }
  Object.values(urls).forEach(u => URL.revokeObjectURL(u)); if (isGlb) URL.revokeObjectURL(mainUrl);
  files.unshift([`${baseName}.obj`, new Blob([lines.join('\n')], { type: 'text/plain' })], [`${baseName}.mtl`, new Blob([mtl.join('\n')], { type: 'text/plain' })]);
  return { files, table, size: [size.x, size.y, size.z], meshes: meshN };
}

// سكربت ماكس: استيراد OBJ، تصحيح الاتجاه (Y للأعلى ← Z للأعلى) والمقياس بالمتر، ثم خامات Physical بكل الخرائط
export function objImportScript(x, baseName, table, size) {
  const ascii = (s) => String(s || '').replace(/[^\x20-\x7e]/g, '').replace(/"/g, "'");
  const rows = table.map(t => `#("${t.name}", "${t.base}", "${t.normal}", "${t.rough}", "${t.metal}", "${t.ao}", "${t.opacity}", ${Number(t.roughness).toFixed(3)}, ${Number(t.metalness).toFixed(3)}, (color ${parseInt(t.color.slice(0, 2), 16)} ${parseInt(t.color.slice(2, 4), 16)} ${parseInt(t.color.slice(4, 6), 16)}))`).join(',\n\t\t');
  return `-- ITQAN Tools | Import model: ${ascii(x.name)}
-- Supported: 3ds Max 2017 - 2027 (OBJ import + Physical Material)
-- Source: ${ascii(x.url)}
-- Author: ${ascii(x.author)} | License: ${ascii(x.licSlug || x.license)} — keep this credit with the model (Provided by Sketchfab).
-- Drag this file into the 3ds Max viewport (or Scripting > Run Script).
(
	local dir = getFilenamePath (getThisScriptFilename())
	local f = dir + "${baseName}.obj"
	local SX = ${size[0].toFixed(5)}, SY = ${size[1].toFixed(5)}, SZ = ${size[2].toFixed(5)}  -- glTF size in meters (Y is up)
	local MATS = #(
		${rows || ''}
	)
	fn bmp p linear:false =
	(
		local b = Bitmaptexture filename:p
		if linear then try (b.bitmap = openBitMap p gamma:1.0) catch ()
		b
	)
	fn physFor en dir =
	(
		local m = PhysicalMaterial name:en[1]
		m.base_color = en[10]
		m.roughness = en[8]
		m.metalness = en[9]
		if en[2] != "" then try (m.base_color_map = bmp (dir + en[2])) catch ()
		if en[3] != "" then try (m.bump_map = Normal_Bump normal_map:(bmp (dir + en[3]) linear:true); m.bump_map_amt = 1.0) catch ()
		if en[4] != "" then try (m.roughness_map = bmp (dir + en[4]) linear:true) catch ()
		if en[5] != "" then try (m.metalness_map = bmp (dir + en[5]) linear:true) catch ()
		if en[7] != "" then try (m.cutout_map = bmp (dir + en[7]) linear:true) catch ()
		m
	)
	fn findEntry nm =
	(
		local hit = undefined
		for e in MATS while hit == undefined do if (matchPattern nm pattern:(en[1] + "*")) or (matchPattern en[1] pattern:(nm + "*")) then hit = e
		hit
	)
	if not (doesFileExist f) then messageBox ("Model file not found:\\n" + f) title:"ITQAN Tools"
	else
	(
		local before = objects as array
		importFile f #noPrompt using:ObjImp
		local newObjs = for o in objects where (findItem before o) == 0 collect o
		if newObjs.count == 0 then messageBox "Nothing was imported." title:"ITQAN Tools"
		else
		(
			fn bboxOf objs = (local mn = [1e30, 1e30, 1e30], mx = -mn; for o in objs do (mn.x = amin #(mn.x, o.min.x); mn.y = amin #(mn.y, o.min.y); mn.z = amin #(mn.z, o.min.z); mx.x = amax #(mx.x, o.max.x); mx.y = amax #(mx.y, o.max.y); mx.z = amax #(mx.z, o.max.z)); #(mn, mx))
			local bb = bboxOf newObjs, d = bb[2] - bb[1]
			-- orientation: if the importer kept Y up, turn it to Z up
			if SX > 0 and d.x > 0 then
			(
				local want = SY / SX
				if abs (d.y / d.x - want) < abs (d.z / d.x - want) then
				(
					local m = matrix3 [1, 0, 0] [0, 0, 1] [0, -1, 0] [0, 0, 0]
					for o in newObjs do o.transform = o.transform * m
					bb = bboxOf newObjs; d = bb[2] - bb[1]
				)
			)
			-- scale: height in meters -> scene units
			if d.z > 0 and SY > 0 then
			(
				local s = (SY * (units.decodeValue "1m")) / d.z
				if abs (s - 1.0) > 0.001 then for o in newObjs do o.transform = o.transform * (scaleMatrix [s, s, s])
			)
			bb = bboxOf newObjs
			local shift = [-(bb[1].x + bb[2].x) / 2.0, -(bb[1].y + bb[2].y) / 2.0, -bb[1].z]
			for o in newObjs do o.pos += shift
			-- PBR materials
			local done = 0
			for o in newObjs where o.material != undefined do
			(
				local mt = o.material
				if classOf mt == Multimaterial then
				(
					for i = 1 to mt.numsubs do (local sm = mt[i]; if sm != undefined then (local en = findEntry sm.name; if en != undefined then (mt[i] = physFor en dir; done += 1)))
				)
				else (local en = findEntry mt.name; if en != undefined then (o.material = physFor en dir; done += 1))
			)
			local g = group newObjs name:(uniqueName "${keyOf(ascii(x.name)).slice(0, 30)}_")
			select g
			messageBox ("Imported " + (newObjs.count as string) + " object(s), " + (done as string) + " material(s) set up.\\nModel: ${ascii(x.name)}\\nBy ${ascii(x.author)} (${ascii(x.licSlug || 'CC')}) on Sketchfab.\\nFor Corona or V-Ray use Rendering > Scene Converter if needed.") title:"ITQAN Tools"
		)
	)
)
`;
}

/* ---------- واجهة التبويب ---------- */
const SITES = [
  ['3dsky', 'https://3dsky.org/3dmodels?query={q}&type=free'], ['CGTrader (مجاني)', 'https://www.cgtrader.com/free-3d-models?keywords={q}'], ['TurboSquid (مجاني)', 'https://www.turbosquid.com/Search/3D-Models/free/{q}'],
  ['Free3D', 'https://free3d.com/3d-models/{q}'], ['BlenderKit', 'https://www.blenderkit.com/asset-gallery?query={q}'], ['Poliigon', 'https://www.poliigon.com/search/{q}?type=model'], ['Archive3D', 'https://www.google.com/search?q=site%3Aarchive3d.net+{q}'],
];
export function renderModelsTab({ openWriter, phImportScript }) {
  const fmtN = (n) => (n || 0).toLocaleString('ar-SA-u-nu-latn');
  const q = h('input', { class: 'input', type: 'search', placeholder: 'ابحث بالعربية أو الإنجليزية: كنبة مودرن، نجفة كريستال، نخلة، كرسي خشب، sofa, chandelier…' });
  const srcSel = select([['all', 'كل المصادر'], ['ph', 'Poly Haven (CC0، FBX مباشر)'], ['sf', 'Sketchfab (أكثر من مليون موديل)']], 'all');
  const licSel = select([['com', 'مسموح تجاريًا'], ['cc0', 'CC0 فقط (بلا شروط)'], ['any', 'كل التراخيص المجانية']], 'com');
  const sortSel = select([['', 'الأنسب'], ['-likeCount', 'الأكثر إعجابًا'], ['-viewCount', 'الأكثر مشاهدة'], ['-publishedAt', 'الأحدث']], '');
  const staffChk = h('input', { type: 'checkbox' });
  const resSel = select([['1k', '1K'], ['2k', '2K'], ['4k', '4K']], '2k');
  // التصنيف حسب البرنامج أو الصيغة: Poly Haven يوفر FBX و Blender و glTF لكل موديل، وفي Sketchfab يُبحث بوسم برنامج المصدر
  const FMTS = { '': ['كل البرامج والصيغ', '', true], max: ['3ds Max', '3dsmax', true], fbx: ['FBX', 'fbx', true], obj: ['OBJ', 'obj', false], blend: ['Blender', 'blender', true], gltf: ['glTF / GLB', '', true],
    skp: ['SketchUp', 'sketchup', false], c4d: ['Cinema 4D', 'cinema4d', false], maya: ['Maya', 'maya', false], revit: ['Revit', 'revit', false] };
  const fmtSel = select(Object.entries(FMTS).map(([k, v]) => [k, v[0]]), '');
  const origChk = h('input', { type: 'checkbox' });
  const cats = h('div', { class: 'rs-chips' }), subs = h('div', { class: 'rs-chips rs-sub' });
  const grid = h('div', { class: 'rs-grid' }), info = h('p', { class: 'muted' });
  const more = h('button', { class: 'btn light hidden', type: 'button' }, 'عرض المزيد');
  const authBox = h('div', { class: 'note info md-auth' });
  const links = h('div', { class: 'note info rs-more-sites' });
  let cat = '', sub = '', sfNext = '', phAll = [], phShown = 0, sfShown = 0, sfHidden = 0, busy = false, loaded = false;

  function drawAuth() {
    const a = getAuth(), cid = CONFIG.models?.sketchfabClientId || '';
    authBox.innerHTML = '';
    if (a) {
      const out = h('button', { type: 'button', class: 'btn light sm' }, 'تسجيل الخروج');
      out.onclick = () => { setAuth(null); drawAuth(); };
      authBox.append(h('b', {}, 'Sketchfab: '), 'متصل — التنزيل المباشر مع التحويل إلى OBJ مفعّل. ', out);
      return;
    }
    authBox.append(h('b', {}, 'لتنزيل موديلات Sketchfab مباشرة: '), 'تحتاج إلى حساب مجاني في Sketchfab (شرط من Sketchfab للتنزيل عبر الواجهة البرمجية). ');
    if (cid) {
      const b = h('button', { type: 'button', class: 'btn sm' }, 'تسجيل الدخول بحساب Sketchfab');
      b.onclick = async () => { try { await oauthLogin(cid); drawAuth(); toast('تم تسجيل الدخول.'); } catch (e) { toast(e.message, true); } };
      authBox.append(b);
    } else {
      const inp = h('input', { class: 'input', dir: 'ltr', placeholder: 'API token', style: { maxWidth: '280px', display: 'inline-block' } });
      const b = h('button', { type: 'button', class: 'btn sm' }, 'حفظ');
      b.onclick = () => { const v = inp.value.trim(); if (v.length < 20) return toast('المفتاح غير صحيح.', true); setAuth({ type: 'token', value: v }); drawAuth(); toast('تم الحفظ في متصفحك فقط.'); };
      authBox.append('انسخ مفتاح API من ', h('a', { href: 'https://sketchfab.com/settings/password', target: '_blank', rel: 'noopener' }, 'إعدادات حسابك (Password & API)'), ' والصقه هنا: ', inp, ' ', b,
        h('div', { class: 'muted', style: { fontSize: '12px', marginTop: '4px' } }, 'يُحفظ المفتاح في متصفحك فقط ولا يُرسل إلى موقعنا. بدونه يفتح الموديل في صفحته على Sketchfab لتنزيله من هناك.'));
    }
  }

  function drawCats(counts) {
    cats.innerHTML = ''; subs.innerHTML = '';
    const chip = (label, n, on, fn) => h('button', { type: 'button', class: on ? 'on' : '', onclick: fn }, label, n != null ? h('small', {}, ' ' + fmtN(n)) : null);
    cats.append(chip('الكل', null, !cat, () => { cat = ''; sub = ''; run(); }), ...MTAX.map(t => chip(t.ar, null, cat === t.id, () => { cat = t.id; sub = ''; run(); })));
    const t = MTAX_BY[cat];
    if (t) subs.append(chip('كل ' + t.ar, null, !sub, () => { sub = ''; run(); }), ...t.subs.map(([k, ar]) => chip(ar, counts?.[k], sub === k, () => { sub = k; run(); })));
  }

  const card = (x) => {
    const st = h('small', { class: 'rs-st' }, [x.src === 'ph' ? 'Poly Haven · FBX · Blend · glTF' : 'Sketchfab · glTF ← OBJ' + (x.hasSource ? ' · الملف الأصلي' : ''), x.faces ? fmtN(x.faces) + ' مضلع' : ''].filter(Boolean).join(' · '));
    const lic = h('em', { class: 'md-lic ' + (x.licSlug === 'cc0' ? 'cc0' : (x.licSlug || '').includes('nc') ? 'nc' : 'by') }, x.licSlug ? x.licSlug.toUpperCase() : 'CC');
    const by = x.src === 'sf' && x.author ? h('small', { class: 'md-by' }, 'بواسطة ' + x.author) : null;
    const btn = h('button', { type: 'button', class: 'rs-card md-card', title: x.name }, h('img', { src: x.thumb, alt: '', loading: 'lazy' }), lic, h('span', {}, x.name), by, st);
    btn.onclick = () => save(x, st, btn);
    return btn;
  };

  function phFilter(words) {
    const ws = words.split(/\s+/).filter(Boolean);
    if (!FMTS[fmtSel.value][2]) return [];
    return phAll.filter(x => (!cat || x.cat === cat) && (!sub || x.sub === sub) && (licSel.value !== 'cc0' || x.licSlug === 'cc0') &&
      (!ws.length || ws.every(w => (x.name + ' ' + x.tags.join(' ') + ' ' + x.cats.join(' ')).toLowerCase().includes(w))));
  }
  function sfQuery(words) {
    const node = MTAX_BY[cat]?.subs.find(s => s[0] === sub);
    const kw = node ? node[2][0] : (!words && cat ? CAT_Q[cat] || '' : '');
    return [words, kw && !words.includes(kw.split(' ')[0]) ? kw : ''].filter(Boolean).join(' ');
  }

  async function run(append = false) {
    if (busy) return; busy = true;
    if (!append) { grid.innerHTML = ''; sfNext = ''; phShown = 0; sfHidden = 0; grid.append(h('p', { class: 'muted center' }, 'جارٍ البحث في مكتبات الموديلات…')); }
    const words = toModelQuery(q.value), src = srcSel.value;
    let phRes = [], sfRes = [], err = '', sfErr = '';
    try {
      if (src !== 'sf') { if (!phAll.length) phAll = await phList(); phRes = phFilter(words).sort((a, b) => b.pop - a.pop); }
    } catch (e) { err = e.message; }
    try {
      if (src !== 'ph' && (append ? sfNext : true)) {
        const sq = sfQuery(words), tag = FMTS[fmtSel.value][1];
        // المشاهد الكاملة تظهر في تبويب «مشاهد» فقط، وتُستبعد من أقسام الموديلات (مع جلب دفعات إضافية لتعويضها)
        const keep = (x) => (cat === 'scenes' ? x.scene : !x.scene) && (licSel.value !== 'cc0' || x.licSlug === 'cc0');
        // داخل قسم موديلات: تُستبعد النتائج التي يدل اسمها بوضوح على قسم آخر (مثل مبنى داخل الأثاث)
        const inCat = (x) => !cat || cat === 'scenes' || cat === 'props' || x.cat === cat || (x.cat === 'props' && x.sub === 'general');
        let cursor = append ? sfNext : '', pages = 0;
        do {
          const r = await sfSearch({ q: sq, cat: cat ? MTAX_BY[cat].sf : '', cursorUrl: cursor, commercial: licSel.value === 'com', staff: staffChk.checked, sort: sortSel.value || (!sq ? '-likeCount' : ''), tag });
          sfRes.push(...r.items.filter(x => keep(x) && inCat(x))); sfHidden += r.items.filter(x => !keep(x)).length; cursor = sfNext = r.next; pages++;
        } while (sfNext && sfRes.length < 16 && pages < 3);
      }
    } catch (e) { sfErr = e.message; err = err || e.message; }
    sfShown = (append ? sfShown : 0) + sfRes.length;
    if (!append) {
      grid.innerHTML = '';
      const counts = {}; phAll.filter(x => x.cat === cat && FMTS[fmtSel.value][2]).forEach(x => counts[x.sub] = (counts[x.sub] || 0) + 1);
      drawCats(src === 'sf' ? null : counts);
    }
    const phPage = phRes.slice(phShown, phShown + 24); phShown += phPage.length;
    // دمج المصدرين بالتناوب (Poly Haven: تنزيل FBX مباشر — Sketchfab: أكبر مكتبة)
    const merged = []; for (let i = 0; i < Math.max(phPage.length, sfRes.length); i++) { if (sfRes[i]) merged.push(sfRes[i]); if (phPage[i]) merged.push(phPage[i]); }
    merged.forEach(x => grid.append(card(x)));
    if (!grid.children.length) grid.append(h('p', { class: 'muted center' }, err || 'لا توجد نتائج. جرّب كلمات أخرى، أو ابحث في المواقع الأخرى أدناه.'));
    const hasMore = phShown < phRes.length || !!sfNext;
    more.classList.toggle('hidden', !hasMore);
    const parts = [`المعروض الآن: ${fmtN(phShown + sfShown)}`];
    if (src !== 'sf') parts.push(FMTS[fmtSel.value][2] && cat !== 'scenes' ? `Poly Haven: ${fmtN(phShown)} من ${fmtN(phRes.length)}` : 'Poly Haven: لا يوفر هذه الصيغة أو المشاهد');
    if (src !== 'ph') parts.push(sfErr ? 'Sketchfab: تعذّر الاتصال الآن (' + sfErr + ')' : `Sketchfab: ${fmtN(sfShown)}` + (sfNext ? ' (والمزيد يُحمَّل تلقائيًا عند النزول)' : ''));
    if (sfHidden) parts.push(cat === 'scenes' ? `استُبعدت ${fmtN(sfHidden)} من الموديلات المفردة` : `نُقلت ${fmtN(sfHidden)} من المشاهد الكاملة إلى تبويب «مشاهد»`);
    info.textContent = parts.join(' · ') + '. اضغط أي موديل لتنزيله مع خاماته وسكربت استيراده إلى ماكس.';
    paintLinks(words);
    busy = false;
  }

  function paintLinks(words) {
    const term = encodeURIComponent(words || (MTAX_BY[cat]?.subs.find(s => s[0] === sub)?.[2][0]) || 'furniture');
    links.innerHTML = '';
    links.append(h('b', {}, 'مكتبات أخرى بالكلمات نفسها: '), ...SITES.flatMap(([t, u], i) => [i ? ' · ' : '', h('a', { href: u.replace('{q}', term), target: '_blank', rel: 'noopener' }, t)]));
  }

  async function save(x, st, btn) {
    if (btn.disabled) return;
    if (x.src === 'sf' && !getAuth()) { window.open(x.url, '_blank', 'noopener'); toast('سجّل الدخول إلى Sketchfab في الأعلى لتنزيل الموديلات وتحويلها مباشرة.', false, 7000); return; }
    const writer = await openWriter(); if (!writer) return;
    btn.disabled = true;
    try {
      const key = keyOf(x.name) + '_' + String(x.id).slice(0, 16), base = `Models/${key}/`;
      const out = [];
      if (x.src === 'ph') {
        st.textContent = 'جارٍ تجهيز الملفات…';
        const mf = await modelFiles(x.id, resSel.value, fmtSel.value === 'blend' ? ['blend', 'fbx', 'gltf'] : fmtSel.value === 'gltf' ? ['gltf', 'fbx', 'blend'] : ['fbx', 'gltf', 'blend']);
        const total = mf.files.reduce((a, f) => a + (f[2] || 0), 0) || 1, got = {};
        for (const [rel, url] of mf.files) {
          const r = await smartFetch(url, { onProgress: (g) => { got[rel] = g; st.textContent = `جارٍ التنزيل… ${Math.round(100 * Object.values(got).reduce((a, b) => a + b, 0) / total)}%`; } });
          out.push([base + rel, await r.blob()]);
        }
        out.push([base + `Import_${key}.ms`, new Blob(['﻿' + phImportScript(x, mf.files[0][0], mf.fmt).replace(/\r?\n/g, '\r\n')], { type: 'text/plain' })]);
        out.push([base + 'model_info.txt', new Blob(['﻿' + [`name=${x.name}`, 'source=Poly Haven', `url=${x.url}`, 'license=CC0 1.0 (public domain)', `format=${mf.fmt}`, `texture_resolution=${mf.res}`, 'max_versions=3ds Max 2016 - 2027', `category=${MTAX_BY[x.cat]?.ar} / ${mSubLabel(x.cat, x.sub)}`].join('\r\n')], { type: 'text/plain' })]);
      } else {
        st.textContent = 'جارٍ طلب التنزيل من Sketchfab…';
        const [dl, meta] = await Promise.all([sfDownloadInfo(x.id, getAuth()), sfModelInfo(x.id)]);
        const lic = meta?.license ? (meta.license.label || meta.license.slug || '') : x.license;
        const link = dl.gltf?.url || dl.glb?.url;
        if (!link) throw new Error('هذا الموديل غير متاح للتنزيل بصيغة glTF.');
        let zip;
        try {
          const r = await smartFetch(link);
          const total = +r.headers.get('content-length') || dl.gltf?.size || 0, rd = r.body.getReader(), parts = []; let got = 0;
          for (;;) { const { done, value } = await rd.read(); if (done) break; parts.push(value); got += value.length; st.textContent = `جارٍ التنزيل… ${total ? Math.round(100 * got / total) + '%' : Math.round(got / 1048576) + ' م.ب'}`; }
          zip = new Blob(parts); if (!dl.gltf?.url) zip = new File([zip], 'model.glb');
        } catch { window.open(link, '_blank'); throw new Error('منع المتصفح التنزيل المباشر، ففُتح الملف في نافذة جديدة. حوّله بعدها من «تحويل ملف glTF» أسفل الصفحة.'); }
        const conv = await gltfZipToObj(zip, key, (m) => st.textContent = m);
        conv.files.forEach(([p, b]) => out.push([base + p, b]));
        out.push([base + `${key}_original_gltf.zip`, zip]);
        // الملف الأصلي الذي رفعه المؤلف (مثل .max أو .blend أو .fbx) إن أتاحه
        if (origChk.checked && dl.source?.url) {
          try {
            if ((dl.source.size || 0) > 300 * 1048576) throw new Error('big');
            st.textContent = 'جارٍ تنزيل الملف الأصلي…';
            out.push([base + `Source_original/${key}_source.zip`, await (await smartFetch(dl.source.url)).blob()]);
          } catch { out.push([base + 'Source_original/LINK.txt', new Blob([`Original source file (download manually, link expires):\r\n${dl.source.url}\r\n`], { type: 'text/plain' })]); }
        }
        const xi = { ...x, license: lic };
        out.push([base + `Import_${key}.ms`, new Blob(['﻿' + objImportScript(xi, key, conv.table, conv.size).replace(/\r?\n/g, '\r\n')], { type: 'text/plain' })]);
        out.push([base + 'CREDITS.txt', new Blob(['﻿' + [`Model: ${x.name}`, `Author: ${x.author} ${x.authorUrl}`, `License: ${lic}`, `Source: ${x.url}`, 'Provided by Sketchfab (sketchfab.com).', '', 'Keep this credit with the model wherever you use it (required by CC BY licenses).'].join('\r\n')], { type: 'text/plain' })]);
      }
      try { if (x.thumb) out.push([base + 'preview.jpg', await (await fetch(x.thumb)).blob()]); } catch { }
      await writer.add(out);
      await writer.finish(`ITQAN_Model_${key}.zip`);
      st.textContent = '✓ حُفظ — شغّل ملف Import داخل ماكس'; st.classList.add('ok');
    } catch (e) { st.textContent = 'تعذّر: ' + e.message; st.classList.add('bad'); }
    btn.disabled = false;
  }

  // تحويل ملف glTF/GLB نزّله المستخدم بنفسه
  const convIn = h('input', { type: 'file', accept: '.zip,.glb', class: 'hidden' });
  const convBtn = h('button', { type: 'button', class: 'btn light sm' }, ico('upload', 15), 'تحويل ملف glTF أو GLB إلى OBJ لماكس');
  convBtn.onclick = () => convIn.click();
  convIn.onchange = async () => {
    const f = convIn.files[0]; convIn.value = ''; if (!f) return;
    const writer = await openWriter(); if (!writer) return;
    try {
      const key = keyOf(f.name.replace(/\.(zip|glb)$/i, '')), base = `Models/${key}/`;
      toast('جارٍ التحويل…');
      const conv = await gltfZipToObj(f, key, (m) => convBtn.lastChild.textContent = m);
      const x = { name: key, url: '', author: '', licSlug: '' };
      await writer.add([...conv.files.map(([p, b]) => [base + p, b]), [base + `Import_${key}.ms`, new Blob(['﻿' + objImportScript(x, key, conv.table, conv.size).replace(/\r?\n/g, '\r\n')], { type: 'text/plain' })]]);
      await writer.finish(`ITQAN_Model_${key}.zip`);
      toast(`تم التحويل: ${conv.meshes} جزء و${conv.table.length} خامة.`);
    } catch (e) { toast('تعذّر التحويل: ' + e.message, true); }
    convBtn.lastChild.textContent = 'تحويل ملف glTF أو GLB إلى OBJ لماكس';
  };

  // البحث يبدأ من «الكل»، ثم يُستنتج القسم من كلمات البحث إن أمكن (مثل: نجفة ← إضاءة / نجف)
  let tmr; q.oninput = () => { clearTimeout(tmr); tmr = setTimeout(() => {
    const w = toModelQuery(q.value); cat = ''; sub = '';
    if (w) { const c = classifyModel(w, [], [], true); if (!(c.cat === 'props' && c.sub === 'general')) { cat = c.cat; sub = c.sub; } }
    run();
  }, 500); };
  for (const el of [srcSel, licSel, sortSel, staffChk, fmtSel]) el.onchange = () => run();
  fmtSel.addEventListener('change', () => { origChk.checked = !!FMTS[fmtSel.value][1]; });
  more.onclick = () => run(true);
  // تحميل تلقائي للدفعة التالية عند الاقتراب من آخر النتائج
  if ('IntersectionObserver' in window) new IntersectionObserver((en) => { if (en.some(e => e.isIntersecting) && loaded && !busy && !more.classList.contains('hidden')) run(true); }, { rootMargin: '400px' }).observe(more);
  drawAuth();
  const el = h('div', {},
    h('div', { class: 'note info' }, 'أكبر مكتبات الموديلات المجانية في مكان واحد: Poly Haven (موديلات CC0 بجودة عالية تُنزّل FBX مباشرة) و Sketchfab (أكثر من مليون موديل بتراخيص Creative Commons). الموديلات مصنفة بأقسام عربية، والبحث بالعربية أو الإنجليزية. ماكس لا يفتح glTF بنفسه، فتُحوَّل موديلات Sketchfab تلقائيًا إلى OBJ بخاماتها مع سكربت يستوردها بالحجم والاتجاه الصحيحين ويجهز خامات PBR.'),
    authBox, q,
    h('div', { class: 'rs-filters' }, h('label', { class: 'field' }, h('span', {}, 'المصدر'), srcSel), h('label', { class: 'field' }, h('span', {}, 'الترخيص'), licSel), h('label', { class: 'field' }, h('span', {}, 'الترتيب (Sketchfab)'), sortSel),
      h('label', { class: 'field' }, h('span', {}, 'البرنامج / الصيغة'), fmtSel), h('label', { class: 'field' }, h('span', {}, 'دقة خامات Poly Haven'), resSel), h('label', { class: 'md-staff' }, staffChk, ' مختارات المحررين فقط (أعلى جودة)'), h('label', { class: 'md-staff', title: 'يُنزَّل مع الموديل الملف الأصلي الذي رفعه المؤلف في Sketchfab (مثل .max أو .blend أو .fbx) إن أتاحه' }, origChk, ' مع الملف الأصلي للمؤلف (Sketchfab)')),
    cats, subs, info, grid, h('div', { class: 'actions center' }, more), links,
    h('div', { class: 'row', style: { gap: '8px', marginTop: '8px' } }, convBtn, convIn),
    h('p', { class: 'muted credit' }, 'Powered by Poly Haven و Sketchfab. موديلات Sketchfab مقدَّمة من Sketchfab ولكل موديل ترخيصه: احتفظ بملف CREDITS.txt واذكر المؤلف عند الاستخدام (ما عدا CC0). التراخيص المسموح بها تجاريًا: CC0 و CC BY و CC BY-SA و CC BY-ND.'));
  return { el, activate: () => { if (!loaded) { loaded = true; run(); } } };
}
