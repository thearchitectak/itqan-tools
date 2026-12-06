// أداة «مُرسِل رسائل واتساب»: تقرأ أرقامًا من ملف Excel أو CSV، وتملأ رسالة جاهزة ببيانات كل صف،
// ثم تفتح محادثة واتساب لكل رقم والرسالة مكتوبة فيها. يعمل كل شيء داخل المتصفح، ولا يُرفع الملف إلى أي خادم.
import { libs, toast, trackUse, esc, download } from '../ui.js';

const SK = 'itq-wa';
const ls = {
  get(k, d) { try { const v = localStorage.getItem(SK + ':' + k); return v ? JSON.parse(v) : d; } catch { return d; } },
  set(k, v) { try { localStorage.setItem(SK + ':' + k, JSON.stringify(v)); } catch { } },
};

const CSS = `
.wa{--wa:#0b6b4f;--wa-paper:#ece5d8;--wa-bub:#d9fdd3;--wa-warn:#d9631e}
:root[data-dark="on"] .wa{--wa:#3fcf95;--wa-paper:#0c1310;--wa-bub:#14503c}
@media (prefers-color-scheme: dark){:root[data-dark="auto"] .wa{--wa:#3fcf95;--wa-paper:#0c1310;--wa-bub:#14503c}}
.wa *{box-sizing:border-box;min-width:0}
.wa-grid{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1.15fr);gap:18px;align-items:start}
@media(max-width:860px){.wa-grid{grid-template-columns:minmax(0,1fr)}}
.wa-card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius,14px);padding:clamp(14px,2.2vw,22px)}
.wa h2{font-size:20px;margin:0 0 12px}
.wa-drop{display:block;border:2px dashed var(--line);border-radius:12px;padding:24px 14px;text-align:center;cursor:pointer;transition:.2s}
.wa-drop.over{border-color:var(--wa);background:color-mix(in srgb,var(--wa) 8%,transparent)}
.wa-drop b{display:block;font-size:17px}
.wa-row{display:flex;flex-wrap:wrap;gap:10px;align-items:end;margin-top:12px}
.wa-row label{display:grid;gap:4px;font-size:14px;color:var(--ink-3);flex:1 1 150px}
.wa-mute{font-size:13.5px;color:var(--ink-3)}
.wa textarea.input{min-height:170px;line-height:1.7}
.wa-chips{display:flex;flex-wrap:wrap;gap:6px;margin:10px 0}
.wa-chips button{min-height:34px;padding:3px 12px;border-radius:99px;border:1px solid var(--wa);background:transparent;color:var(--wa);cursor:pointer;font:inherit;font-size:14px}
.wa-stat{display:flex;flex-wrap:wrap;gap:6px 18px;margin-top:12px;font-size:14px}
.wa-stat b{font-size:18px}
.wa-chat{background:var(--wa-paper);border-radius:12px;padding:16px;min-height:210px;display:flex;flex-direction:column;justify-content:flex-end;gap:8px;
 background-image:radial-gradient(color-mix(in srgb,var(--ink) 7%,transparent) 1px,transparent 1px);background-size:14px 14px}
.wa-to{font-size:13px;color:var(--ink-3);align-self:center;background:var(--card);padding:2px 12px;border-radius:99px}
.wa-bub{align-self:flex-start;max-width:88%;background:var(--wa-bub);color:var(--ink);padding:10px 14px 18px;border-radius:12px 0 12px 12px;white-space:pre-wrap;overflow-wrap:anywhere;position:relative;box-shadow:0 1px 1px #0002}
.wa-bub i{position:absolute;inset-inline-start:10px;bottom:3px;font-size:11px;color:var(--ink-3);font-style:normal}
.wa-miss{background:#d9631e33;border-radius:4px;padding:0 3px}
.wa-q{margin-top:18px}
.wa-qhead{display:flex;flex-wrap:wrap;justify-content:space-between;align-items:center;gap:10px}
.wa-bar{height:10px;background:var(--line);border-radius:99px;overflow:hidden;margin:14px 0}
.wa-bar div{height:100%;background:var(--wa);width:0;transition:width .3s}
.wa-cur{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:16px;align-items:center;padding:18px;border-radius:12px;background:var(--wa-paper)}
@media(max-width:600px){.wa-cur{grid-template-columns:minmax(0,1fr)}}
.wa-who{font-size:clamp(21px,3vw,28px);font-weight:800;line-height:1.2}
.wa-num{direction:ltr;unicode-bidi:isolate;color:var(--ink-3);white-space:nowrap}
.wa-acts{display:flex;flex-wrap:wrap;gap:8px}
.wa-go{background:var(--wa)!important;min-height:52px}
.wa-done{padding:22px;text-align:center;font-size:19px;font-weight:800;color:var(--wa)}
.wa-tools{display:flex;flex-wrap:wrap;gap:8px;margin:16px 0 10px}
.wa-tools .input{flex:1 1 200px;width:auto}
.wa-tools select.input{flex:0 1 180px}
.wa-scroll{overflow-x:auto}
.wa table{width:100%;border-collapse:collapse;font-size:15px}
.wa th,.wa td{padding:9px 8px;border-bottom:1px solid var(--line);text-align:start;vertical-align:top}
.wa th{font-size:13.5px;color:var(--ink-3);font-weight:600}
.wa td.n{direction:ltr;unicode-bidi:isolate;white-space:nowrap;text-align:end}
.wa td.m{max-width:420px;white-space:pre-wrap;overflow-wrap:anywhere;color:var(--ink-3);font-size:14px}
.wa-tag{display:inline-block;padding:2px 10px;border-radius:99px;font-size:13px;white-space:nowrap}
.wa-t-pending{background:var(--line)}.wa-t-sent{background:color-mix(in srgb,var(--wa) 22%,transparent);color:var(--wa)}
.wa-t-skipped{background:#8882}.wa-t-bad,.wa-t-nowa,.wa-t-fail{background:#d9631e2e;color:var(--wa-warn)}
.wa-auto .wa-row label{flex:1 1 120px}.wa-auto-st{margin-top:12px;padding:12px 14px;border-radius:10px;background:var(--wa-paper);font-size:15px;line-height:1.7}
.wa-auto-btns{display:flex;flex-wrap:wrap;gap:8px;margin-top:12px}.wa-dot{display:inline-block;width:10px;height:10px;border-radius:50%;background:#aaa;margin-inline-end:6px}.wa-dot.on{background:var(--wa)}.wa-dot.off{background:var(--wa-warn)}
.wa-tips ul{margin:8px 0 0;padding-inline-start:20px}
.wa-chk{display:flex!important;align-items:center;gap:8px;flex:1 1 100%!important;color:var(--ink)!important}
.wa-chk input{width:18px;height:18px;accent-color:var(--wa)}
.wa-paste textarea.input{min-height:110px;direction:ltr;text-align:left}
.wa-wait{font-size:14px;color:var(--wa-warn);font-weight:700}
.wa-go[aria-disabled="true"]{opacity:.45;pointer-events:none}
@media(max-width:600px){.wa table{font-size:13px}.wa thead{display:none}.wa tr{display:grid;padding-block:10px}.wa td{border:0;padding:3px 0}.wa td.n{text-align:start}}
`;

const HTML = `
<div class="wa-grid">
  <section class="wa-card">
    <h2>١. ملف الأرقام</h2>
    <label class="wa-drop" data-r="drop"><b>اسحب ملف Excel هنا أو اضغط للاختيار</b><span class="wa-mute">‎.xlsx ‎.xls ‎.csv — يُقرأ الملف على جهازك فقط ولا يُرفع إلى أي خادم</span>
      <input type="file" data-r="file" accept=".xlsx,.xls,.csv" hidden></label>
    <div class="wa-row"><button type="button" class="btn light sm" data-r="demo">جرّب ببيانات تجريبية</button><button type="button" class="btn light sm" data-r="pasteBtn">أو الصق الأرقام</button><span class="wa-mute" data-r="fname"></span></div>
    <div class="wa-paste" data-r="pasteBox" hidden>
      <p class="wa-mute">رقم في كل سطر، ويمكن أن يتبعه الاسم بعد فاصلة: ‎0501234567, سارة</p>
      <textarea class="input" data-r="pasteTxt" placeholder="0501234567, سارة&#10;+966551112233, محمد"></textarea>
      <div class="wa-row"><button type="button" class="btn sm" data-r="pasteGo">استخدم هذه الأرقام</button></div>
    </div>
    <div data-r="cfg" hidden>
      <div class="wa-row">
        <label>الورقة<select class="input" data-r="sheet"></select></label>
        <label>عمود الرقم<select class="input" data-r="pcol"></select></label>
        <label>عمود الاسم<select class="input" data-r="ncol"></select></label>
      </div>
      <div class="wa-row">
        <label>مفتاح الدولة الافتراضي<input class="input" type="text" data-r="cc" inputmode="numeric" dir="ltr"></label>
        <label>يفتح في<select class="input" data-r="mode"><option value="app">واتساب (تلقائي)</option><option value="desk">تطبيق الحاسوب</option><option value="web">واتساب ويب</option></select></label>
        <label>فاصل بين الرسائل<select class="input" data-r="gap"><option value="0">بلا فاصل</option><option value="10">10 ثوانٍ</option><option value="20">20 ثانية</option><option value="30">30 ثانية</option><option value="60">دقيقة</option></select></label>
      </div>
      <div class="wa-row"><label class="wa-chk"><input type="checkbox" data-r="dupSkip"> تخطَّ الأرقام المكررة (تُرسل الرسالة لأول ظهور للرقم فقط)</label></div>
      <div class="wa-stat" data-r="stat"></div>
      <p class="wa-mute" data-r="webNote" hidden style="color:var(--wa-warn)">واتساب ويب لا يسمح لأي موقع بالتحكم في تبويبه، فتفتح كل رسالة تبويبًا جديدًا. الأسرع: «تطبيق الحاسوب»، أو الإرسال التلقائي في برنامج أدوات إتقان.</p>
      <p class="wa-mute">الأرقام التي تبدأ بصفر يُستبدل صفرها بمفتاح الدولة، والتي تبدأ بـ + أو 00 تبقى كما هي.</p>
    </div>
  </section>
  <section class="wa-card">
    <h2>٢. نص الرسالة</h2>
    <textarea class="input" data-r="tpl" placeholder="مثال: السلام عليكم {الاسم}، يسرّنا تذكيرك بموعد الدورة يوم {الموعد}."></textarea>
    <div class="wa-mute">اضغط على اسم عمود لإدراجه؛ سيُستبدل ببيانات كل صف. ولتنويع الرسائل اكتب بدائل بين معقوفين مثل <bdi dir="rtl" style="font-weight:700;color:var(--wa)">[مرحبًا|أهلًا|السلام عليكم]</bdi> فتُختار إحداها لكل رقم.</div>
    <div class="wa-chips" data-r="chips"></div>
    <div class="wa-mute" data-r="miss" style="color:var(--wa-warn)"></div>
    <div class="wa-chat"><span class="wa-to" data-r="pto">معاينة الرسالة</span><div class="wa-bub" data-r="pbub"></div></div>
  </section>
</div>
<section class="wa-card wa-q">
  <div class="wa-qhead"><h2 style="margin:0">٣. طابور الإرسال</h2><span class="wa-mute" data-r="prog">ارفع ملفًا لتبدأ.</span></div>
  <div class="wa-bar"><div data-r="barf"></div></div>
  <div data-r="cur"></div>
  <div class="wa-tools">
    <input class="input" type="text" data-r="q" placeholder="ابحث باسم أو رقم">
    <select class="input" data-r="flt"><option value="all">الكل</option><option value="pending">المتبقي</option><option value="sent">تم الإرسال</option><option value="skipped">متخطّى</option><option value="bad">رقم غير صالح</option><option value="nowa">ليس على واتساب</option><option value="fail">تعذّر الإرسال</option></select>
    <button type="button" class="btn light sm" data-r="copyRep">نسخ التقرير</button>
    <button type="button" class="btn light sm" data-r="xlsRep">تنزيل التقرير Excel</button>
    <button type="button" class="btn light sm" data-r="reset">إعادة تعيين الحالات</button>
  </div>
  <div class="wa-scroll"><table><thead><tr><th>#</th><th>الاسم</th><th>الرقم</th><th>الرسالة</th><th>الحالة</th><th>إجراء</th></tr></thead><tbody data-r="tb"></tbody></table></div>
</section>
<section class="wa-card wa-q wa-auto" data-r="auto"></section>
<section class="wa-card wa-q wa-tips">
  <h2>إرشادات مهمة</h2>
  <ul>
    <li>تفتح الأداة محادثة كل رقم والرسالة مكتوبة فيها، ثم تضغط أنت «إرسال» داخل واتساب. هذه أسلم طريقة ولا تحتاج إلى أي اشتراك.</li>
    <li>بعد الإرسال ارجع إلى هذه الصفحة؛ تنتقل الأداة إلى الرقم التالي، وتُحفظ حالة كل رقم على جهازك حتى تكمل لاحقًا.</li>
    <li>أرسل لمن يعرفك أو سجّل لديك، وتجنّب إرسال مئات الرسائل المتطابقة دفعة واحدة؛ فكثرة البلاغات قد تؤدي إلى حظر الرقم. استعمل «فاصل بين الرسائل» والبدائل بين المعقوفين لتقليل التشابه.</li>
    <li>تُقرأ التواريخ والأرقام من الملف كما تظهر في Excel، ويُقرأ عمود الرقم كاملًا ولو كان مخزّنًا رقمًا (تُضاف مفتاح الدولة إن سقط الصفر الأول).</li>
    <li>الإرسال الآلي الكامل دون ضغط يدوي يتطلب واجهة WhatsApp Business الرسمية من Meta مع قوالب رسائل معتمدة.</li>
  </ul>
</section>`;

const LABEL = { pending: 'متبقٍّ', sent: 'تم الإرسال', skipped: 'متخطّى', bad: 'غير صالح', nowa: 'ليس على واتساب', fail: 'تعذّر الإرسال' };
const digits = s => String(s ?? '').replace(/[٠-٩]/g, d => '٠١٢٣٤٥٦٧٨٩'.indexOf(d)).replace(/[۰-۹]/g, d => '۰۱۲۳۴۵۶۷۸۹'.indexOf(d));
const valid = d => /^\d{10,15}$/.test(d);

export function renderWhatsApp(root) {
  if (!document.getElementById('wa-css')) document.head.append(Object.assign(document.createElement('style'), { id: 'wa-css', textContent: CSS }));
  const box = document.createElement('div');
  box.className = 'wa'; box.innerHTML = HTML; root.append(box);
  const R = {}; box.querySelectorAll('[data-r]').forEach(e => { R[e.dataset.r] = e; });
  const AUTO = window.itqDesktop?.wa || null;

  let XLSX = null, wb = null, fileKey = '', heads = [], data = [], raws = [], rows = [], idx = -1, used = false, waitTill = 0, waitTimer = 0;
  R.cc.value = ls.get('cc', '966');
  R.mode.value = ls.get('mode', 'app');
  R.tpl.value = ls.get('tpl', '');
  R.gap.value = String(ls.get('gap', 10));
  R.dupSkip.checked = ls.get('dup', true);
  const getX = async () => (XLSX ||= await libs.xlsx());

  function phone(raw) {
    const s = digits(raw).trim(); if (!s) return '';
    let d = s.replace(/\D/g, ''); const cc = digits(R.cc.value).replace(/\D/g, '');
    if (s.startsWith('+')) { /* يبقى كما هو */ }
    else if (d.startsWith('00')) d = d.slice(2);
    else if (d.startsWith('0')) d = cc + d.replace(/^0+/, '');
    else if (cc && d.length <= 9) d = cc + d;
    return d;
  }
  const colOf = k => heads.indexOf(k.trim());
  // بدائل [أ|ب|ج]: اختيار ثابت لكل صف (المعاينة هي ما يُرسل)
  const pick = (tpl, seed) => { let n = 0; return tpl.replace(/\[([^\[\]]*\|[^\[\]]*)\]/g, (m, body) => { const o = body.split('|'); n++; const h = Math.abs(Math.sin((seed + 1) * 12.9898 + n * 78.233) * 43758.5453); return o[Math.floor((h - Math.floor(h)) * o.length)]; }); };
  const fill = (tpl, r, seed = 0) => pick(tpl, seed).replace(/\{([^{}]+)\}/g, (m, k) => { const i = colOf(k); return i < 0 ? m : String(r[i] ?? ''); });
  const fillHTML = (tpl, r, seed = 0) => pick(tpl, seed).split(/(\{[^{}]+\})/g).map(p => {
    const m = p.match(/^\{([^{}]+)\}$/); if (!m) return esc(p);
    const i = colOf(m[1]); return i < 0 ? '<span class="wa-miss">' + esc(p) + '</span>' : esc(r[i] ?? '');
  }).join('');
  const link = (d, msg) => R.mode.value === 'web'
    ? 'https://web.whatsapp.com/send?phone=' + d + '&text=' + encodeURIComponent(msg)
    : R.mode.value === 'desk' ? 'whatsapp://send?phone=' + d + '&text=' + encodeURIComponent(msg)
    : 'https://wa.me/' + d + '?text=' + encodeURIComponent(msg);
  // واتساب ويب يفتح في تبويب واحد يُعاد استخدامه، والرابط المباشر للتطبيق لا يفتح تبويبًا
  const target = () => R.mode.value === 'web' ? 'itq-wa-web' : R.mode.value === 'desk' ? '_self' : '_blank';
  const storeKey = () => 'st:' + fileKey + ':' + R.sheet.value;
  const save = () => { const o = {}; rows.forEach(x => { if (x.st === 'sent' || x.st === 'nowa' || x.st === 'fail' || (x.st === 'skipped' && !x.auto)) o[x.i] = x.st; }); ls.set(storeKey(), o); };
  const nextPending = from => { for (let k = from; k < rows.length; k++) if (rows[k].st === 'pending') return k; for (let k = 0; k < from; k++) if (rows[k].st === 'pending') return k; return -1; };

  function loadSheet(name) {
    // النصوص كما تظهر في Excel (التواريخ والعملات)، والقيم الخام لعمود الرقم (رقم طويل لا يصير 9.66E+11)
    const ws = wb.Sheets[name];
    const keep = (r) => r.some(c => String(c).trim() !== '');
    const txt = XLSX.utils.sheet_to_json(ws, { header: 1, raw: false, defval: '' }), raw = XLSX.utils.sheet_to_json(ws, { header: 1, raw: true, defval: '' });
    const a = [], b = []; txt.forEach((r, i) => { if (keep(r)) { a.push(r); b.push(raw[i] || r); } });
    heads = (a.shift() || []).map((h, i) => String(h).trim() || ('عمود ' + (i + 1))); b.shift(); data = a; raws = b;
    let pi = heads.findIndex(h => /جوال|هاتف|موبايل|رقم|واتس|phone|mobile|whats|tel/i.test(h));
    if (pi < 0) { let best = 0; heads.forEach((h, i) => { const n = raws.filter(r => /^\+?[\d٠-٩\s-]{8,}$/.test(String(r[i]).trim())).length; if (n > best) { best = n; pi = i; } }); }
    pi = Math.max(pi, 0);
    let ni = heads.findIndex(h => /اسم|name/i.test(h)); if (ni < 0) ni = heads.length > 1 ? (pi === 0 ? 1 : 0) : 0;
    const opts = heads.map((h, i) => '<option value="' + i + '">' + esc(h) + '</option>').join('');
    R.pcol.innerHTML = opts; R.ncol.innerHTML = opts; R.pcol.value = pi; R.ncol.value = ni;
    R.chips.innerHTML = heads.map(h => '<button type="button" data-h="' + esc(h) + '">' + esc(h) + '</button>').join('');
    if (!R.tpl.value.trim()) R.tpl.value = 'السلام عليكم {' + heads[ni] + '}،\n';
    R.cfg.hidden = false; idx = -1; build();
  }
  function openWB(book, name) {
    wb = book; fileKey = name; R.fname.textContent = name;
    R.sheet.innerHTML = wb.SheetNames.map(n => '<option>' + esc(n) + '</option>').join('');
    loadSheet(wb.SheetNames[0]);
    if (!used) { used = true; try { trackUse(); } catch { } }
  }
  async function readFile(f) {
    if (!f) return;
    try { await getX(); openWB(XLSX.read(new Uint8Array(await f.arrayBuffer()), { type: 'array' }), f.name); }
    catch (e) { console.error(e); toast('تعذّرت قراءة الملف، تأكد أنه ملف Excel أو CSV صالح.', true); }
  }

  function build() {
    if (!heads.length) return;
    const pi = +R.pcol.value, ni = +R.ncol.value, tpl = R.tpl.value, saved = ls.get(storeKey(), {}), seen = {};
    const dupSkip = R.dupSkip.checked;
    rows = data.map((r, i) => {
      const rawP = typeof raws[i]?.[pi] === 'number' ? Math.round(raws[i][pi]).toString() : r[pi];
      const d = phone(rawP); const ok = valid(d), dup = ok && !!seen[d];
      const note = !ok ? 'رقم غير صالح' : (dup ? 'مكرر' : ''); if (ok) seen[d] = 1;
      return { i, r, name: String(r[ni] ?? ''), raw: r[pi], d, msg: fill(tpl, r, i), st: ok ? (saved[i] || (dup && dupSkip ? 'skipped' : 'pending')) : 'bad', auto: ok && !saved[i] && dup && dupSkip, note };
    });
    const ok = rows.filter(x => x.st !== 'bad').length, dup = rows.filter(x => x.note === 'مكرر').length;
    R.stat.innerHTML = '<span><b>' + rows.length + '</b> صفًّا</span><span><b>' + ok + '</b> رقمًا صالحًا</span>'
      + (rows.length - ok ? '<span style="color:var(--wa-warn)"><b>' + (rows.length - ok) + '</b> غير صالح</span>' : '')
      + (dup ? '<span><b>' + dup + '</b> مكرر</span>' : '');
    if (idx < 0 || idx >= rows.length || rows[idx].st !== 'pending') idx = nextPending(0);
    render();
  }

  // أسماء بين {} لا يقابلها عمود في الملف: تُنبَّه لها قبل الإرسال
  function missing() {
    const ks = [...new Set([...R.tpl.value.matchAll(/\{([^{}]+)\}/g)].map(m => m[1].trim()))].filter(k => heads.length && colOf(k) < 0);
    R.miss.innerHTML = ks.length ? 'لا يوجد في الملف عمود باسم: ' + ks.map(k => '<b>{' + esc(k) + '}</b>').join('، ') + ' — سيُرسل كما هو؛ صحّح الاسم أو احذفه.' : '';
  }
  function preview() {
    missing();
    const r = rows[idx >= 0 ? idx : 0], tpl = R.tpl.value;
    R.pto.textContent = r ? ('إلى: ' + (r.name || 'بلا اسم') + ' ‎+' + r.d) : 'معاينة الرسالة';
    R.pbub.innerHTML = (tpl.trim() ? (r ? fillHTML(tpl, r.r, r.i) : esc(pick(tpl, 0))) : 'اكتب رسالتك لتظهر هنا كما ستصل.') + '<i>الآن</i>';
  }
  function render() {
    preview();
    const sendable = rows.filter(x => x.st !== 'bad'), done = sendable.filter(x => x.st !== 'pending').length;
    R.barf.style.width = (sendable.length ? done / sendable.length * 100 : 0) + '%';
    R.prog.textContent = rows.length ? ('أُنجز ' + done + ' من ' + sendable.length) : 'ارفع ملفًا لتبدأ.';
    const c = rows[idx];
    if (!rows.length) R.cur.innerHTML = '';
    else if (!c || idx < 0) R.cur.innerHTML = '<div class="wa-done">اكتمل الطابور، أُرسلت جميع الرسائل.</div>';
    else R.cur.innerHTML = '<div class="wa-cur"><div><div class="wa-mute">الصف ' + (c.i + 2) + ' في الملف' + (c.note ? ' — ' + esc(c.note) : '') + '</div>'
      + '<div class="wa-who">' + esc(c.name || 'بلا اسم') + '</div><div class="wa-num">+' + esc(c.d) + '</div></div>'
      + '<div class="wa-acts"><a class="btn wa-go" data-a="go" target="' + target() + '" rel="noopener" href="' + esc(link(c.d, c.msg)) + '"' + (Date.now() < waitTill ? ' aria-disabled="true"' : '') + '>افتح واتساب وأرسل</a>'
      + '<button type="button" class="btn light" data-a="next">تم، التالي</button><button type="button" class="btn light" data-a="skip">تخطَّ</button></div>'
      + '<div class="wa-wait" data-r="waitTxt" style="grid-column:1/-1"></div>'
      + (R.mode.value === 'desk' && /[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}]/u.test(c.msg) ? '<div class="wa-mute" style="grid-column:1/-1;color:var(--wa-warn)">تطبيق واتساب للحاسوب قد يُظهر بعض الرموز التعبيرية علامة «�» عند فتح الرسالة من رابط. لتصل كما هي استخدم «واتساب ويب» أو الإرسال التلقائي في البرنامج.</div>' : '')
      + '</div>';
    tick();
    table();
  }
  function table() {
    const q = digits(R.q.value).trim().toLowerCase(), f = R.flt.value;
    const list = rows.filter(x => (f === 'all' || x.st === f) && (!q || x.name.toLowerCase().includes(q) || x.d.includes(q)));
    R.tb.innerHTML = list.slice(0, 500).map(x => '<tr><td>' + (x.i + 1) + '</td><td>' + esc(x.name) + '</td><td class="n">' + (x.st === 'bad' ? esc(x.raw) : '+' + esc(x.d)) + '</td>'
      + '<td class="m">' + esc(x.msg) + '</td><td><span class="wa-tag wa-t-' + x.st + '">' + LABEL[x.st] + '</span>' + (x.note && x.st !== 'bad' ? ' <span class="wa-mute">' + esc(x.note) + '</span>' : '') + '</td><td>'
      + (x.st === 'bad' ? '' : '<a class="btn light sm" target="' + target() + '" rel="noopener" data-send="' + x.i + '" href="' + esc(link(x.d, x.msg)) + '">' + (x.st === 'sent' ? 'إعادة' : 'إرسال') + '</a>') + '</td></tr>').join('')
      + (list.length > 500 ? '<tr><td colspan="6" class="wa-mute">تُعرض أول 500 نتيجة؛ استخدم البحث للوصول إلى البقية.</td></tr>' : '')
      + (!list.length && rows.length ? '<tr><td colspan="6" class="wa-mute">لا توجد نتائج.</td></tr>' : '');
  }
  // الفاصل بين الرسائل: زر الإرسال التالي ينتظر عدد الثواني المختار (يقلّل خطر الحظر)
  function tick() {
    clearTimeout(waitTimer);
    const left = Math.ceil((waitTill - Date.now()) / 1000), go = R.cur.querySelector('.wa-go'), w = R.cur.querySelector('[data-r="waitTxt"]');
    if (left > 0) { if (go) go.setAttribute('aria-disabled', 'true'); if (w) w.textContent = 'انتظر ' + left + ' ثانية قبل الرسالة التالية…'; waitTimer = setTimeout(tick, 500); }
    else { if (go) go.removeAttribute('aria-disabled'); if (w) w.textContent = ''; }
  }
  function mark(i, st) {
    const x = rows[i]; if (!x || x.st === 'bad') return; x.st = st; x.auto = false; save();
    if (st === 'sent') waitTill = Date.now() + (+R.gap.value || 0) * 1000;
    idx = nextPending(i + 1); render();
  }

  /* ---------- الإرسال التلقائي (برنامج أدوات إتقان لسطح المكتب فقط) ---------- */
  function autoUI() {
    if (!AUTO) {
      R.auto.innerHTML = '<h2>٤. الإرسال التلقائي</h2><p class="wa-mute" style="font-size:15px">في برنامج «أدوات إتقان» لسطح المكتب ترسل الأداة الرسائل بنفسها رقمًا بعد رقم: تفتح المحادثة، وتنتظر معاينة الروابط، وتضغط إرسال، ثم تنتقل إلى التالي مع فواصل عشوائية وحد يومي. المتصفح لا يسمح بذلك لأي موقع.</p><a class="btn light sm" href="#/tool/desktop-app">تنزيل برنامج سطح المكتب</a>';
      return;
    }
    const A = ls.get('auto', {}), v = (k, d) => (A[k] ?? d);
    R.auto.innerHTML = '<h2>٤. الإرسال التلقائي</h2>'
      + '<p class="wa-mute">تفتح الأداة نافذة واتساب داخل البرنامج (امسح رمز QR مرة واحدة)، ثم ترسل كل رسالة بنفسها وتتأكد من خروجها قبل الانتقال إلى التالية.</p>'
      + '<div class="wa-row"><button type="button" class="btn light sm" data-x="open">افتح واتساب داخل البرنامج</button><span data-x="login" class="wa-mute"><i class="wa-dot"></i>لم تُفتح نافذة واتساب بعد</span></div>'
      + '<div class="wa-row">'
      + '<label>انتظار قبل الإرسال (ثانية)<input class="input" type="number" min="0" max="60" data-x="prev" value="' + v('prev', 10) + '"></label>'
      + '<label>فاصل عشوائي: من (ثانية)<input class="input" type="number" min="0" data-x="dmin" value="' + v('dmin', 20) + '"></label>'
      + '<label>إلى (ثانية)<input class="input" type="number" min="0" data-x="dmax" value="' + v('dmax', 45) + '"></label>'
      + '<label>الحد اليومي<input class="input" type="number" min="1" data-x="cap" value="' + v('cap', 150) + '"></label>'
      + '<label>استراحة بعد كل<input class="input" type="number" min="0" data-x="bEvery" value="' + v('bEvery', 25) + '"></label>'
      + '<label>مدة الاستراحة (دقيقة)<input class="input" type="number" min="0" data-x="bMin" value="' + v('bMin', 5) + '"></label>'
      + '</div>'
      + '<div class="wa-auto-btns"><button type="button" class="btn wa-go" data-x="start">ابدأ الإرسال التلقائي</button><button type="button" class="btn light" data-x="pause" hidden>إيقاف مؤقت</button><button type="button" class="btn light" data-x="resume" hidden>استئناف</button><button type="button" class="btn light" data-x="stop" hidden>إيقاف</button></div>'
      + '<div class="wa-auto-st" data-x="st">جاهز. اليوم: ' + dayCount() + ' رسالة.</div>';
    R.auto.addEventListener('input', e => { const k = e.target.dataset?.x; if (!k) return; const o = ls.get('auto', {}); o[k] = +e.target.value; ls.set('auto', o); });
    R.auto.addEventListener('click', e => {
      const k = e.target.closest('[data-x]')?.dataset.x;
      if (k === 'open') AUTO.open().then(loginPoll);
      if (k === 'start') autoRun();
      if (k === 'pause') { run.paused = true; btns(); say('أُوقف الإرسال مؤقتًا بعد الرسالة الحالية.'); }
      if (k === 'resume') { run.paused = false; btns(); say('استُؤنف الإرسال.'); }
      if (k === 'stop') { run.on = false; run.paused = false; AUTO.stop(); btns(); say('أُوقف الإرسال.'); }
    });
    loginPoll();
  }
  const X = (k) => R.auto.querySelector('[data-x="' + k + '"]');
  const num = (k, d) => { const n = +X(k)?.value; return Number.isFinite(n) ? n : d; };
  const say = (t) => { const el = X('st'); if (el) el.textContent = t; };
  const today = () => new Date().toISOString().slice(0, 10);
  const dayCount = () => { const o = ls.get('day', {}); return o.d === today() ? o.n : 0; };
  const dayAdd = () => { ls.set('day', { d: today(), n: dayCount() + 1 }); };
  const run = { on: false, paused: false };
  function btns() {
    if (!X('start')) return;
    X('start').hidden = run.on; X('pause').hidden = !run.on || run.paused; X('resume').hidden = !run.on || !run.paused; X('stop').hidden = !run.on;
  }
  let pollT = 0;
  async function loginPoll() {
    clearTimeout(pollT);
    if (!R.auto.isConnected) return;
    const s = await AUTO.state().catch(() => null), el = X('login');
    if (el) el.innerHTML = !s?.open ? '<i class="wa-dot"></i>لم تُفتح نافذة واتساب بعد' : s.logged ? '<i class="wa-dot on"></i>واتساب متصل وجاهز' : s.qr ? '<i class="wa-dot off"></i>امسح رمز QR من هاتفك في نافذة واتساب' : '<i class="wa-dot"></i>جارٍ تحميل واتساب…';
    pollT = setTimeout(loginPoll, 3000);
  }
  // انتظار بعدّ تنازلي يحترم الإيقاف المؤقت والإيقاف
  async function waitSec(sec, label) {
    const end = Date.now() + sec * 1000;
    while (run.on && Date.now() < end) {
      if (run.paused) { say('متوقف مؤقتًا — اضغط «استئناف» للمتابعة.'); await new Promise(r => setTimeout(r, 500)); continue; }
      say(label + ' ' + Math.ceil((end - Date.now()) / 1000) + ' ثانية…'); await new Promise(r => setTimeout(r, 500));
    }
  }
  async function autoRun() {
    if (!rows.length) { toast('ارفع ملف الأرقام أولًا.', true); return; }
    if (!R.tpl.value.trim()) { toast('اكتب نص الرسالة أولًا.', true); return; }
    if (run.on) return;
    run.on = true; run.paused = false; btns();
    let n = 0;
    try {
      while (run.on) {
        while (run.paused && run.on) { say('متوقف مؤقتًا — اضغط «استئناف» للمتابعة.'); await new Promise(r => setTimeout(r, 500)); }
        if (!run.on) break;
        const k = nextPending(idx >= 0 ? idx : 0);
        if (k < 0) { say('اكتمل الطابور: أُرسلت جميع الرسائل.'); toast('اكتمل الإرسال.'); break; }
        if (dayCount() >= num('cap', 150)) { say('بلغت الحد اليومي (' + num('cap', 150) + ' رسالة). أكمل غدًا أو ارفع الحد.'); break; }
        idx = k; render();
        const x = rows[k];
        say('جارٍ الإرسال إلى ' + (x.name || 'بلا اسم') + ' (+' + x.d + ')…');
        const r = await AUTO.send({ phone: x.d, text: x.msg, previewWait: num('prev', 10) });
        if (r.status === 'stopped' || !run.on) break;
        if (r.status === 'login') { run.paused = true; btns(); say('سجّل الدخول في نافذة واتساب (امسح رمز QR)، ثم اضغط «استئناف».'); AUTO.open(); continue; }
        if (r.status === 'busy') { await new Promise(r2 => setTimeout(r2, 1000)); continue; }
        x.auto = false;
        if (r.status === 'sent') { x.st = 'sent'; dayAdd(); n++; }
        else if (r.status === 'nowa' || r.status === 'invalid') { x.st = 'nowa'; x.note = r.note || ''; }
        else { x.st = 'fail'; x.note = r.note || ''; }
        save(); idx = nextPending(k + 1); render();
        if (r.status !== 'sent' || nextPending(0) < 0) continue;
        const be = num('bEvery', 25);
        if (be > 0 && n % be === 0) await waitSec(num('bMin', 5) * 60, 'استراحة لحماية الرقم: الرسالة التالية بعد');
        else { const a = Math.max(0, num('dmin', 20)), b = Math.max(a, num('dmax', 45)); await waitSec(a + Math.random() * (b - a), 'الرسالة التالية بعد'); }
      }
    } finally {
      run.on = false; run.paused = false; btns();
      const el = X('st'); if (el && /جارٍ|بعد/.test(el.textContent)) say('أُوقف الإرسال. أُرسل في هذه الجولة ' + n + ' رسالة، واليوم ' + dayCount() + '.');
    }
  }

  R.file.addEventListener('change', e => readFile(e.target.files[0]));
  ['dragenter', 'dragover'].forEach(t => R.drop.addEventListener(t, e => { e.preventDefault(); R.drop.classList.add('over'); }));
  ['dragleave', 'drop'].forEach(t => R.drop.addEventListener(t, e => { e.preventDefault(); R.drop.classList.remove('over'); }));
  R.drop.addEventListener('drop', e => readFile(e.dataTransfer.files[0]));
  R.demo.addEventListener('click', async () => {
    try { await getX(); } catch (e) { toast(e.message, true); return; }
    const ws = XLSX.utils.aoa_to_sheet([['الاسم', 'الجوال', 'الدورة', 'الموعد'], ['سارة العتيبي', '0501234567', 'التصميم الداخلي', 'الأحد 8 مساءً'], ['محمد الغامدي', '+966551112233', 'الإظهار المعماري', 'الاثنين 7 مساءً'], ['ليلى حسن', '00201001234567', 'الذكاء الاصطناعي', 'الثلاثاء 9 مساءً'], ['عمر', '12345', 'التصميم الداخلي', 'الأحد 8 مساءً'], ['سارة (مكرر)', '966501234567', 'التصميم الداخلي', 'الأحد 8 مساءً']]);
    const b = XLSX.utils.book_new(); XLSX.utils.book_append_sheet(b, ws, 'المشتركون');
    R.tpl.value = '[السلام عليكم|مساء الخير|أهلًا] {الاسم}،\nنذكّرك بموعد دورة «{الدورة}» يوم {الموعد}.\n[نسعد بحضورك.|ننتظرك.]';
    openWB(b, 'بيانات تجريبية.xlsx');
  });
  R.sheet.addEventListener('change', () => loadSheet(R.sheet.value));
  R.cc.addEventListener('input', () => { ls.set('cc', R.cc.value); build(); });
  const webNote = () => { R.webNote.hidden = !(R.mode.value === 'web' && !AUTO); };
  R.mode.addEventListener('change', () => { ls.set('mode', R.mode.value); webNote(); render(); });
  R.gap.addEventListener('change', () => { ls.set('gap', +R.gap.value); if (!+R.gap.value) waitTill = 0; render(); });
  R.dupSkip.addEventListener('change', () => {
    ls.set('dup', R.dupSkip.checked);
    // المكرر المتخطّى تلقائيًا يعود متبقيًا عند إلغاء الخيار (وما أرسلته أو تخطيته بنفسك يبقى كما هو)
    build();
  });
  R.pasteBtn.addEventListener('click', () => { R.pasteBox.hidden = !R.pasteBox.hidden; if (!R.pasteBox.hidden) R.pasteTxt.focus(); });
  R.pasteGo.addEventListener('click', async () => {
    const lines = R.pasteTxt.value.split(/\r?\n/).map(t => t.trim()).filter(Boolean);
    if (!lines.length) { toast('الصق رقمًا واحدًا على الأقل.', true); return; }
    try { await getX(); } catch (e) { toast(e.message, true); return; }
    const aoa = [['الاسم', 'الجوال']];
    lines.forEach(t => { const m = t.split(/[,،;\t]/); const p = m.shift().trim(); aoa.push([m.join(' ').trim(), p]); });
    const b = XLSX.utils.book_new(); XLSX.utils.book_append_sheet(b, XLSX.utils.aoa_to_sheet(aoa), 'أرقام');
    R.pasteBox.hidden = true;
    openWB(b, 'أرقام ملصوقة (' + lines.length + ')');
  });
  ['pcol', 'ncol'].forEach(k => R[k].addEventListener('change', build));
  R.tpl.addEventListener('input', () => { ls.set('tpl', R.tpl.value); rows.forEach(x => { x.msg = fill(R.tpl.value, x.r, x.i); }); render(); });
  R.chips.addEventListener('click', e => {
    const hd = e.target.dataset?.h; if (!hd) return;
    const t = R.tpl, s = t.selectionStart, v = '{' + hd + '}';
    t.value = t.value.slice(0, s) + v + t.value.slice(t.selectionEnd); t.focus(); t.selectionStart = t.selectionEnd = s + v.length;
    t.dispatchEvent(new Event('input'));
  });
  R.cur.addEventListener('click', e => {
    const a = e.target.closest('[data-a]')?.dataset.a; if (!a) return;
    if (a === 'go') { if (Date.now() < waitTill) { e.preventDefault(); return; } const k = idx; setTimeout(() => mark(k, 'sent'), 400); }
    if (a === 'next') mark(idx, 'sent');
    if (a === 'skip') mark(idx, 'skipped');
  });
  R.tb.addEventListener('click', e => {
    const a = e.target.closest('[data-send]'); if (!a) return;
    const i = +a.dataset.send;
    setTimeout(() => { rows[i].st = 'sent'; rows[i].auto = false; save(); waitTill = Date.now() + (+R.gap.value || 0) * 1000; if (idx === i) idx = nextPending(i + 1); render(); }, 400);
  });
  R.q.addEventListener('input', table); R.flt.addEventListener('change', table);
  R.reset.addEventListener('click', () => { if (!rows.length) return; ls.set(storeKey(), {}); waitTill = 0; idx = -1; build(); toast('أُعيدت جميع الحالات إلى «متبقٍّ».'); });
  R.xlsRep.addEventListener('click', async () => {
    if (!rows.length) return;
    try { await getX(); } catch (e) { toast(e.message, true); return; }
    const aoa = [['#', 'الاسم', 'الرقم', 'الحالة', 'ملاحظة', 'الرسالة'], ...rows.map(x => [x.i + 1, x.name, x.st === 'bad' ? String(x.raw) : '+' + x.d, LABEL[x.st], x.note, x.msg])];
    const ws = XLSX.utils.aoa_to_sheet(aoa); ws['!cols'] = [{ wch: 5 }, { wch: 22 }, { wch: 17 }, { wch: 11 }, { wch: 12 }, { wch: 60 }];
    const b = XLSX.utils.book_new(); b.Workbook = { Views: [{ RTL: true }] }; XLSX.utils.book_append_sheet(b, ws, 'التقرير');
    download(new Blob([XLSX.write(b, { bookType: 'xlsx', type: 'array' })], { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' }), 'تقرير واتساب.xlsx');
  });
  R.copyRep.addEventListener('click', async () => {
    if (!rows.length) return;
    const txt = ['الاسم\tالرقم\tالحالة', ...rows.map(x => x.name + '\t' + (x.d || x.raw) + '\t' + LABEL[x.st])].join('\n');
    try { await navigator.clipboard.writeText(txt); toast('نُسخ التقرير؛ الصقه في Excel.'); } catch { toast('تعذّر النسخ في هذا المتصفح.', true); }
  });
  autoUI(); webNote();
  preview();
}
