// صفحة «برنامج إتقان لسطح المكتب»:
// - على الموقع: تعريف بالبرنامج ورابط تنزيله.
// - داخل البرنامج: مركز التنزيلات، يحمّل أحدث البلجنات والبرامج بكود المستخدم مباشرة إلى جهازه ويتابع تحديثاتها.
import { h, ico, toast, libs } from '../ui.js';
import { licenseToken, getLicense, hasTool, refresh } from '../license.js';
import { CONFIG } from '../app.js';

const D = () => window.itqDesktop;
const fmtDate = (iso) => new Date(iso).toLocaleDateString('ar-SA-u-nu-latn-ca-gregory', { year: 'numeric', month: 'long', day: 'numeric' });
const newer = (a, b) => { const x = String(a || '0').split('.').map(Number), y = String(b || '0').split('.').map(Number); for (let i = 0; i < 3; i++) { if ((x[i] || 0) !== (y[i] || 0)) return (x[i] || 0) > (y[i] || 0); } return false; };

async function api(pack) {
  const r = await fetch('/api/plugins', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ token: licenseToken(), pack }) });
  const ct = r.headers.get('content-type') || '';
  if (!r.ok) { const d = ct.includes('json') ? await r.json().catch(() => ({})) : {}; throw new Error(d.error || 'تعذّر التنزيل (' + r.status + ').'); }
  if (ct.includes('json')) return r.json();
  const name = (/filename="([^"]+)"/.exec(r.headers.get('content-disposition') || '') || [])[1];
  return { blob: await r.blob(), name };
}

// العناصر التي يمكن تنزيلها من مركز التنزيلات
const ITEMS = [
  { id: 'max', tool: 'max-plugins', title: 'أدوات إتقان لـ 3ds Max', icon: 'box', desc: 'مولد الأرضيات والكاميرات وخطوط التكوين وكل بلجنات إتقان في حزمة واحدة.', ver: (v) => v.version,
    hint: 'اسحب ملف ‎.mzp داخل نافذة 3ds Max لتثبيته أو تحديثه.' },
  { id: 'pm', tool: 'project-manager', title: 'مدير المشاريع داخل 3ds Max', icon: 'folder-open', desc: 'لوحة إدارة المشاريع والأصول داخل 3ds Max (2025 فأحدث).', ver: (v) => v.pm,
    hint: 'اسحب ملف ‎.mzp داخل نافذة 3ds Max.' },
  { id: 'pm-app', tool: 'project-manager', title: 'برنامج مدير المشاريع المستقل', icon: 'app-window', desc: 'يعمل دون فتح 3ds Max: فهرسة مكتباتك والبحث فيها وإدراج الموديلات.', ver: () => CONFIG.pmApp?.version || '',
    hint: 'شغّل ملف التثبيت بعد التنزيل.', available: () => CONFIG.pmApp?.available },
  { id: 'revit', tool: 'revit-tools', title: 'أدوات إتقان لـ Revit', icon: 'building-2', desc: 'أدوات الغرف والأبواب واللوحات والتصدير (عبر pyRevit، من Revit 2019 إلى 2026).', ver: (v) => v.revit,
    hint: 'بعد التنزيل اضغط «تثبيت» لتشغيل ملف التثبيت، ثم أعد تشغيل Revit.' },
];

function websitePage(root) {
  const d = CONFIG.desktopApp || {};
  const btn = h('a', { class: 'btn' + (d.downloadUrl ? '' : ' disabled'), href: d.downloadUrl || '#', ...(d.downloadUrl ? {} : { 'aria-disabled': 'true', onclick: (e) => { e.preventDefault(); toast('ملف التثبيت سيتاح قريبًا.'); } }) },
    ico('download', 18), d.downloadUrl ? 'تنزيل البرنامج لويندوز' + (d.version ? ' — الإصدار ' + d.version : '') : 'قريبًا');
  const feats = [
    ['layers', 'كل الأدوات في برنامج واحد', 'أدوات PDF والصور والحاسبات الهندسية واستوديو الريندر وأدوات Photoshop و Revit، في نافذة مستقلة على جهازك.'],
    ['wifi-off', 'يعمل دون إنترنت', 'أدوات الملفات والحاسبات وصانعات Photoshop والخطوط تعمل كاملة دون اتصال، والملفات لا تغادر جهازك.'],
    ['sparkles', 'الذكاء الاصطناعي و Viz', 'استوديو الإظهار ودراسات الجدوى ومكتبات الخامات والموديلات تعمل عند الاتصال بالإنترنت.'],
    ['download', 'مركز تنزيلات مباشر', 'أيقونة «ITQAN Downloads» على سطح المكتب تحمّل أحدث بلجنات ماكس و Revit ومدير المشاريع بكودك مباشرة، وتنبّهك بالتحديثات.'],
    ['refresh-cw', 'يتحدث تلقائيًا', 'كل أداة جديدة تضاف إلى الموقع تظهر في البرنامج تلقائيًا عند الاتصال، دون إعادة التثبيت.'],
    ['key-round', 'اشتراك واحد', 'فعّل كودك مرة واحدة داخل البرنامج لتفتح الأدوات المدفوعة.'],
  ];
  root.append(
    h('div', { class: 'panel pg-hero' }, h('div', {}, h('h3', { style: { margin: '0 0 6px' } }, 'أدوات إتقان لسطح المكتب'),
      h('p', { class: 'muted', style: { margin: 0 } }, 'كل أدوات الموقع في برنامج على جهازك، مع مركز تنزيلات يحمّل البلجنات وتحديثاتها مباشرة بكود اشتراكك.'),
      h('p', { class: 'compat-line', style: { marginTop: '8px' } }, h('b', {}, 'يعمل على: '), 'Windows 10 و 11 (64-bit)')), btn),
    h('div', { class: 'dk-feats' }, ...feats.map(([i, t, s]) => h('div', { class: 'panel dk-feat' }, ico(i, 22), h('b', {}, t), h('p', { class: 'muted' }, s)))),
    h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'التثبيت'), h('ol', { class: 'pg-list' },
      h('li', {}, 'نزّل ملف التثبيت وشغّله، ثم اختر مكان التثبيت.'),
      h('li', {}, 'تظهر أيقونتان على سطح المكتب: «ITQAN Tools» لفتح الأدوات، و«ITQAN Downloads» لمركز التنزيلات.'),
      h('li', {}, 'إذا ظهرت رسالة Windows SmartScreen فاضغط «More info» ثم «Run anyway»، لأن البرنامج جديد وغير موقّع رقميًا بعد.'))));
}

async function centerPage(root) {
  const S = await D().settings(), info = await D().info();
  const installed = { ...(S.installed || {}) };
  const status = h('div', { class: 'note info dk-status' });
  const folder = h('code', { dir: 'ltr' }, S.downloadDir);
  const list = h('div', { class: 'dk-items' });
  let versions = {};

  async function paintStatus() {
    await refresh().catch(() => { });
    const L = getLicense();
    status.innerHTML = '';
    status.append(h('b', {}, `أدوات إتقان لسطح المكتب — الإصدار ${info.version}`), ' · ', info.online ? 'متصل بالإنترنت' : 'دون اتصال', h('br'),
      L?.token ? `الاشتراك مفعّل${L.name ? ' باسم ' + L.name : ''}${L.expires ? ' حتى ' + fmtDate(L.expires) : ''}.` : 'لم يُفعّل كود اشتراك بعد على هذا الجهاز. ',
      L?.token ? '' : h('a', { href: '#/subscribe' }, 'تفعيل الكود'));
  }

  const saveInstalled = (id, v) => { installed[id] = v; D().setSettings({ installed }); };

  async function get(it, st, btns) {
    st.className = 'muted'; st.textContent = 'جارٍ التنزيل…';
    btns.forEach(b => b.disabled = true);
    try {
      let file;
      if (it.id === 'pm-app') {
        const d = await api('pm-app');
        file = await D().downloadUrl(d.url, null, (p) => st.textContent = 'جارٍ التنزيل… ' + (p.total ? Math.round(100 * p.got / p.total) + '%' : Math.round(p.got / 1048576) + ' م.ب'));
        it._run = file;
      } else {
        const r = await api(it.id === 'max' ? 'max' : it.id);
        file = await D().save(r.name || `ITQAN_${it.id}.zip`, r.blob, it.id === 'revit' ? 'Revit' : '3ds Max');
        if (it.id === 'revit') {
          // فك الضغط وتجهيز ملف التثبيت
          const JSZip = await libs.jszip(), z = await JSZip.loadAsync(r.blob), files = [];
          for (const [p, f] of Object.entries(z.files)) if (!f.dir) files.push([p, await f.async('uint8array')]);
          const dir = await D().saveTree('Revit/ITQAN_Revit_Tools', files);
          it._run = dir.replace(/[\\/]+$/, '') + (navigator.platform.startsWith('Win') ? '\\install.bat' : '/install.bat');
        }
      }
      it._file = file;
      saveInstalled(it.id, it.ver(versions) || 'تم');
      st.className = 'ok-t'; st.textContent = '✓ حُفظ في: ' + file;
      toast(it.title + ': تم التنزيل. ' + it.hint, false, 7000);
    } catch (e) { st.className = 'no-t'; st.textContent = e.message; }
    paint();
  }

  function paint() {
    list.innerHTML = '';
    for (const it of ITEMS) {
      const latest = it.ver(versions), have = installed[it.id], allowed = hasTool(it.tool), avail = it.available ? it.available() : true;
      const badge = !allowed ? h('em', { class: 'dk-badge lock' }, 'يحتاج اشتراكًا') : !have ? h('em', { class: 'dk-badge' }, 'لم يُنزَّل بعد')
        : latest && newer(latest, have) ? h('em', { class: 'dk-badge up' }, 'تحديث متاح') : h('em', { class: 'dk-badge ok' }, 'لديك أحدث إصدار');
      const st = h('p', { class: 'muted dk-st' }, it._file ? '✓ حُفظ في: ' + it._file : '');
      const main = h('button', { type: 'button', class: 'btn', disabled: !allowed || !avail }, ico('download', 16), have ? 'تنزيل أحدث إصدار' : 'تنزيل');
      const btns = [main];
      main.onclick = () => get(it, st, btns);
      const extra = [];
      if (it._run) { const b = h('button', { type: 'button', class: 'btn light' }, ico('play', 16), it.id === 'pm-app' ? 'تشغيل ملف التثبيت' : 'تثبيت'); b.onclick = () => D().open(it._run).catch(e => toast(e.message, true)); extra.push(b); btns.push(b); }
      if (it._file) { const b = h('button', { type: 'button', class: 'btn ghost' }, ico('folder-open', 16), 'إظهار الملف'); b.onclick = () => D().show(it._file); extra.push(b); }
      list.append(h('div', { class: 'panel dk-item' },
        h('div', { class: 'dk-ic' }, ico(it.icon, 26)),
        h('div', { class: 'dk-body' }, h('div', { class: 'dk-head' }, h('b', {}, it.title), badge),
          h('p', { class: 'muted' }, it.desc),
          h('small', { class: 'muted' }, 'أحدث إصدار: ', h('bdi', { dir: 'ltr' }, latest || '—'), have ? ' · نزّلت: ' : '', have ? h('bdi', { dir: 'ltr' }, have) : ''),
          st, h('div', { class: 'dk-btns' }, main, ...extra, !allowed ? h('a', { class: 'btn ghost', href: '#/subscribe' }, 'الاشتراك أو تفعيل الكود') : null))));
    }
  }

  async function getAll(filter) {
    const want = ITEMS.filter(it => (!filter || filter === 'all' || it.id === filter) && hasTool(it.tool) && (!it.available || it.available()) && (filter && filter !== 'all' ? true : !installed[it.id] || newer(it.ver(versions), installed[it.id])));
    if (!want.length) { toast(getLicense()?.token ? 'كل ما اشتركت فيه محدّث بالفعل.' : 'فعّل كود اشتراكك أولًا.'); return; }
    for (const it of want) { const card = [...list.children][ITEMS.indexOf(it)]; await get(it, card.querySelector('.dk-st'), [...card.querySelectorAll('button')]); }
  }

  const chg = h('button', { type: 'button', class: 'btn ghost sm' }, 'تغيير');
  chg.onclick = async () => { const p = await D().chooseFolder(); if (p) { const s = await D().setSettings({ downloadDir: p }); folder.textContent = s.downloadDir; } };
  const openF = h('button', { type: 'button', class: 'btn ghost sm' }, ico('folder-open', 15), 'فتح');
  openF.onclick = () => D().openDownloads();
  const live = h('input', { type: 'checkbox', checked: S.liveUpdate !== false });
  live.onchange = () => D().setSettings({ liveUpdate: live.checked });
  const all = h('button', { type: 'button', class: 'btn' }, ico('refresh-cw', 16), 'تنزيل كل التحديثات المتاحة');
  all.onclick = () => getAll('all');

  root.append(status,
    h('div', { class: 'panel ps-actions' }, all, h('span', { class: 'muted' }, 'تُحفظ الملفات في: '), folder, chg, openF),
    list,
    h('div', { class: 'panel' }, h('label', { class: 'check' }, live, ' تحديث الأدوات تلقائيًا من الموقع عند الاتصال بالإنترنت (موصى به)'),
      h('p', { class: 'muted', style: { margin: '6px 0 0' } }, 'أيقونة «ITQAN Downloads» على سطح المكتب تفتح هذه الصفحة مباشرة، ومن قائمة البرنامج في شريط المهام يمكنك اختيار «تنزيل كل التحديثات الآن».')));
  await paintStatus();
  try { versions = await (await fetch('/api/plugins')).json(); } catch { }
  paint();
  const get0 = new URLSearchParams(location.hash.split('?')[1] || '').get('get');
  if (get0) getAll(get0);
  else if (getLicense()?.token && ITEMS.some(it => hasTool(it.tool) && installed[it.id] && newer(it.ver(versions), installed[it.id]))) toast('توجد تحديثات متاحة لبعض البلجنات.', false, 6000);
}

export async function renderDesktopApp(root) {
  if (D()) await centerPage(root); else websitePage(root);
}

// عند فتح البرنامج: تنبيه لطيف إذا صدرت تحديثات لما نزّله المستخدم سابقًا
export async function desktopStartup() {
  if (!D()) return;
  try {
    const S = await D().settings(), inst = S.installed || {};
    if (!Object.keys(inst).length || !getLicense()?.token) return;
    const v = await (await fetch('/api/plugins')).json();
    const ups = ITEMS.filter(it => inst[it.id] && newer(it.ver(v), inst[it.id]));
    if (ups.length) toast(`تحديثات متاحة: ${ups.map(x => x.title).join('، ')} — افتح مركز التنزيلات (Ctrl+D).`, false, 9000);
  } catch { }
}
