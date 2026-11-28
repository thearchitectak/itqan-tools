// مفردات الفيديو المعماري في استوديو Viz: حركات الكاميرا وأساليب التصوير والعدسات والتركيز والعناصر المتحركة،
// وتجميع برومبت الفيديو بمستويات الإبداع الثلاثة، ومكتبة برومبتات فيديو جاهزة.
import { SPACES } from './prompts.js';

export const VIDEO_TOOLS = [
  { id: 'i2v', ar: 'صورة إلى فيديو', icon: 'video', need: 'image' },
  { id: 'flf', ar: 'من لقطة بداية إلى لقطة نهاية', icon: 'git-compare', need: 'image', end: true },
  { id: 'shots', ar: 'سيناريو متعدد اللقطات', icon: 'clapperboard', need: 'image', shots: true },
  { id: 'v2v', ar: 'فيديو إلى فيديو', icon: 'refresh-cw', need: 'video' },
];
export const VTOOL_BY = Object.fromEntries(VIDEO_TOOLS.map(t => [t.id, t]));

export const CAMERA = [
  ['auto', 'يختارها النموذج', ''], ['static', 'ثابتة', 'locked-off static camera, no camera movement'],
  ['dolly-in', 'دوللي للأمام', 'slow smooth dolly-in toward the subject'], ['dolly-out', 'دوللي للخلف', 'slow smooth dolly-out revealing the space'],
  ['orbit', 'دوران حول المبنى', 'smooth orbit around the building keeping it centered'], ['orbit-half', 'نصف دوران', 'slow half-orbit arc around the subject'],
  ['pan-l', 'بان لليسار', 'slow horizontal pan to the left'], ['pan-r', 'بان لليمين', 'slow horizontal pan to the right'],
  ['tilt-up', 'تيلت لأعلى', 'slow tilt up revealing the full height'], ['tilt-down', 'تيلت لأسفل', 'slow tilt down from the sky to the building'],
  ['crane-up', 'رافعة صاعدة', 'crane shot rising up and over'], ['crane-down', 'رافعة هابطة', 'crane shot descending to eye level'],
  ['drone-fly', 'درون يقترب', 'cinematic drone flyover approaching the building'], ['drone-reveal', 'درون كاشف', 'drone pull-back reveal of the whole project and context'],
  ['fpv', 'FPV داخل الفراغ', 'smooth FPV glide flowing through the interior spaces'], ['walk', 'جولة مشي', 'steady walkthrough at eye level as if walking through the space'],
  ['truck', 'تراك جانبي', 'lateral tracking shot moving sideways along the facade'], ['push-detail', 'اقتراب من تفصيلة', 'slow push-in to a material detail'],
  ['handheld', 'محمولة باليد', 'subtle handheld documentary motion'], ['parallax', 'بارالاكس خفيف', 'gentle parallax motion with foreground elements passing'],
];
export const STYLE = [
  ['arch', 'معماري هادئ', 'calm high-end architectural film, slow elegant motion'], ['cinematic', 'سينمائي', 'cinematic film look, dramatic light, 24fps motion blur'],
  ['realestate', 'تسويق عقاري', 'bright real-estate marketing video, inviting and clean'], ['luxury', 'إعلان فاخر', 'luxury commercial advertisement, polished and premium'],
  ['documentary', 'وثائقي', 'natural documentary style, authentic light'], ['timelapse', 'تايم لابس', 'timelapse with moving clouds, shadows sweeping across'],
  ['daynight', 'من النهار إلى الليل', 'day-to-night transition timelapse, lights turning on'], ['dreamy', 'حالم', 'soft dreamy mood, gentle haze and glow'],
];
export const LENS = [
  ['auto', 'تلقائي', ''], ['14', '14 مم واسعة جدًا', 'ultra-wide 14mm lens'], ['24', '24 مم واسعة', 'wide 24mm lens'], ['35', '35 مم', '35mm lens'], ['50', '50 مم طبيعية', '50mm natural lens'],
  ['85', '85 مم', '85mm lens with compression'], ['ts', 'تيلت شيفت', 'tilt-shift lens with perfectly straight verticals'], ['fish', 'عين السمكة', 'fisheye lens'], ['anam', 'أنامورفيك', 'anamorphic lens with subtle flares'],
];
export const FOCUS = [
  ['auto', 'تلقائي', ''], ['deep', 'عمق ميدان واسع', 'deep focus, everything sharp'], ['shallow', 'عمق ضحل', 'shallow depth of field with soft bokeh'],
  ['rack-fg', 'انتقال التركيز للأمام', 'rack focus from background to a foreground element'], ['rack-bg', 'انتقال التركيز للخلف', 'rack focus from a foreground element to the building'],
];
export const SPEED = [['slow', 'بطيئة', 'slow, smooth'], ['medium', 'متوسطة', 'moderate pace'], ['fast', 'سريعة', 'dynamic, energetic']];
// العناصر المتحركة: [المفتاح، الاسم، الوصف]
export const ELEMENTS = [
  ['people', 'أشخاص', 'people walking naturally'], ['family', 'عائلة', 'a family enjoying the space'], ['cars', 'سيارات', 'cars driving by'], ['animals', 'حيوانات أليفة', 'pets moving naturally'],
  ['birds', 'طيور', 'birds flying'], ['trees', 'أشجار تتمايل', 'trees and plants swaying in a light breeze'], ['water', 'مياه متحركة', 'water rippling in pools and fountains'],
  ['curtains', 'ستائر تتحرك', 'curtains moving gently in the breeze'], ['clouds', 'غيوم تتحرك', 'clouds drifting across the sky'], ['lights', 'إضاءة تُضاء', 'lights turning on'],
];
export const COUNTS = [['auto', 'العدد تلقائي'], ['1', 'واحد'], ['2', 'اثنان'], ['3', 'ثلاثة'], ['5', 'خمسة تقريبًا'], ['few', 'قليل'], ['many', 'كثير']];

export const V_LEVEL = {
  conservative: 'Keep the source image exactly as it is: same architecture, materials, colors, lighting and composition. Only the camera moves and the described elements animate; nothing is redesigned or added beyond what is requested.',
  balanced: 'Keep the design, layout and materials of the source; subtle natural life and environmental motion may be added to make the scene feel real.',
  creative: 'Use the source as the concept: the shot may reinterpret lighting, atmosphere and entourage creatively while keeping the main architecture recognizable.',
};
export const V2V_LEVEL = {
  conservative: 'SAME AS SOURCE: keep the exact camera path, timing, framing, geometry and every object of the source video. Only re-render it: realistic materials, lighting and textures as described.',
  balanced: 'MODERATE: keep the camera path and the architecture; you may modify or add some elements and refine materials, lighting and atmosphere as described.',
  creative: 'CREATIVE: reimagine the shot on the same concept: new materials, styling, elements and atmosphere are allowed; keep the overall space and motion idea.',
};
const NOTE = 'Smooth stable motion with consistent geometry across all frames: no flicker, no morphing or melting objects, no warping of straight architectural lines, buildings stay rigid. Cars move like real cars with rotating wheels and stay the same car model and color; people walk with natural gait and stay the same person; nothing appears or disappears suddenly. No text or watermarks, photorealistic.';

// تجميع برومبت الفيديو
export function assembleVideo({ tool, level = 'balanced', content = '', camera = 'auto', style = 'arch', lens = 'auto', focus = 'auto', speed = 'slow', elements = [], hasEnd = false }) {
  const by = (L, k) => (L.find(x => x[0] === k) || [])[2] || '';
  const parts = [];
  if (tool === 'v2v') parts.push(V2V_LEVEL[level] || V2V_LEVEL.balanced);
  else parts.push(hasEnd ? 'Animate a continuous shot that starts exactly at the first frame image and ends exactly at the last frame image, with a natural physically plausible camera path between them.' : 'Animate this architectural image into a video shot.', V_LEVEL[level] || V_LEVEL.balanced);
  if (content) parts.push('SHOT: ' + content);
  const cam = [by(CAMERA, camera), by(LENS, lens), by(FOCUS, focus), by(SPEED, speed) + ' camera motion'].filter(x => x && x.trim() !== 'camera motion');
  if (cam.length && tool !== 'v2v') parts.push('CAMERA: ' + cam.join(', ') + '.');
  if (style) parts.push('STYLE: ' + by(STYLE, style) + '.');
  const els = elements.filter(e => e.on);
  if (els.length) parts.push('ELEMENTS: ' + els.map((e, i) => {
    const d = by(ELEMENTS, e.k), c = e.count === 'auto' ? '' : e.count === 'few' ? 'a few ' : e.count === 'many' ? 'many ' : e.count + ' ';
    return (c ? c + d.replace(/^(a |an )/, '') : d) + (e.lock ? ` (keep exactly the same appearance as reference @Element${i + 1} in every frame)` : '');
  }).join('; ') + '.');
  else if (tool !== 'v2v') parts.push('No people or vehicles unless described.');
  parts.push(NOTE);
  return parts.join('\n');
}

// مكتبة برومبتات الفيديو: حركة الكاميرا × نوع الفراغ
let VL = null;
export function videoLibrary() {
  if (VL) return VL;
  const L = [];
  for (const [sk, sar, sen, io] of SPACES) for (const [ck, car, cen] of CAMERA.filter(c => c[2])) {
    if (io === 'in' && ['orbit', 'drone-fly', 'drone-reveal', 'crane-up', 'truck'].includes(ck)) continue;
    if (io === 'out' && ['fpv', 'walk'].includes(ck)) continue;
    L.push({ id: `v:${sk}-${ck}`, tool: 'i2v', group: car, ar: `${sar} — ${car}`, en: `${cen} of the ${sen}`, camera: ck });
  }
  for (const [k, ar, en] of [['restyle', 'إعادة رندر واقعية', 're-render as a photorealistic architectural film with realistic materials and natural light'], ['night', 'تحويل إلى ليل', 'turn into a night scene with all lights on'], ['sunset', 'تحويل إلى غروب', 'golden sunset lighting'],
    ['luxury', 'تشطيب فاخر', 'upgrade materials to luxury marble, brass and warm wood'], ['furnish', 'تأثيث الفراغ', 'furnish the empty space in modern contemporary style'], ['people', 'إضافة أشخاص', 'add a few people walking naturally'], ['snow', 'شتاء وثلج', 'winter with snow'], ['clay', 'من موديل أبيض إلى واقعي', 'turn the white clay model animation into a photorealistic render']])
    L.push({ id: `v2v:${k}`, tool: 'v2v', group: 'فيديو إلى فيديو', ar, en });
  VL = L; return L;
}
