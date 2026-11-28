// بيانات أداة الكتابة باللمس: لوحة المفاتيح (العربية 101 والإنجليزية QWERTY)، والأصابع، والدروس، والكلمات والجمل.
// الأصابع: 0 خنصر أيسر، 1 بنصر أيسر، 2 وسطى يسرى، 3 سبابة يسرى، 4 إبهام أيسر، 5 إبهام أيمن، 6 سبابة يمنى، 7 وسطى يمنى، 8 بنصر أيمن، 9 خنصر أيمن
export const FINGERS = ['الخنصر الأيسر', 'البنصر الأيسر', 'الوسطى اليسرى', 'السبابة اليسرى', 'الإبهام', 'الإبهام', 'السبابة اليمنى', 'الوسطى اليمنى', 'البنصر الأيمن', 'الخنصر الأيمن'];
export const FCOLORS = ['#fca5a5', '#fdba74', '#fde68a', '#86efac', '#e2e8f0', '#e2e8f0', '#93c5fd', '#c4b5fd', '#f9a8d4', '#67e8f9'];

// [code, en, enShift, ar, arShift, finger, width]
const K = (code, en, enS, ar, arS, f, w = 1) => ({ code, en, enS, ar, arS, f, w });
export const ROWS = [
  [K('Backquote', '`', '~', 'ذ', 'ّ', 0), K('Digit1', '1', '!', '1', '!', 0), K('Digit2', '2', '@', '2', '@', 1), K('Digit3', '3', '#', '3', '#', 2), K('Digit4', '4', '$', '4', '$', 3), K('Digit5', '5', '%', '5', '%', 3),
    K('Digit6', '6', '^', '6', '^', 6), K('Digit7', '7', '&', '7', '&', 6), K('Digit8', '8', '*', '8', '*', 7), K('Digit9', '9', '(', '9', ')', 8), K('Digit0', '0', ')', '0', '(', 9), K('Minus', '-', '_', '-', '_', 9), K('Equal', '=', '+', '=', '+', 9), K('Backspace', '⌫', '', '⌫', '', 9, 2)],
  [K('Tab', 'Tab', '', 'Tab', '', 0, 1.5), K('KeyQ', 'q', 'Q', 'ض', 'َ', 0), K('KeyW', 'w', 'W', 'ص', 'ً', 1), K('KeyE', 'e', 'E', 'ث', 'ُ', 2), K('KeyR', 'r', 'R', 'ق', 'ٌ', 3), K('KeyT', 't', 'T', 'ف', 'لإ', 3),
    K('KeyY', 'y', 'Y', 'غ', 'إ', 6), K('KeyU', 'u', 'U', 'ع', '‘', 6), K('KeyI', 'i', 'I', 'ه', '÷', 7), K('KeyO', 'o', 'O', 'خ', '×', 8), K('KeyP', 'p', 'P', 'ح', '؛', 9), K('BracketLeft', '[', '{', 'ج', '<', 9), K('BracketRight', ']', '}', 'د', '>', 9), K('Backslash', '\\', '|', '\\', '|', 9, 1.5)],
  [K('CapsLock', 'Caps', '', 'Caps', '', 0, 1.8), K('KeyA', 'a', 'A', 'ش', 'ِ', 0), K('KeyS', 's', 'S', 'س', 'ٍ', 1), K('KeyD', 'd', 'D', 'ي', ']', 2), K('KeyF', 'f', 'F', 'ب', '[', 3), K('KeyG', 'g', 'G', 'ل', 'لأ', 3),
    K('KeyH', 'h', 'H', 'ا', 'أ', 6), K('KeyJ', 'j', 'J', 'ت', 'ـ', 6), K('KeyK', 'k', 'K', 'ن', '،', 7), K('KeyL', 'l', 'L', 'م', '/', 8), K('Semicolon', ';', ':', 'ك', ':', 9), K('Quote', "'", '"', 'ط', '"', 9), K('Enter', 'Enter', '', 'Enter', '', 9, 2.2)],
  [K('ShiftLeft', 'Shift', '', 'Shift', '', 0, 2.4), K('KeyZ', 'z', 'Z', 'ئ', '~', 0), K('KeyX', 'x', 'X', 'ء', 'ْ', 1), K('KeyC', 'c', 'C', 'ؤ', '}', 2), K('KeyV', 'v', 'V', 'ر', '{', 3), K('KeyB', 'b', 'B', 'لا', 'لآ', 3),
    K('KeyN', 'n', 'N', 'ى', 'آ', 6), K('KeyM', 'm', 'M', 'ة', '’', 6), K('Comma', ',', '<', 'و', ',', 7), K('Period', '.', '>', 'ز', '.', 8), K('Slash', '/', '?', 'ظ', '؟', 9), K('ShiftRight', 'Shift', '', 'Shift', '', 9, 2.6)],
  [K('Space', ' ', '', ' ', '', 5, 7)],
];
export const KEY_BY_CODE = Object.fromEntries(ROWS.flat().map(k => [k.code, k]));
export const HOME = { KeyF: 1, KeyJ: 1 }; // النتوءات البارزة على ب و ت (F و J)

// خريطة: الحرف ← { المفتاح، Shift }
export function charMap(lang) {
  const m = {};
  for (const k of ROWS.flat()) {
    const a = lang === 'ar' ? k.ar : k.en, b = lang === 'ar' ? k.arS : k.enS;
    if (a && a.length === 1 && !m[a]) m[a] = { k, shift: false };
    if (b && b.length === 1 && !m[b]) m[b] = { k, shift: true };
  }
  m[' '] = { k: KEY_BY_CODE.Space, shift: false };
  return m;
}
// الحرف الناتج من ضغطة مفتاح بحسب اللغة المختارة (بغض النظر عن لغة لوحة المفاتيح في النظام)
export function charOf(code, shift, lang) {
  const k = KEY_BY_CODE[code]; if (!k) return null;
  if (code === 'Space') return ' ';
  if (['Backspace', 'Tab', 'CapsLock', 'Enter', 'ShiftLeft', 'ShiftRight'].includes(code)) return null;
  const v = lang === 'ar' ? (shift ? k.arS : k.ar) : (shift ? k.enS : k.en);
  return v || null;
}

/* ---------------- الدروس ---------------- */
// كل درس: الحروف الجديدة، والحروف المسموحة (تراكمية)، ونوع التمرين، والسرعة المطلوبة للنجاح (كلمة في الدقيقة)
const AR_STEPS = [
  { t: 'صف البداية — اليد اليسرى', n: 'شسيب', d: 'ضع أصابع اليد اليسرى على ش س ي ب، والسبابة على «ب» التي عليها نتوء بارز.' },
  { t: 'صف البداية — اليد اليمنى', n: 'تنمك', d: 'ضع أصابع اليد اليمنى على ت ن م ك، والسبابة على «ت» التي عليها نتوء بارز.' },
  { t: 'صف البداية كاملًا', n: '', d: 'اليدان معًا على صف البداية، والإبهام على المسافة.' },
  { t: 'حرفا ل و ا', n: 'لا', d: 'السبابة اليسرى تمتد إلى «ل»، والسبابة اليمنى تمتد إلى «ا».' },
  { t: 'حرف ط', n: 'ط', d: 'الخنصر الأيمن يمتد إلى «ط».' },
  { t: 'الصف العلوي — اليد اليسرى', n: 'ضصثقف', d: 'ارفع الإصبع إلى الحرف ثم أعده إلى صف البداية مباشرة.' },
  { t: 'الصف العلوي — اليد اليمنى', n: 'غعهخح', d: 'السبابة اليمنى تضغط «غ» و«ع»، ثم الوسطى «ه» والبنصر «خ» والخنصر «ح».' },
  { t: 'حرفا ج و د', n: 'جد', d: 'الخنصر الأيمن يمتد إلى «ج» و«د».' },
  { t: 'الصف السفلي — اليد اليسرى', n: 'ئءؤر', d: 'اخفض الإصبع إلى الحرف ثم أعده إلى صف البداية.' },
  { t: 'الصف السفلي — اليد اليمنى', n: 'ىةوزظ', d: '«ى» و«ة» بالسبابة اليمنى، و«و» بالوسطى، و«ز» بالبنصر، و«ظ» بالخنصر.' },
  { t: 'حرف ذ', n: 'ذ', d: 'الخنصر الأيسر يمتد إلى أعلى اليسار للوصول إلى «ذ».' },
  { t: 'الهمزات: أ إ آ', n: 'أإآ', d: 'اضغط Shift بالخنصر الأيسر ثم: «أ» = Shift + ا، و«إ» = Shift + غ، و«آ» = Shift + ى.' },
  { t: 'كلمات شائعة', n: '', kind: 'words', d: 'كلمات كاملة بكل الحروف.' },
  { t: 'جمل قصيرة', n: '', kind: 'sentences', d: 'جمل من الحكمة والأمثال العربية.' },
  { t: 'فقرات', n: '', kind: 'para', d: 'نصوص أطول للوصول إلى السرعة الحقيقية.' },
];
const EN_STEPS = [
  { t: 'Home row — left hand', n: 'asdf', d: 'Left fingers on A S D F — the index finger rests on F (raised bump).' },
  { t: 'Home row — right hand', n: 'jkl;', d: 'Right fingers on J K L ; — the index finger rests on J (raised bump).' },
  { t: 'G and H', n: 'gh', d: 'Index fingers reach inward to G and H.' },
  { t: 'Top row — E I R U', n: 'eiru', d: 'Reach up, then return to the home row.' },
  { t: 'Top row — T Y W O', n: 'tywo', d: '' },
  { t: 'Top row — Q P', n: 'qp', d: 'Pinkies reach up to Q and P.' },
  { t: 'Bottom row — C V N M', n: 'cvnm', d: '' },
  { t: 'Bottom row — X Z , .', n: 'xz,.', d: '' },
  { t: 'B and apostrophe', n: "b'", d: '' },
  { t: 'Capital letters', n: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', d: 'Hold Shift with the opposite hand\'s pinky.' },
  { t: 'Common words', n: '', kind: 'words', d: '' },
  { t: 'Sentences', n: '', kind: 'sentences', d: '' },
  { t: 'Paragraphs', n: '', kind: 'para', d: '' },
];
const AR_HOME = 'شسيبتنمك';
function build(steps, home) {
  let allowed = '';
  return steps.map((s, i) => {
    allowed += s.n || '';
    const kind = s.kind || 'drill';
    return { ...s, i, kind, allowed, focus: s.n || home, target: Math.round(Math.min(25, 6 + i * 1.4)), acc: 90 };
  });
}
export const LESSONS = { ar: build(AR_STEPS, AR_HOME), en: build(EN_STEPS, 'asdfjkl;') };

/* ---------------- الكلمات والجمل ---------------- */
export const WORDS = {
  ar: `بيت كتب بنت سمك نبت تين سبت مسك يكتب تكتب كتاب باب سلام لبن سكن يسكن مكتب نسيم كنت بين بنك ملك ملكت سيل يمين نمت تبين مكتبة
بلاد سلم سلمى كلام بلال اسم امل مال لا بال سال اكل اكلت كامل تمام بسمة طبيب طالب طلاب بسيط مطبخ طين نشاط بطل بطاقة
قلم فصل صف ثلج ثمر صباح فكر قمر صبر ثوب صوت فهم قصة صديق صدق فصول ثقافة قلب قرية فطور سوق قوة صيف
غرفة عمل علم عقل حب حبل خبز خير هدف هدية عين عام حديقة غيم خط حل حياة عيد عسل نهر جبل جمل جميل جديد
درس دفتر مدرسة مسجد جار جامعة ورد زيت ظل ظهر نظر رسم رمل زرع زمن ظرف زهرة رحلة وطن ولد وقت يوم نور
ذهب ذكي ذكر أب أم أخ أخت أرض أمل أسرة إسلام إنسان إبداع آخر آمن آلة سماء ماء جزء مسؤول سؤال رئيس قارئ
شمس شجرة شارع مشروع مهندس تصميم بناء مبنى مدينة حاسوب برنامج شاشة لوحة مفاتيح كتابة سرعة دقة تمرين نجاح`.split(/\s+/),
  en: `as ask all fall flask glass sad lad add has half hall gas dash flash salad
the of and to in is it you that he was for on are with as his they be at one have this from
or had by word but not what all were we when your can said there use each which she do how their
if will up other about out many then them these so some her would make like him into time has look
two more write go see number way could people my than first water been call who oil its now find
long down day did get come made may part design build home house light work plan city space stone
quick brown jumps over lazy keyboard practice typing speed finger right left smile learn`.split(/\s+/),
};
export const SENTENCES = {
  ar: [
    'العلم نور والجهل ظلام', 'من جد وجد ومن زرع حصد', 'خير الكلام ما قل ودل', 'القراءة غذاء العقل والروح',
    'الصبر مفتاح الفرج', 'لكل مجتهد نصيب', 'يد واحدة لا تصفق', 'العقل السليم في الجسم السليم',
    'في التأني السلامة وفي العجلة الندامة', 'الوقت كالسيف إن لم تقطعه قطعك', 'اطلبوا العلم من المهد إلى اللحد',
    'تعلم الكتابة باللمس يوفر الوقت والجهد', 'انظر إلى الشاشة ولا تنظر إلى لوحة المفاتيح', 'ضع أصابعك على صف البداية دائما',
    'الممارسة اليومية تصنع السرعة والدقة', 'المهندس الناجح ينظم وقته ويتقن عمله', 'اجلس جلسة صحيحة واجعل ظهرك مستقيما',
    'الدقة أولا ثم تأتي السرعة مع التمرين', 'الكتاب خير جليس في كل زمان', 'النظام أساس كل عمل ناجح',
    'الصديق وقت الضيق', 'إذا عزمت فتوكل', 'ليس الفتى من يقول كان أبي ولكن الفتى من يقول ها أنا ذا',
    'العمل الجماعي يحقق ما لا يحققه الفرد وحده', 'التصميم الجيد يجمع بين الجمال والوظيفة', 'كل بناء عظيم بدأ بفكرة صغيرة',
    'الأمانة والإتقان من صفات المؤمن', 'من سار على الدرب وصل', 'اقرأ كل يوم ولو صفحة واحدة', 'الطموح وقود النجاح',
  ],
  en: [
    'the quick brown fox jumps over the lazy dog', 'practice makes perfect', 'keep your eyes on the screen not on the keys',
    'accuracy first and speed will follow', 'rest your fingers on the home row', 'a good design solves a real problem',
    'every great building starts with a simple sketch', 'small steps every day lead to big results', 'learning never exhausts the mind',
    'Typing without looking saves time and effort.', 'Sit up straight and relax your shoulders.', 'Light and space shape the way we feel in a room.',
    'Well begun is half done.', 'Knowledge is power.', 'Time and tide wait for no man.', 'Where there is a will there is a way.',
  ],
};
// كلمات لعبة الكلمات المتساقطة
export const GAME_WORDS = { ar: WORDS.ar.filter(w => w.length >= 2 && w.length <= 6), en: WORDS.en.filter(w => w.length >= 2 && w.length <= 7) };
export const LEVELS = [[10, 'مبتدئ'], [20, 'متوسط'], [30, 'جيد'], [40, 'متقدم'], [55, 'محترف'], [70, 'خبير']];
