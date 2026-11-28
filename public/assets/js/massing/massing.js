// أداة «مولّد الكتل والواجهات»: إنشاء مبنى ثلاثي الأبعاد سريعًا بالتحكم في المسقط والطوابق والواجهات والفتحات والكاسرات والشرفات والسقف والمدخل والخامات،
// مع معاينة فورية بالإضاءة والظلال، وتصدير OBJ لـ 3ds Max، وصورة PNG، وإرسال اللقطة مباشرة إلى استوديو Viz.
import { h, ico, toast, download, trackUse, libs } from '../ui.js';
import { buildBuilding, buildSite, polyArea, levelOf, heightOf } from './geometry.js';

const V = '/vendor/three/';
const SK = 'itq-massing';
export const DEFAULTS = {
  shape: 'rect', width: 24, depth: 16, wing: 7, segments: 32, floors: 6, groundH: 4.5, floorH: 3.3, plinth: 0.45,
  podium: 0, towerW: 60, towerD: 60, towerPos: 0, towerShape: 'rect', stepEvery: 0, stepDepth: 2.5, taper: 100, twist: 0, penthouse: false, penthouseScale: 75,
  facade: 'punched', groundType: 'shop', bay: 3.6, winW: 55, winH: 1.8, sill: 0.9, slitW: 0.7, reveal: 0.15, wallT: 0.25, slabT: 0.3, bandOut: 0, frames: 0, transom: true,
  balcony: 'none', balSides: 'front', balDepth: 1.5, rail: 'glass',
  fins: 0, finSides: 'all', finEvery: 1, shadeSides: 'all', overhang: 0, louvers: 0, vlouvers: 0, louverDepth: 0.25, mashSides: 'none', mashCover: 50,
  roof: 'flat', parapet: 1.1, pitch: 25, eave: 0.6, core: true,
  entType: 'canopy', entPos: 50, entW: 4, entCanopy: 2.5, entRecess: 1.5,
  cWall: '#e9e4da', cAccent: '#8a6f4d', cGlass: '#5b7a91', cMetal: '#5f6670', cPlinth: '#b9ad9b', cSlab: '#d9d4cb', cRoof: '#9a4a35', glassOpacity: 55,
  plotW: 40, plotD: 32, plotOffset: 0, setFront: 6, setBack: 3, setSide: 3, trees: 12, people: true, sunAz: 135, sunEl: 42, seed: 7, clay: false,
};
const PRESETS = [
  ['فيلا سكنية', { shape: 'rect', width: 18, depth: 14, floors: 2, groundH: 3.6, floorH: 3.4, facade: 'punched', groundType: 'same', winW: 50, frames: 0.15, balcony: 'checker', balSides: 'front', roof: 'flat', parapet: 1.2, entType: 'portico', entW: 3.5, plotW: 30, plotD: 28, cWall: '#efe9df', cAccent: '#7a5c3e' }],
  ['عمارة سكنية', { shape: 'rect', width: 22, depth: 18, floors: 6, facade: 'punched', groundType: 'shop', balcony: 'per-bay', balSides: 'fb', rail: 'glass', bandOut: 0.15, entType: 'canopy' }],
  ['برج مكاتب', { shape: 'rect', width: 30, depth: 30, floors: 24, groundH: 6, floorH: 3.8, facade: 'curtain', groundType: 'shop', fins: 0.45, finSides: 'all', finEvery: 2, roof: 'flat', entType: 'double', entW: 8, plotW: 60, plotD: 60, cGlass: '#4f6f86', cAccent: '#c9ccd1' }],
  ['بوديوم وبرج', { shape: 'rect', width: 50, depth: 40, floors: 20, podium: 4, towerW: 45, towerD: 55, towerPos: 30, facade: 'curtain', groundType: 'shop', bandOut: 0.3, entType: 'double', entW: 10, plotW: 70, plotD: 60, setFront: 8 }],
  ['مدرسة على شكل L', { shape: 'L', width: 50, depth: 40, wing: 12, floors: 3, groundH: 3.8, floorH: 3.8, facade: 'ribbon', winH: 1.6, groundType: 'same', overhang: 0.8, shadeSides: 'all', entType: 'canopy', entW: 6, plotW: 70, plotD: 60 }],
  ['فناء داخلي', { shape: 'O', width: 40, depth: 40, wing: 12, floors: 3, groundH: 4, facade: 'punched', groundType: 'arcade', mashSides: 'front', mashCover: 60, roof: 'flat', parapet: 1.4, entType: 'recessed', plotW: 60, plotD: 60, cWall: '#e6d5b8', cAccent: '#7b5a3a' }],
  ['برج ملتوٍ', { shape: 'rect', width: 26, depth: 26, floors: 32, floorH: 3.6, facade: 'curtain', groundType: 'shop', twist: 90, bandOut: 0.4, entType: 'double', plotW: 60, plotD: 60 }],
  ['مدرجات (تراسات)', { shape: 'rect', width: 40, depth: 30, floors: 8, stepEvery: 2, stepDepth: 3, facade: 'curtain', groundType: 'shop', balcony: 'continuous', balSides: 'front', balDepth: 1.2, rail: 'glass', roof: 'green', plotW: 60, plotD: 50 }],
  ['طراز تراثي (نجدي)', { shape: 'rect', width: 20, depth: 16, floors: 2, groundH: 3.8, floorH: 3.6, facade: 'slit', slitW: 0.5, groundType: 'same', parapet: 1.6, mashSides: 'front', mashCover: 40, roof: 'flat', entType: 'recessed', entW: 2.5, cWall: '#c9a27c', cAccent: '#6b4a2e', cPlinth: '#a7825d', plinth: 0.3 }],
  ['منزل بسقف مائل', { shape: 'rect', width: 14, depth: 10, floors: 2, groundH: 3.2, floorH: 3.0, facade: 'punched', groundType: 'same', winW: 45, roof: 'gable', pitch: 30, eave: 0.7, entType: 'canopy', entW: 2.5, entCanopy: 1.5, plotW: 24, plotD: 22, cWall: '#f2efe8', cRoof: '#7c3b2b' }],
];
const SIDES = [['all', 'كل الواجهات'], ['front', 'الأمامية فقط'], ['fb', 'الأمامية والخلفية'], ['sides', 'الجانبيتان'], ['nofront', 'كل الواجهات عدا الأمامية']];
// مخطط لوحة التحكم: [النوع، المفتاح، العنوان، ...]
const SCHEMA = [
  ['المسقط والكتلة', 'square-dashed', [
    ['sel', 'shape', 'شكل المسقط', [['rect', 'مستطيل'], ['L', 'حرف L'], ['U', 'حرف U'], ['T', 'حرف T'], ['H', 'حرف H'], ['O', 'فناء داخلي'], ['circle', 'دائري / بيضاوي'], ['tri', 'مثلث']]],
    ['num', 'width', 'العرض', 4, 150, 0.5, 'م'], ['num', 'depth', 'العمق', 4, 150, 0.5, 'م'],
    ['num', 'wing', 'عرض الجناح / الفناء', 3, 40, 0.5, 'م', (P) => ['L', 'U', 'T', 'H', 'O'].includes(P.shape)],
    ['num', 'segments', 'عدد أضلاع الدائرة', 12, 72, 1, '', (P) => P.shape === 'circle'],
  ]],
  ['الطوابق والارتفاعات', 'layers', [
    ['num', 'floors', 'عدد الطوابق', 1, 80, 1, ''], ['num', 'groundH', 'ارتفاع الطابق الأرضي', 2.8, 9, 0.1, 'م'], ['num', 'floorH', 'ارتفاع الطابق المتكرر', 2.8, 6, 0.1, 'م'],
    ['num', 'plinth', 'ارتفاع القاعدة عن الأرض', 0, 1.5, 0.05, 'م'], ['num', 'slabT', 'سمك البلاطة', 0.15, 0.6, 0.01, 'م'],
    ['num', 'podium', 'طوابق البوديوم (0 = بدون)', 0, 20, 1, ''],
    ['num', 'towerW', 'عرض البرج من البوديوم', 20, 100, 1, '%', (P) => P.podium > 0], ['num', 'towerD', 'عمق البرج من البوديوم', 20, 100, 1, '%', (P) => P.podium > 0],
    ['num', 'towerPos', 'إزاحة البرج للخلف', -100, 100, 5, '%', (P) => P.podium > 0], ['sel', 'towerShape', 'شكل البرج', [['rect', 'مستطيل'], ['circle', 'دائري'], ['L', 'L'], ['O', 'فناء']], (P) => P.podium > 0],
    ['num', 'stepEvery', 'تراجع متدرج كل (طوابق، 0 = بدون)', 0, 10, 1, ''], ['num', 'stepDepth', 'مقدار كل تراجع', 0.5, 8, 0.5, 'م', (P) => P.stepEvery > 0],
    ['num', 'taper', 'حجم الطابق الأخير (تدرج)', 30, 130, 1, '%'], ['num', 'twist', 'التواء البرج الكلي', -180, 180, 5, '°'],
    ['chk', 'penthouse', 'الطابق الأخير مرتد (بنتهاوس)'], ['num', 'penthouseScale', 'حجم البنتهاوس', 40, 95, 1, '%', (P) => P.penthouse],
  ]],
  ['الواجهات والفتحات', 'app-window', [
    ['sel', 'facade', 'نوع الواجهة', [['punched', 'نوافذ منفصلة'], ['ribbon', 'شريط زجاجي أفقي'], ['curtain', 'حائط ستاري زجاجي'], ['slit', 'فتحات رأسية ضيقة'], ['checker', 'نوافذ متناوبة (شطرنجي)'], ['random', 'نوافذ عشوائية'], ['solid', 'مصمتة']]],
    ['sel', 'groundType', 'الطابق الأرضي', [['shop', 'واجهة زجاجية (محلات)'], ['same', 'مثل باقي الطوابق'], ['arcade', 'رواق بأعمدة'], ['pilotis', 'أعمدة مفتوحة (بيلوتي)'], ['solid', 'مصمت']]],
    ['num', 'bay', 'عرض الموديول (البحر)', 1.2, 10, 0.1, 'م'],
    ['num', 'winW', 'عرض النافذة من الموديول', 15, 95, 1, '%', (P) => ['punched', 'checker'].includes(P.facade)],
    ['num', 'winH', 'ارتفاع النافذة', 0.6, 3.5, 0.05, 'م', (P) => ['punched', 'checker', 'ribbon', 'random'].includes(P.facade)],
    ['num', 'sill', 'ارتفاع الجلسة', 0, 1.5, 0.05, 'م', (P) => ['punched', 'checker', 'ribbon', 'random'].includes(P.facade)],
    ['num', 'slitW', 'عرض الفتحة الرأسية', 0.2, 1.5, 0.05, 'م', (P) => P.facade === 'slit'],
    ['num', 'reveal', 'عمق ارتداد الزجاج', 0.02, 0.6, 0.01, 'م'], ['num', 'wallT', 'سمك الجدار', 0.1, 0.6, 0.01, 'م'],
    ['num', 'bandOut', 'بروز أحزمة البلاطات', 0, 1.5, 0.05, 'م'], ['num', 'frames', 'بروز إطارات النوافذ (0 = بدون)', 0, 0.8, 0.05, 'م', (P) => P.facade !== 'curtain'],
    ['chk', 'transom', 'قاطع أفقي في الحائط الستاري', (P) => P.facade === 'curtain'],
    ['num', 'seed', 'رقم التنويع (للعشوائي)', 1, 999, 1, ''],
  ]],
  ['الشرفات', 'panel-top', [
    ['sel', 'balcony', 'الشرفات', [['none', 'بدون'], ['per-bay', 'لكل موديول'], ['continuous', 'مستمرة'], ['alternate', 'كل طابقين'], ['checker', 'متناوبة']]],
    ['sel', 'balSides', 'الواجهات', SIDES, (P) => P.balcony !== 'none'], ['num', 'balDepth', 'عمق الشرفة', 0.6, 4, 0.1, 'م', (P) => P.balcony !== 'none'],
    ['sel', 'rail', 'الدرابزين', [['glass', 'زجاج'], ['solid', 'مصمت'], ['metal', 'قضبان معدنية']], (P) => P.balcony !== 'none'],
  ]],
  ['الكاسرات والتظليل', 'sun', [
    ['sel', 'shadeSides', 'واجهات الكاسرات', SIDES], ['num', 'overhang', 'مظلة فوق النوافذ (عمق)', 0, 2, 0.05, 'م'],
    ['num', 'louvers', 'شرائح أفقية لكل نافذة', 0, 12, 1, ''], ['num', 'vlouvers', 'شرائح رأسية لكل نافذة', 0, 16, 1, ''], ['num', 'louverDepth', 'عمق الشرائح', 0.05, 0.8, 0.05, 'م'],
    ['num', 'fins', 'زعانف رأسية (عمق، 0 = بدون)', 0, 2, 0.05, 'م'], ['sel', 'finSides', 'واجهات الزعانف', SIDES, (P) => P.fins > 0], ['num', 'finEvery', 'زعانف في كل موديول', 1, 6, 1, '', (P) => P.fins > 0],
    ['sel', 'mashSides', 'مشربيات', [['none', 'بدون'], ...SIDES]], ['num', 'mashCover', 'نسبة النوافذ بالمشربية', 5, 100, 5, '%', (P) => P.mashSides !== 'none'],
  ]],
  ['السقف', 'house', [
    ['sel', 'roof', 'نوع السقف', [['flat', 'مسطح بدروة'], ['terrace', 'سطح مع برجولة'], ['green', 'سطح أخضر'], ['gable', 'جملوني'], ['hip', 'هرمي (أربعة ميول)'], ['shed', 'ميل واحد']]],
    ['num', 'parapet', 'ارتفاع الدروة', 0, 2.5, 0.05, 'م', (P) => !['gable', 'hip', 'shed'].includes(P.roof)],
    ['num', 'pitch', 'زاوية الميل', 5, 55, 1, '°', (P) => ['gable', 'hip', 'shed'].includes(P.roof)], ['num', 'eave', 'بروز الطنف', 0, 2, 0.05, 'م', (P) => ['gable', 'hip', 'shed'].includes(P.roof)],
    ['chk', 'core', 'غرفة الدرج والخدمات على السطح', (P) => !['gable', 'hip', 'shed'].includes(P.roof)],
  ]],
  ['المدخل', 'door-open', [
    ['sel', 'entType', 'نوع المدخل', [['canopy', 'باب زجاجي بمظلة'], ['recessed', 'مدخل غائر'], ['double', 'مدخل بارتفاع طابقين'], ['portico', 'رواق بأعمدة'], ['none', 'بدون']]],
    ['num', 'entPos', 'موضعه على الواجهة', 5, 95, 1, '%', (P) => P.entType !== 'none'], ['num', 'entW', 'عرض المدخل', 1.2, 20, 0.1, 'م', (P) => P.entType !== 'none'],
    ['num', 'entCanopy', 'عمق المظلة', 0, 6, 0.1, 'م', (P) => !['none', 'recessed'].includes(P.entType)], ['num', 'entRecess', 'عمق الغائر', 0.5, 5, 0.1, 'م', (P) => P.entType === 'recessed'],
  ]],
  ['الخامات والألوان', 'palette', [
    ['col', 'cWall', 'الجدران'], ['col', 'cAccent', 'الإطارات والزعانف والمشربيات'], ['col', 'cGlass', 'الزجاج'], ['num', 'glassOpacity', 'عتامة الزجاج', 15, 100, 1, '%'], ['col', 'cMetal', 'المعادن والكاسرات'],
    ['col', 'cPlinth', 'القاعدة والطابق الأرضي'], ['col', 'cSlab', 'البلاطات والأحزمة'], ['col', 'cRoof', 'قرميد السقف المائل'], ['chk', 'clay', 'نموذج أبيض (Clay) للإظهار بالذكاء الاصطناعي'],
  ]],
  ['الأرض والموقع والشمس', 'map', [
    ['num', 'plotW', 'عرض قطعة الأرض', 10, 300, 1, 'م'], ['num', 'plotD', 'عمق قطعة الأرض', 10, 300, 1, 'م'], ['num', 'plotOffset', 'إزاحة المبنى للخلف', -50, 50, 0.5, 'م'],
    ['num', 'setFront', 'الارتداد الأمامي', 0, 30, 0.5, 'م'], ['num', 'setBack', 'الارتداد الخلفي', 0, 30, 0.5, 'م'], ['num', 'setSide', 'الارتداد الجانبي', 0, 30, 0.5, 'م'],
    ['num', 'trees', 'عدد الأشجار', 0, 60, 1, ''], ['chk', 'people', 'أشخاص للمقياس'],
    ['num', 'sunAz', 'اتجاه الشمس', 0, 360, 1, '°'], ['num', 'sunEl', 'ارتفاع الشمس', 5, 85, 1, '°'],
  ]],
];

export async function renderMassing(root) {
  trackUse('massing');
  const [T, { OrbitControls }, { mergeGeometries }, { RoomEnvironment }] = await Promise.all([import(V + 'three.module.min.js'), import(V + 'OrbitControls.js'), import(V + 'BufferGeometryUtils.js'), import(V + 'RoomEnvironment.js')]);
  let P; try { P = { ...DEFAULTS, ...JSON.parse(localStorage.getItem(SK) || '{}') }; } catch { P = { ...DEFAULTS }; }
  const saveP = () => { try { localStorage.setItem(SK, JSON.stringify(P)); } catch { } };

  /* ----- المشهد ----- */
  const view = h('div', { class: 'ms-view' }), info = h('div', { class: 'ms-info' }), warn = h('div', { class: 'ms-warn hidden' });
  const renderer = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  renderer.setPixelRatio(Math.min(2, devicePixelRatio)); renderer.shadowMap.enabled = true; renderer.shadowMap.type = T.PCFSoftShadowMap;
  renderer.toneMapping = T.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05; renderer.outputColorSpace = T.SRGBColorSpace;
  view.append(renderer.domElement, info, warn);
  const scene = new T.Scene();
  const sky = document.createElement('canvas'); sky.width = 4; sky.height = 256; { const g = sky.getContext('2d'), gr = g.createLinearGradient(0, 0, 0, 256); gr.addColorStop(0, '#9fc3e6'); gr.addColorStop(0.6, '#dfe9f2'); gr.addColorStop(1, '#eef2f4'); g.fillStyle = gr; g.fillRect(0, 0, 4, 256); }
  const skyTex = new T.CanvasTexture(sky); skyTex.colorSpace = T.SRGBColorSpace; scene.background = skyTex;
  const pm = new T.PMREMGenerator(renderer); scene.environment = pm.fromScene(new RoomEnvironment(), 0.04).texture;
  const camera = new T.PerspectiveCamera(40, 1, 0.1, 5000);
  const controls = new OrbitControls(camera, renderer.domElement); controls.enableDamping = true; controls.maxPolarAngle = Math.PI * 0.495;
  const hemi = new T.HemisphereLight(0xdfeaff, 0xb9a98f, 0.9); scene.add(hemi);
  const sun = new T.DirectionalLight(0xfff3df, 2.6); sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096); sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.03; scene.add(sun, sun.target);
  const ground = new T.Mesh(new T.PlaneGeometry(4000, 4000), new T.MeshStandardMaterial({ color: 0xc8c3b8, roughness: 1 })); ground.rotation.x = -Math.PI / 2; ground.position.y = -0.05; ground.receiveShadow = true; scene.add(ground);
  const group = new T.Group(); scene.add(group);

  // خامة المشربية: شبكة هندسية شفافة
  const lattice = (() => { const c = document.createElement('canvas'); c.width = c.height = 128; const x = c.getContext('2d'); x.fillStyle = '#fff'; x.fillRect(0, 0, 128, 128); x.globalCompositeOperation = 'destination-out'; for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) { x.beginPath(); const cx = i * 32 + 16, cy = j * 32 + 16; x.moveTo(cx, cy - 11); x.lineTo(cx + 11, cy); x.lineTo(cx, cy + 11); x.lineTo(cx - 11, cy); x.closePath(); x.fill(); } const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(3, 3); return t; })();
  const mats = {};
  function material(name) {
    const clay = P.clay, col = (c) => new T.Color(clay ? '#f2f2f0' : c);
    const def = {
      wall: () => new T.MeshStandardMaterial({ color: col(P.cWall), roughness: 0.85 }),
      plinth: () => new T.MeshStandardMaterial({ color: col(P.cPlinth), roughness: 0.9 }),
      slab: () => new T.MeshStandardMaterial({ color: col(P.cSlab), roughness: 0.85 }),
      band: () => new T.MeshStandardMaterial({ color: col(P.cSlab), roughness: 0.8 }),
      roof: () => new T.MeshStandardMaterial({ color: col('#bdb7ad'), roughness: 0.95 }),
      roofTile: () => new T.MeshStandardMaterial({ color: col(P.cRoof), roughness: 0.8, side: T.DoubleSide }),
      frame: () => new T.MeshStandardMaterial({ color: col(P.cAccent), roughness: 0.7 }),
      fin: () => new T.MeshStandardMaterial({ color: col(P.cAccent), roughness: 0.6, metalness: 0.1 }),
      canopy: () => new T.MeshStandardMaterial({ color: col(P.cAccent), roughness: 0.6 }),
      pergola: () => new T.MeshStandardMaterial({ color: col(P.cAccent), roughness: 0.7 }),
      metal: () => new T.MeshStandardMaterial({ color: col(P.cMetal), roughness: 0.4, metalness: 0.6 }),
      mullion: () => new T.MeshStandardMaterial({ color: col(P.cMetal), roughness: 0.4, metalness: 0.6 }),
      glass: () => clay ? new T.MeshStandardMaterial({ color: 0x9aa4ad, roughness: 0.2, metalness: 0.2 }) : new T.MeshPhysicalMaterial({ color: new T.Color(P.cGlass), roughness: 0.05, metalness: 0.15, transparent: true, opacity: P.glassOpacity / 100, envMapIntensity: 1.6 }),
      spandrel: () => new T.MeshStandardMaterial({ color: col(new T.Color(P.cGlass).multiplyScalar(0.55).getStyle()), roughness: 0.2, metalness: 0.3 }),
      mashrabiya: () => new T.MeshStandardMaterial({ color: col(P.cAccent), roughness: 0.7, alphaMap: lattice, alphaTest: 0.5, side: T.DoubleSide }),
      green: () => new T.MeshStandardMaterial({ color: col('#6f8f4e'), roughness: 1 }),
      plot: () => new T.MeshStandardMaterial({ color: col('#d8d2c4'), roughness: 1 }),
      setback: () => new T.MeshBasicMaterial({ color: 0xd9480f }),
      trunk: () => new T.MeshStandardMaterial({ color: col('#6b4f3a'), roughness: 1 }),
      tree: () => new T.MeshStandardMaterial({ color: col('#5f7f45'), roughness: 1 }),
      people: () => new T.MeshStandardMaterial({ color: col('#3f4a57'), roughness: 0.8 }),
    };
    mats[name]?.dispose(); mats[name] = (def[name] || def.wall)(); mats[name].name = name; return mats[name];
  }
  let built = null, fitted = false;
  function rebuild() {
    for (const m of [...group.children]) { m.geometry.dispose(); group.remove(m); }
    let b, site;
    try { b = buildBuilding(T, P); site = buildSite(T, P, b.plans); } catch (e) { console.error(e); toast('تعذّر بناء الكتلة بهذه القيم: ' + e.message, true); return; }
    for (const [name, list] of [...b.buckets, ...site]) {
      if (!list.length) continue;
      for (const g of list) { if (!g.attributes.uv) g.setAttribute('uv', new T.Float32BufferAttribute(new Float32Array(g.attributes.position.count * 2), 2)); for (const k of Object.keys(g.attributes)) if (!['position', 'normal', 'uv'].includes(k)) g.deleteAttribute(k); g.clearGroups?.(); }
      const geo = mergeGeometries(list, false); list.forEach(g => g.dispose()); if (!geo) continue;
      if (name === 'mashrabiya') { const p = geo.attributes.position, uv = geo.attributes.uv; for (let i = 0; i < p.count; i++) uv.setXY(i, (p.getX(i) + p.getZ(i)) / 1.2, p.getY(i) / 1.2); lattice.repeat.set(1, 1); }
      const mesh = new T.Mesh(geo, material(name)); mesh.name = name;
      mesh.castShadow = !['glass', 'plot', 'setback'].includes(name); mesh.receiveShadow = name !== 'setback';
      mesh.userData.building = !['plot', 'setback', 'trunk', 'tree', 'people'].includes(name);
      group.add(mesh);
    }
    built = b; updateSun(); updateInfo();
    if (!fitted) { fitted = true; setView('persp'); }
  }
  function bboxB() { const bb = new T.Box3(); group.children.filter(m => m.userData.building).forEach(m => bb.expandByObject(m)); return bb; }
  function updateSun() {
    const bb = bboxB(), c = bb.getCenter(new T.Vector3()), r = Math.max(20, bb.getSize(new T.Vector3()).length() * 0.75 + Math.max(P.plotW, P.plotD) * 0.5);
    const az = P.sunAz * Math.PI / 180, el = P.sunEl * Math.PI / 180;
    sun.position.set(c.x + Math.sin(az) * Math.cos(el) * r * 2, c.y + Math.sin(el) * r * 2, c.z + Math.cos(az) * Math.cos(el) * r * 2); sun.target.position.copy(c);
    const sc = sun.shadow.camera; sc.left = sc.bottom = -r; sc.right = sc.top = r; sc.near = 0.5; sc.far = r * 5; sc.updateProjectionMatrix();
  }
  function setView(v) {
    const bb = bboxB(), c = bb.getCenter(new T.Vector3()), s = bb.getSize(new T.Vector3()), R = Math.max(s.x, s.y, s.z, 8);
    const d = R * 1.6;
    if (v === 'front') camera.position.set(c.x, c.y, c.z + d * 1.1);
    else if (v === 'side') camera.position.set(c.x + d * 1.1, c.y, c.z);
    else if (v === 'top') camera.position.set(c.x, c.y + d * 1.5, c.z + 0.01);
    else if (v === 'bird') camera.position.set(c.x - d * 0.9, c.y + d * 1.1, c.z + d * 0.9);
    else if (v === 'eye') { camera.position.set(c.x - s.x * 0.3, 1.6, c.z + s.z / 2 + Math.max(15, s.y * 0.9)); controls.target.set(c.x, Math.min(s.y * 0.45, 25), c.z); controls.update(); return; }
    else camera.position.set(c.x + d * 0.75, c.y + d * 0.35, c.z + d * 0.95);
    controls.target.copy(c); controls.update();
  }
  function updateInfo() {
    const plans = built.plans, gfa = plans.reduce((a, fp) => a + polyArea(fp), 0), fpA = polyArea(plans[0]), plot = P.plotW * P.plotD;
    const H = built.height;
    info.innerHTML = '';
    const row = (k, v) => info.append(h('div', {}, h('span', {}, k), h('b', {}, v)));
    row('الطوابق', String(P.floors)); row('الارتفاع الكلي', H.toFixed(1) + ' م'); row('مساحة الطابق الأرضي', Math.round(fpA).toLocaleString('en') + ' م²');
    row('إجمالي المسطحات (GFA)', Math.round(gfa).toLocaleString('en') + ' م²'); row('نسبة التغطية', Math.round(fpA / plot * 100) + '%'); row('معامل البناء (FAR)', (gfa / plot).toFixed(2));
    // التحقق من الارتدادات
    const pts = plans.flatMap(fp => fp.outer), xs = pts.map(p => p[0]), zs = pts.map(p => p[1]);
    const zf = P.plotOffset + P.plotD / 2 - P.setFront, zb = P.plotOffset - P.plotD / 2 + P.setBack, xl = -P.plotW / 2 + P.setSide, xr = P.plotW / 2 - P.setSide;
    const bad = [];
    if (Math.max(...zs) > zf + 0.01) bad.push('الأمامي'); if (Math.min(...zs) < zb - 0.01) bad.push('الخلفي'); if (Math.min(...xs) < xl - 0.01 || Math.max(...xs) > xr + 0.01) bad.push('الجانبي');
    warn.textContent = bad.length ? `المبنى يتجاوز خط الارتداد ${bad.join(' و')} (الخط البرتقالي على الأرض).` : ''; warn.classList.toggle('hidden', !bad.length);
  }
  let rbTm = 0; const schedule = () => { clearTimeout(rbTm); rbTm = setTimeout(() => { rebuild(); saveP(); }, 60); };

  /* ----- لوحة التحكم ----- */
  const panel = h('div', { class: 'ms-panel' });
  const openSec = new Set(['المسقط والكتلة', 'الطوابق والارتفاعات', 'الواجهات والفتحات']);
  function paintPanel() {
    const sc = panel.scrollTop; panel.innerHTML = '';
    for (const [title, icon, items] of SCHEMA) {
      const det = h('details', { class: 'ms-sec', open: openSec.has(title) }); det.ontoggle = () => det.open ? openSec.add(title) : openSec.delete(title);
      det.append(h('summary', {}, ico(icon, 16), title));
      for (const it of items) {
        const [type, key, label] = it, when = typeof it[it.length - 1] === 'function' ? it[it.length - 1] : null;
        if (when && !when(P)) continue;
        if (type === 'num') {
          const [, , , min, max, step, unit] = it;
          const r = h('input', { type: 'range', min, max, step, value: P[key] }), n = h('input', { type: 'number', class: 'input', min, max, step, value: P[key], dir: 'ltr' });
          const set = (v, fromRange) => { v = Math.min(max, Math.max(min, +v)); if (!Number.isFinite(v)) return; P[key] = v; if (fromRange) n.value = v; else r.value = v; schedule(); if (DEP.has(key)) paintPanel(); };
          r.oninput = () => set(r.value, true); n.onchange = () => set(n.value, false);
          det.append(h('div', { class: 'ms-ctl' }, h('label', {}, label, unit ? h('small', {}, ' (' + unit + ')') : ''), h('div', { class: 'ms-num' }, r, n)));
        } else if (type === 'sel') {
          const s = h('select', { class: 'input' }, ...it[3].map(([v, t]) => h('option', { value: v, selected: P[key] === v }, t)));
          s.onchange = () => { P[key] = s.value; schedule(); paintPanel(); };
          det.append(h('div', { class: 'ms-ctl' }, h('label', {}, label), s));
        } else if (type === 'chk') {
          const c = h('input', { type: 'checkbox', checked: !!P[key] }); c.onchange = () => { P[key] = c.checked; schedule(); paintPanel(); };
          det.append(h('label', { class: 'check ms-chk' }, c, ' ' + label));
        } else if (type === 'col') {
          const c = h('input', { type: 'color', value: P[key] }); c.oninput = () => { P[key] = c.value; schedule(); };
          det.append(h('div', { class: 'ms-ctl ms-col' }, h('label', {}, label), c));
        }
      }
      panel.append(det);
    }
    panel.scrollTop = sc;
  }
  const DEP = new Set(['podium', 'stepEvery', 'fins', 'mashSides']);

  /* ----- شريط الأدوات ----- */
  const preset = h('select', { class: 'input' }, h('option', { value: '' }, 'نماذج جاهزة…'), ...PRESETS.map(([t], i) => h('option', { value: i }, t)));
  preset.onchange = () => { if (preset.value === '') return; P = { ...DEFAULTS, ...PRESETS[+preset.value][1] }; preset.value = ''; fitted = false; paintPanel(); rebuild(); saveP(); };
  const views = [['persp', 'منظور'], ['front', 'أمامي'], ['side', 'جانبي'], ['top', 'علوي'], ['bird', 'عين الطائر'], ['eye', 'مستوى العين']].map(([v, t]) => h('button', { type: 'button', class: 'btn light sm', onclick: () => setView(v) }, t));
  const resSel = h('select', { class: 'input', title: 'دقة الصورة' }, h('option', { value: 1 }, 'دقة الشاشة'), h('option', { value: 2, selected: true }, '×2'), h('option', { value: 3 }, '×3'));
  const pngB = h('button', { type: 'button', class: 'btn light sm' }, ico('image', 15), 'صورة PNG');
  const objB = h('button', { type: 'button', class: 'btn light sm' }, ico('download', 15), 'OBJ لـ 3ds Max');
  const vizB = h('button', { type: 'button', class: 'btn sm' }, ico('sparkles', 15), 'أرسل إلى Viz');
  const saveB = h('button', { type: 'button', class: 'btn ghost sm', title: 'حفظ الإعدادات في ملف' }, ico('save', 15));
  const loadB = h('button', { type: 'button', class: 'btn ghost sm', title: 'فتح ملف إعدادات' }, ico('folder-open', 15));
  const resetB = h('button', { type: 'button', class: 'btn ghost sm', title: 'القيم الافتراضية' }, ico('rotate-ccw', 15));
  const fileIn = h('input', { type: 'file', accept: '.json,application/json', class: 'hidden' });
  async function snapshot(scale = +resSel.value) {
    const w = view.clientWidth, hh = view.clientHeight, pr = renderer.getPixelRatio();
    renderer.setPixelRatio(scale * (devicePixelRatio > 1 ? 1 : 1)); renderer.setSize(w, hh, false); renderer.render(scene, camera);
    const blob = await new Promise(r => renderer.domElement.toBlob(r, 'image/png'));
    renderer.setPixelRatio(pr); renderer.setSize(w, hh, false); renderer.render(scene, camera);
    return blob;
  }
  pngB.onclick = async () => download(await snapshot(), `ITQAN_Massing_${P.floors}F.png`);
  vizB.onclick = async () => {
    vizB.disabled = true;
    try {
      const blob = await snapshot(2), S = await import('../vz/project.js');
      let last = null; try { last = localStorage.getItem('itq-vz-last'); } catch { }
      let proj = last && await S.getProject(last); if (!proj) proj = await S.newProject('كتلة معمارية');
      const th = await S.thumbOf(blob);
      S.addNode(proj, { kind: 'source', media: await S.putMedia(blob), thumb: th ? await S.putMedia(th.blob) : null, w: th?.w, h: th?.h, mime: 'image/png', label: 'المصدر', name: 'massing.png' });
      await S.saveProject(proj); try { localStorage.setItem('itq-vz-last', proj.id); } catch { }
      toast('أُرسلت اللقطة إلى Viz — اختر «من الفيوبورت أو الاسكتش إلى ريندر».', false, 6000);
      location.hash = '#/tool/viz';
    } catch (e) { toast('تعذّر الإرسال: ' + e.message, true); }
    vizB.disabled = false;
  };
  objB.onclick = async () => { objB.disabled = true; try { await exportObj(); } catch (e) { toast('تعذّر التصدير: ' + e.message, true); } objB.disabled = false; };
  saveB.onclick = () => download(new Blob([JSON.stringify(P, null, 2)], { type: 'application/json' }), 'ITQAN_Massing.json');
  loadB.onclick = () => fileIn.click();
  fileIn.onchange = async () => { const f = fileIn.files[0]; fileIn.value = ''; if (!f) return; try { P = { ...DEFAULTS, ...JSON.parse(await f.text()) }; fitted = false; paintPanel(); rebuild(); saveP(); toast('تم فتح الإعدادات.'); } catch { toast('الملف غير صالح.', true); } };
  resetB.onclick = () => { if (!confirm('العودة إلى القيم الافتراضية؟')) return; P = { ...DEFAULTS }; fitted = false; paintPanel(); rebuild(); saveP(); };

  async function exportObj() {
    const meshes = group.children.filter(m => m.userData.building);
    let obj = '# ITQAN Tools - Massing generator\n# Units: meters, Z up\nmtllib ITQAN_Massing.mtl\n', mtl = '# ITQAN Tools materials\n', vo = 1;
    const MATS = [];
    for (const m of meshes) {
      const g = m.geometry, p = g.attributes.position, nn = g.attributes.normal, name = m.name[0].toUpperCase() + m.name.slice(1);
      const c = m.material.color, op = m.material.transparent ? m.material.opacity : 1;
      mtl += `newmtl ${name}\nKd ${c.r.toFixed(4)} ${c.g.toFixed(4)} ${c.b.toFixed(4)}\nd ${op.toFixed(3)}\nNs ${name === 'Glass' ? 900 : 60}\nillum 2\n\n`;
      MATS.push([name, '#' + c.getHexString(), op, m.material.roughness ?? 0.5, m.material.metalness ?? 0]);
      const L = []; L.push(`o ${name}`, `g ${name}`, `usemtl ${name}`);
      for (let i = 0; i < p.count; i++) L.push(`v ${p.getX(i).toFixed(4)} ${(-p.getZ(i)).toFixed(4)} ${p.getY(i).toFixed(4)}`);
      for (let i = 0; i < p.count; i++) L.push(`vn ${nn.getX(i).toFixed(4)} ${(-nn.getZ(i)).toFixed(4)} ${nn.getY(i).toFixed(4)}`);
      for (let i = 0; i < p.count; i += 3) { const a = vo + i, b = a + 1, c3 = a + 2; L.push(`f ${a}//${a} ${b}//${b} ${c3}//${c3}`); }
      vo += p.count; obj += L.join('\n') + '\n';
    }
    const bb = bboxB(), s = bb.getSize(new T.Vector3());
    const ms = `-- ITQAN Tools | Massing import (3ds Max 2016 - 2027)
-- Drag this file into the 3ds Max viewport (or Scripting > Run Script). Keep it next to ITQAN_Massing.obj.
(
	local dir = getFilenamePath (getThisScriptFilename())
	local f = dir + "ITQAN_Massing.obj"
	local W = ${s.x.toFixed(3)}, H = ${s.y.toFixed(3)}
	local MATS = #(${MATS.map(([n, c, o, r, m]) => `#("${n}", (color ${parseInt(c.slice(1, 3), 16)} ${parseInt(c.slice(3, 5), 16)} ${parseInt(c.slice(5, 7), 16)}), ${o.toFixed(3)}, ${(+r).toFixed(3)}, ${(+m).toFixed(3)})`).join(', ')})
	if not (doesFileExist f) then messageBox ("File not found:\\n" + f) title:"ITQAN Tools"
	else
	(
		local before = objects as array
		importFile f #noPrompt using:ObjImp
		local newObjs = for o in objects where (findItem before o) == 0 collect o
		if newObjs.count > 0 then
		(
			local mn = [1e30, 1e30, 1e30], mx = -mn
			for o in newObjs do (mn.x = amin #(mn.x, o.min.x); mn.y = amin #(mn.y, o.min.y); mn.z = amin #(mn.z, o.min.z); mx.x = amax #(mx.x, o.max.x); mx.y = amax #(mx.y, o.max.y); mx.z = amax #(mx.z, o.max.z))
			local d = mx - mn
			if abs (d.y / d.x - H / W) < abs (d.z / d.x - H / W) then (local rm = matrix3 [1, 0, 0] [0, 0, 1] [0, -1, 0] [0, 0, 0]; for o in newObjs do o.transform = o.transform * rm)
			mn = [1e30, 1e30, 1e30]; mx = -mn
			for o in newObjs do (mn.x = amin #(mn.x, o.min.x); mn.y = amin #(mn.y, o.min.y); mn.z = amin #(mn.z, o.min.z); mx.x = amax #(mx.x, o.max.x); mx.y = amax #(mx.y, o.max.y); mx.z = amax #(mx.z, o.max.z))
			local sc = (H * (units.decodeValue "1m")) / (mx.z - mn.z)
			if abs (sc - 1.0) > 0.001 then for o in newObjs do o.transform = o.transform * (scaleMatrix [sc, sc, sc])
			for o in newObjs do
			(
				for e in MATS where matchPattern o.name pattern:(e[1] + "*") do
				(
					local m = PhysicalMaterial name:("ITQ_" + e[1])
					m.base_color = e[2]; m.roughness = e[4]; m.metalness = e[5]
					if e[3] < 0.99 then (m.transparency = 1.0 - e[3]; m.trans_color = e[2]; m.roughness = 0.0)
					o.material = m
				)
			)
			local g = group newObjs name:(uniqueName "ITQ_Massing_")
			g.pos = [0, 0, 0]
			select g
			messageBox ("Imported " + (newObjs.count as string) + " objects with materials.\\nUse Rendering > Scene Converter for Corona or V-Ray materials.") title:"ITQAN Tools"
		)
	)
)
`;
    const JSZip = await libs.jszip(), z = new JSZip();
    z.file('ITQAN_Massing.obj', obj); z.file('ITQAN_Massing.mtl', mtl); z.file('ITQAN_Massing_Import.ms', ms); z.file('ITQAN_Massing_Settings.json', JSON.stringify(P, null, 2));
    z.file('اقرأني.txt', 'طريقة الاستيراد في 3ds Max:\n1) فك الضغط في مجلد.\n2) اسحب الملف ITQAN_Massing_Import.ms إلى نافذة 3ds Max.\nيستورد الكتلة بالمقاس الحقيقي (بالمتر) مع خامات Physical لكل عنصر (الجدران، الزجاج، الكاسرات...).\nأو: File > Import واختر ITQAN_Massing.obj ثم Units = Meters.\nملف الإعدادات JSON يُفتح من جديد في الأداة لمتابعة التعديل.\n');
    download(await z.generateAsync({ type: 'blob' }), `ITQAN_Massing_${P.floors}F.zip`);
    toast('تم تصدير الكتلة لـ 3ds Max.');
  }

  root.append(h('div', { class: 'ms-app' },
    h('div', { class: 'ms-bar' }, preset, h('div', { class: 'ms-views' }, ...views), h('span', { class: 'spacer' }), resSel, pngB, objB, vizB, saveB, loadB, resetB, fileIn),
    h('div', { class: 'ms-main' }, view, panel),
    h('p', { class: 'muted', style: { fontSize: '12.5px', margin: '8px 2px 0' } }, 'التحكم بالمشهد: السحب بالزر الأيسر للدوران، والأيمن للتحريك، والعجلة للتكبير. كل التغييرات تُحفظ تلقائيًا على هذا الجهاز.')));
  paintPanel();
  // المقاس والتشغيل
  const resize = () => { const w = view.clientWidth, hh = view.clientHeight; if (!w || !hh) return; renderer.setSize(w, hh, false); camera.aspect = w / hh; camera.updateProjectionMatrix(); };
  new ResizeObserver(resize).observe(view); resize();
  rebuild();
  let alive = true;
  const loop = () => { if (!alive) return; if (!view.isConnected) { alive = false; renderer.dispose(); return; } controls.update(); renderer.render(scene, camera); requestAnimationFrame(loop); };
  loop();
}
