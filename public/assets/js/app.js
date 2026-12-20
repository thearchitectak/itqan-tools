import { COMPAT, compatText } from './compat.js';
import { h, $, $$, ico, esc, iconMarkup, safeImg, toast } from './ui.js';
import { icon } from './icons.js';
import { getCategories, getGroups, groupOf, mergeConfig, resolveTools } from './defaults.js';
import { profileCard, donationCard, socialIcons, hasDonation } from './profile.js';
import { hasTool, activate, refresh, getLicense, clearLicense } from './license.js';

export let CONFIG = mergeConfig({});
let TOOLS = [];

async function loadConfig() {
  try {
    const r = await fetch('/api/config', { cache: 'no-store' });
    if (r.ok) CONFIG = mergeConfig(await r.json());
  } catch { /* يعمل الموقع بالإعدادات الافتراضية إن تعذّر الاتصال */ }
  TOOLS = resolveTools(CONFIG);
  window.__ITQAN_CFG = CONFIG;
}

const FONTS = { 'Tajawal': 'Tajawal:wght@400;500;700;800;900', 'Almarai': 'Almarai:wght@400;700;800', 'IBM Plex Sans Arabic': 'IBM+Plex+Sans+Arabic:wght@400;500;600;700', 'Readex Pro': 'Readex+Pro:wght@400;500;600;700', 'Noto Kufi Arabic': 'Noto+Kufi+Arabic:wght@400;500;700;800', 'El Messiri': 'El+Messiri:wght@400;500;600;700' };
function applyTheme() {
  const t = CONFIG.theme || {}, s = CONFIG.site, r = document.documentElement;
  const set = (k, v) => { if (v) r.style.setProperty(k, v); };
  set('--primary', s.primaryColor || '#0f766e');
  r.style.setProperty('--primary-600', `color-mix(in srgb, ${s.primaryColor} 85%, #000)`);
  r.style.setProperty('--primary-50', `color-mix(in srgb, ${s.primaryColor} 8%, var(--card))`);
  set('--accent', s.accentColor || '#f59e0b');
  r.dataset.dark = t.dark || 'off';
  if (t.dark !== 'on') { set('--bg', t.bg); set('--card', t.card); set('--ink', t.ink); set('--header-bg', t.headerBg); }
  set('--footer-bg', t.footerBg); set('--footer-ink', t.footerInk);
  if (Number.isFinite(+t.radius)) r.style.setProperty('--radius', (+t.radius) + 'px');
  const fam = t.font && t.font !== 'Cairo' ? t.font : '';
  document.getElementById('itq-font')?.remove();
  if (fam && FONTS[fam]) document.head.append(h('link', { id: 'itq-font', rel: 'stylesheet', href: `https://fonts.googleapis.com/css2?family=${FONTS[fam]}&display=swap` }));
  r.style.setProperty('--font', fam === 'system' ? 'system-ui, -apple-system, "Segoe UI", Tahoma, sans-serif' : `"${fam || 'Cairo'}", 'Cairo', system-ui, Tahoma, sans-serif`);
  let css = document.getElementById('itq-css'); if (!css) { css = h('style', { id: 'itq-css' }); document.head.append(css); }
  css.textContent = String(t.customCss || '').replace(/<\/style/gi, '');
  const fav = safeImg(t.favicon); if (fav) { const l = document.querySelector('link[rel=icon]'); if (l) { l.href = fav; l.removeAttribute('type'); } }
}

function applyBranding() {
  const s = CONFIG.site, t = CONFIG.theme || {};
  applyTheme();
  $('#brand-name').textContent = s.name;
  $('#brand-owner').textContent = s.owner || '';
  const logo = $('#brand-logo'), li = safeImg(t.logoImage);
  logo.classList.toggle('img', !!li);
  logo.innerHTML = li ? `<img src="${esc(li)}" alt="">` : iconMarkup(t.logoIcon || 'layers', t.logoIconSvg, 20);
  $('#f-name').textContent = s.name;
  $('#f-about').textContent = s.about || '';
  const fs = CONFIG.profile?.enabled !== false ? socialIcons(CONFIG.profile?.links, 18) : null;
  $('#f-social').innerHTML = ''; if (fs) $('#f-social').append(fs);
  const fl = $('#f-links'); fl.innerHTML = '';
  (CONFIG.footer?.links || []).filter(l => l.label && l.href).forEach((l, i) => { if (i) fl.append(' · '); fl.append(h('a', { href: l.href, target: /^https?:/.test(l.href) ? '_blank' : null, rel: /^https?:/.test(l.href) ? 'noopener' : null }, l.label)); });
  $('#f-copy').innerHTML = `© ${new Date().getFullYear()} ${esc(s.name)} — ${esc(s.footer || '')}${s.owner ? ' · ' + esc(s.owner) : ''}${s.contactEmail ? ` · <a href="mailto:${esc(s.contactEmail)}">${esc(s.contactEmail)}</a>` : ''}`;
  const an = $('#announce');
  if (s.announcement) { an.textContent = s.announcement; an.classList.remove('hidden'); } else an.classList.add('hidden');
  const nav = $('#nav'); nav.innerHTML = '';
  let links = [];
  if (CONFIG.nav?.mode === 'custom' && CONFIG.nav.items?.length) links = CONFIG.nav.items.filter(x => x.label && x.href && x.enabled !== false).map(x => [x.href, x.label, x.newTab]);
  else {
    links = [['#/', 'الرئيسية']];
    for (const g of GROUPS_NOW()) if (g.id !== 'more' && TOOLS.some(t => t.enabled && groupOf(t.category, GROUPS_NOW()) === g.id)) links.push([`#/?g=${g.id}`, g.title]);
  }
  if (subsOn() && CONFIG.subs.navLink !== false && !links.some(l => l[0] === '#/subscribe')) links.push(['#/subscribe', CONFIG.subs.title || 'الأدوات الاحترافية']);
  if (CONFIG.nav?.showSupport !== false && hasDonation(CONFIG) && !links.some(l => l[0] === '#/support')) links.push(['#/support', 'ادعم المنصة']);
  for (const [href, t, nt] of links) nav.append(h('a', { href, target: nt || /^https?:/.test(href) ? '_blank' : null, rel: nt || /^https?:/.test(href) ? 'noopener' : null }, t));
}
const GROUPS_NOW = () => getGroups(CONFIG);
const ENG = ['loads', 'col-layout', 'col-design', 'footings', 'rebar', 'concrete', 'excavation', 'sizing', 'pipes', 'boq', 'build-cost', 'stairs', 'ramp-slope', 'openings', 'scale', 'units', 'coord-area', 'utm', 'leveling', 'pdf-compare', 'pdf-measure'];
const isOn = (id) => TOOLS.find(t => t.id === id)?.enabled;

function setTitle(t) { document.title = t ? `${t} — ${CONFIG.site.name}` : `${CONFIG.site.name} — ${CONFIG.site.tagline}`; }

function toolCard(t) {
  const href = t.builtin ? `#/tool/${t.id}` : (t.type === 'link' ? t.url : `#/s/${t.serviceId}`);
  return h('a', { class: 'tool-card', href, target: !t.builtin && t.type === 'link' ? '_blank' : null, rel: !t.builtin && t.type === 'link' ? 'noopener' : null },
    t.badge ? h('span', { class: 'badge' }, t.badge) : null,
    t.paid ? h('span', { class: 'pro-badge' + (hasTool(t.id) ? ' on' : ''), title: hasTool(t.id) ? 'مفعّلة باشتراكك' : 'تعمل بكود اشتراك', html: icon(hasTool(t.id) ? 'badge-check' : 'lock', 13) }, hasTool(t.id) ? ' مفعّلة' : ' احترافية') : null,
    safeImg(t.image) ? h('span', { class: 'ic img' }, h('img', { src: safeImg(t.image), alt: '' })) : h('span', { class: 'ic', style: { background: t.color }, html: iconMarkup(t.icon, t.iconSvg, 26) }),
    h('h3', {}, t.title), h('p', {}, t.desc), COMPAT[t.id] ? h('small', { class: 'compat-chip', title: 'الإصدارات المدعومة' }, '✓ ', h('bdi', { dir: 'ltr' }, compatText(t.id))) : null);
}

const countLabel = n => (n === 1 ? 'أداة واحدة' : n === 2 ? 'أداتان' : `${n} ${n <= 10 ? 'أدوات' : 'أداة'}`);
const OPEN_KEY = 'itq-open-groups';
const readOpen = () => { try { return new Set(JSON.parse(localStorage.getItem(OPEN_KEY) || '[]')); } catch { return new Set(); } };
const writeOpen = (set) => { try { localStorage.setItem(OPEN_KEY, JSON.stringify([...set])); } catch { /* لا حفظ */ } };

function renderHome(params) {
  setTitle('');
  const app = $('#app'); app.innerHTML = '';
  const s = CONFIG.site;
  const visible = TOOLS.filter(t => t.enabled);
  // المجموعة المطلوبة من الرابط: ?g=eng أو ?c=civil (الروابط القديمة)
  let want = params.get('g');
  const G = GROUPS_NOW(), CATS = getCategories(CONFIG), H = CONFIG.home || {};
  if (!want && params.get('c')) want = groupOf(params.get('c'), G);
  let fresh = false; try { fresh = localStorage.getItem(OPEN_KEY) === null; } catch { }
  const open = readOpen();
  if (fresh && H.groupsDefault === 'open') G.forEach(g => open.add(g.id));
  if (fresh && H.groupsDefault === 'first' && G[0]) open.add(G[0].id);
  if (want) open.add(want);

  const search = h('input', { class: 'search', type: 'search', placeholder: H.searchPlaceholder || 'ابحث عن أي أداة…', 'aria-label': 'البحث عن أداة' });
  const jump = h('div', { class: 'group-jump' });
  const list = h('div', { class: 'groups' });
  const groupEls = {};

  const draw = () => {
    const q = search.value.trim();
    const match = t => !q || (t.title + ' ' + t.desc).includes(q);
    list.innerHTML = ''; jump.innerHTML = '';
    let any = false;
    for (const g of G) {
      const tools = visible.filter(t => groupOf(t.category, G) === g.id);
      const shown = tools.filter(match);
      if (!shown.length) continue;
      any = true;
      // أقسام المجموعة بترتيبها، ثم أي قسم غير معروف
      const cats = [...g.cats, ...new Set(shown.map(t => t.category).filter(c => !g.cats.includes(c)))];
      const body = h('div', { class: 'group-body' });
      for (const cid of cats) {
        const ct = shown.filter(t => t.category === cid);
        if (!ct.length) continue;
        const title = CATS.find(c => c.id === cid)?.title || 'أدوات أخرى';
        body.append(h('div', { class: 'sub' }, h('h3', { class: 'sub-title' }, title, h('span', {}, ` (${ct.length})`)), h('div', { class: 'grid' }, ct.map(toolCard))));
      }
      const det = h('details', { class: 'group', id: 'g-' + g.id, style: `--g:${g.color}` },
        h('summary', {},
          safeImg(g.image) ? h('span', { class: 'g-ic img' }, h('img', { src: safeImg(g.image), alt: '' })) : h('span', { class: 'g-ic', html: iconMarkup(g.icon, g.iconSvg, 26) }),
          h('span', { class: 'g-text' }, h('strong', {}, g.title), h('small', {}, g.desc)),
          h('span', { class: 'g-count' }, countLabel(shown.length)),
          h('span', { class: 'g-chev', html: icon('chevron-down', 22) })),
        body);
      det.open = !!q || open.has(g.id);
      det.addEventListener('toggle', () => { if (q) return; det.open ? open.add(g.id) : open.delete(g.id); writeOpen(open); });
      groupEls[g.id] = det;
      list.append(det);
      const chip = h('button', { type: 'button', style: `--g:${g.color}`, html: iconMarkup(g.icon, g.iconSvg, 16) + ' ' + esc(g.title) });
      chip.onclick = () => { det.open = true; det.scrollIntoView({ behavior: 'smooth', block: 'start' }); };
      jump.append(chip);
    }
    if (!any) list.append(h('p', { class: 'muted center' }, 'لا توجد أدوات مطابقة.'));
    const ctrl = h('div', { class: 'group-ctrl' });
    const all = (v) => { Object.values(groupEls).forEach(d => { d.open = v; }); };
    ctrl.append(h('button', { type: 'button', onclick: () => all(true) }, 'فتح الكل'), h('button', { type: 'button', onclick: () => all(false) }, 'طي الكل'));
    if (any && !q && H.showGroupControls !== false) list.prepend(ctrl);
  };
  search.oninput = draw;
  app.append(h('div', { class: 'container' },
    h('section', { class: 'hero' },
      h('h1', {}, H.heroTitle || s.name), h('p', {}, H.heroText || s.tagline),
      (H.badges || []).length ? h('div', { class: 'badges' }, H.badges.filter(x => x.text).map(x => h('span', { class: 'pill', html: iconMarkup(x.icon || 'check', x.iconSvg, 16) + ' ' + esc(x.text) }))) : null),
    H.showSearch === false ? null : search, H.showJump === false ? null : jump, list));
  const pc = H.showProfile === false ? null : profileCard(CONFIG), dc = H.showDonation === false ? null : donationCard(CONFIG);
  if (pc || dc) app.firstChild.append(h('section', { class: 'about-row' + (pc && dc ? '' : ' single') }, pc, dc));
  draw();
  if (want && groupEls[want]) setTimeout(() => groupEls[want].scrollIntoView({ behavior: 'smooth', block: 'start' }), 60);
}

function renderText(title, text) {
  setTitle(title);
  $('#app').innerHTML = '';
  $('#app').append(h('div', { class: 'container tool-page' }, h('div', { class: 'panel', style: { maxWidth: '820px', margin: '0 auto' } }, h('h1', { style: { marginTop: 0 } }, title), ...String(text || '').split(/\n+/).map(p => h('p', {}, p)))));
}

function renderService(id) {
  const s = CONFIG.customServices.find(x => x.id === id && x.enabled !== false);
  if (!s) return renderNotFound();
  setTitle(s.title);
  const app = $('#app'); app.innerHTML = '';
  const page = h('div', { class: 'container tool-page' }, h('div', { class: 'tool-head' }, h('span', { class: 'ic', style: { background: s.color || '#495057' }, html: icon(s.icon || 'zap', 32) }), h('h1', {}, s.title), h('p', {}, s.desc || '')));
  if (s.type === 'link') page.append(h('div', { class: 'center' }, h('a', { class: 'btn', href: s.url, target: '_blank', rel: 'noopener' }, 'فتح الخدمة')));
  else {
    // محتوى HTML يضيفه المالك، يعمل داخل إطار معزول عن الموقع
    const f = h('iframe', { class: 'service-frame', sandbox: 'allow-scripts allow-forms allow-downloads allow-popups allow-modals' });
    f.srcdoc = s.html || '<p>لا يوجد محتوى.</p>';
    page.append(f);
  }
  app.append(page);
}

function renderSupport() {
  const dc = donationCard(CONFIG, { open: true });
  if (!dc) return renderNotFound();
  setTitle(CONFIG.donation.title);
  $('#app').innerHTML = '';
  $('#app').append(h('div', { class: 'container tool-page', style: { maxWidth: '760px' } }, dc, profileCard(CONFIG)));
}

function renderNotFound() {
  setTitle('الصفحة غير موجودة');
  $('#app').innerHTML = '';
  $('#app').append(h('div', { class: 'container tool-page center' }, h('h1', {}, 'الصفحة غير موجودة'), h('p', {}, h('a', { href: '#/' }, 'العودة إلى الصفحة الرئيسية'))));
}

export function toolShell(t) {
  setTitle(t.title);
  const app = $('#app'); app.innerHTML = '';
  const body = h('div', { class: 'tool-body' });
  const page = h('div', { class: 'container tool-page', style: { '--tool-color': t.color } },
    h('div', { class: 'tool-head' }, h('span', { class: 'ic', style: { background: t.color }, html: iconMarkup(t.icon, t.iconSvg, 34) }), h('h1', {}, t.title), h('p', {}, t.desc),
      COMPAT[t.id] ? h('p', { class: 'compat-line' }, h('b', {}, 'يعمل على: '), h('bdi', { dir: 'ltr' }, compatText(t.id)), COMPAT[t.id].extra ? ' — ' + COMPAT[t.id].extra : '') : null),
    body);
  page.style.setProperty('--tool-color', t.color);
  app.append(page);
  return body;
}

async function renderTool(id) {
  const t = TOOLS.find(x => x.id === id && x.builtin);
  if (!t || !t.enabled) return renderNotFound();
  window.__itqTool = id;
  const body = toolShell(t);
  if (t.paid && !hasTool(id)) return renderLocked(t, body);
  body.append(h('p', { class: 'center muted' }, 'جارٍ تجهيز الأداة…'));
  try {
    if (id === 'qr' || id === 'barcode') { const m = await import('./codes.js'); body.innerHTML = ''; (id === 'qr' ? m.renderQR : m.renderBarcode)(body, t); }
    else if (ENG.includes(id)) { const m = await import('./eng/index.js'); body.innerHTML = ''; await m.renderEngTool(id, body); }
    else if (['mat-studio', 'lighting', 'tex-maps'].includes(id)) {
      const file = { 'mat-studio': ['materials', 'renderMaterials'], lighting: ['lighting', 'renderLighting'], 'tex-maps': ['texmaps', 'renderTexMaps'] }[id];
      const m = await import(`./render/${file[0]}.js`); body.innerHTML = ''; m[file[1]](body);
    }
    else if (id === 'max-plugins' || id === 'plugin-maker' || id === 'project-manager') { const m = await import('./render/plugins.js'); body.innerHTML = ''; ({ 'max-plugins': m.renderMaxPlugins, 'plugin-maker': m.renderPluginMaker, 'project-manager': m.renderProjectManager })[id](body); }
    else if (id === 'revit-tools') { const m = await import('./render/revit.js'); body.innerHTML = ''; m.renderRevitTools(body); }
    else if (['ps-patterns', 'ps-brushes', 'ps-styles'].includes(id)) { const m = await import('./render/photoshop.js'); body.innerHTML = ''; ({ 'ps-patterns': m.renderPatterns, 'ps-brushes': m.renderBrushes, 'ps-styles': m.renderStyles })[id](body); }
    else if (id === 'desktop-app') { const m = await import('./render/desktop.js'); body.innerHTML = ''; await m.renderDesktopApp(body); }
    else if (id === 'ps-library') { const m = await import('./render/pslibrary.js'); body.innerHTML = ''; m.renderPsLibrary(body); }
    else if (id === 'font-maker') { const m = await import('./fontmaker/ui.js'); body.innerHTML = ''; await m.renderFontMaker(body); }
    else if (id === 'viz') { const m = await import('./vz/studio.js'); body.innerHTML = ''; await m.renderViz(body); }
    else if (id === 'remove-watermark') { const m = await import('./pdfclean/ui.js'); body.innerHTML = ''; m.renderWatermark(body); }
    else if (id === 'building-study') { const m = await import('./study/study.js'); body.innerHTML = ''; await m.renderStudy(body); }
    else if (id === 'panorama') { const m = await import('./pano/pano.js'); body.innerHTML = ''; await m.renderPanorama(body); }
    else if (id === 'massing') { const m = await import('./massing/massing.js'); body.innerHTML = ''; await m.renderMassing(body); }
    else if (id === 'typing') { const m = await import('./typing/typing.js'); body.innerHTML = ''; m.renderTyping(body); }
    else if (id === 'omr') { const m = await import('./omr/omr.js'); body.innerHTML = ''; m.renderOmr(body, t); }
    else if (id === 'whatsapp') { const m = await import('./whatsapp/whatsapp.js'); body.innerHTML = ''; m.renderWhatsApp(body); }
    else if (id === 'feasibility') { const m = await import('./feasibility.js'); body.innerHTML = ''; m.renderFeasibility(body, t, CONFIG); }
    else { const m = await import('./pdf-tools.js'); body.innerHTML = ''; m.renderPdfTool(id, body, t); }
  } catch (e) { console.error(e); body.innerHTML = ''; body.append(h('div', { class: 'note err' }, 'تعذّر تحميل الأداة: ' + e.message)); }
}

/* ---------- الاشتراكات والأدوات المدفوعة ---------- */
const subsOn = () => CONFIG.subs?.enabled !== false && TOOLS.some(t => t.enabled && t.paid);
const waLink = (text) => `https://wa.me/${String(CONFIG.subs?.whatsapp || '').replace(/\D/g, '')}?text=${encodeURIComponent(text)}`;
function subsMessage(toolTitles, name = '', duration = '') {
  const list = toolTitles.length > 1 ? toolTitles.map(t => '- ' + t).join('\n') : (toolTitles[0] || '');
  return String(CONFIG.subs?.message || '').replace('{tools}', toolTitles.length > 1 ? '\n' + list : list).replace('{name}', name).replace('{duration}', duration).replace(/\\n/g, '\n');
}
const fmtDate = (iso) => new Date(iso).toLocaleDateString('ar-SA-u-nu-latn-ca-gregory', { year: 'numeric', month: 'long', day: 'numeric' });

function codeBox(onDone) {
  const inp = h('input', { class: 'input code-input', dir: 'ltr', placeholder: 'ITQ-XXXX-XXXX-XXXX', autocomplete: 'off', spellcheck: 'false' });
  const btn = h('button', { class: 'btn', type: 'button' }, h('span', { html: icon('key-round', 18) }), 'تفعيل الكود');
  const msg = h('p', { class: 'muted', role: 'status' });
  const go = async () => {
    if (!inp.value.trim()) { inp.focus(); return; }
    btn.disabled = true; msg.className = 'muted'; msg.textContent = 'جارٍ التحقق من الكود…';
    try { const l = await activate(inp.value); msg.className = 'ok-t'; msg.textContent = 'تم تفعيل الكود بنجاح.'; onDone?.(l); }
    catch (e) { msg.className = 'no-t'; msg.textContent = e.message; }
    btn.disabled = false;
  };
  btn.onclick = go; inp.onkeydown = (e) => { if (e.key === 'Enter') go(); };
  return h('div', { class: 'code-box' }, h('div', { class: 'code-row' }, inp, btn), msg);
}

function renderLocked(t, body) {
  const S = CONFIG.subs || {};
  const wa = h('a', { class: 'btn wa', href: waLink(subsMessage([t.title])), target: '_blank', rel: 'noopener' }, h('span', { html: icon('message-circle', 18) }), 'اطلب كود التفعيل عبر واتساب');
  body.append(h('div', { class: 'panel lock-panel' },
    h('div', { class: 'lock-ic', html: icon('lock', 34) }),
    h('h2', {}, 'أداة احترافية'),
    h('p', {}, S.lockText || ''),
    codeBox((l) => { if (hasTool(t.id)) renderTool(t.id); else toast2(body, 'الكود مفعّل، لكنه لا يشمل هذه الأداة. تواصل معنا لإضافتها إلى اشتراكك.'); }),
    h('div', { class: 'lock-actions' }, wa, h('a', { class: 'btn light', href: `#/subscribe?tool=${t.id}` }, 'عرض كل الأدوات الاحترافية'))));
}
const toast2 = (el, m) => el.querySelector('.code-box p')?.replaceChildren(document.createTextNode(m));

function renderSubscribe(params) {
  const S = CONFIG.subs || {};
  setTitle(S.title || 'الأدوات الاحترافية');
  const app = $('#app'); app.innerHTML = '';
  const paid = TOOLS.filter(t => t.enabled && t.paid);
  const pre = params.get('tool');
  const chosen = new Set(paid.filter(t => t.id === pre).map(t => t.id));
  const lic = getLicense();
  const name = h('input', { class: 'input', placeholder: 'اسمك الكامل' });
  const dur = h('select', { class: 'input' }, (S.durations || []).map(d => h('option', { value: d }, d)));
  const wa = h('a', { class: 'btn wa', target: '_blank', rel: 'noopener' }, h('span', { html: icon('message-circle', 18) }), 'اطلب الاشتراك عبر واتساب');
  const hint = h('p', { class: 'muted' });
  const sync = () => {
    const titles = paid.filter(t => chosen.has(t.id)).map(t => t.title);
    wa.href = waLink(subsMessage(titles, name.value.trim(), dur.value));
    wa.classList.toggle('disabled', !titles.length);
    hint.textContent = titles.length ? `اخترت ${titles.length === 1 ? 'أداة واحدة' : titles.length === 2 ? 'أداتين' : titles.length + (titles.length <= 10 ? ' أدوات' : ' أداة')}. ستُفتح محادثة واتساب برسالة جاهزة تحمل اختيارك.` : 'اختر أداة واحدة على الأقل.';
  };
  wa.onclick = (e) => { if (wa.classList.contains('disabled')) e.preventDefault(); };
  name.oninput = sync; dur.onchange = sync;
  const grid = h('div', { class: 'sub-grid' }, paid.map(t => {
    const owned = hasTool(t.id);
    const cb = h('input', { type: 'checkbox', checked: chosen.has(t.id) });
    cb.onchange = () => { cb.checked ? chosen.add(t.id) : chosen.delete(t.id); card.classList.toggle('on', cb.checked); sync(); };
    const card = h('label', { class: 'sub-card' + (chosen.has(t.id) ? ' on' : '') }, cb,
      h('span', { class: 'ic', style: { background: t.color }, html: iconMarkup(t.icon, t.iconSvg, 24) }),
      h('span', { class: 'sub-t' }, h('b', {}, t.title), h('small', {}, t.desc)),
      owned ? h('a', { class: 'pro-badge on', href: `#/tool/${t.id}` }, 'مفعّلة — افتحها') : null);
    return card;
  }));
  let status = null;
  if (lic?.token) {
    const titles = (lic.tools || []).includes('*') ? ['جميع الأدوات الاحترافية'] : paid.filter(t => (lic.tools || []).includes(t.id)).map(t => t.title);
    const expired = lic.expires && Date.parse(lic.expires) < Date.now();
    const upd = h('button', { class: 'btn light sm', type: 'button' }, 'تحديث الحالة');
    upd.onclick = async () => { upd.disabled = true; await refresh(true); renderSubscribe(params); };
    const out = h('button', { class: 'btn light sm', type: 'button' }, 'إزالة الكود من هذا الجهاز');
    out.onclick = () => { if (confirm('هل تريد إزالة كود الاشتراك من هذا الجهاز؟ يمكنك إدخاله مجددًا لاحقًا.')) { clearLicense(); renderSubscribe(params); } };
    status = h('div', { class: 'panel sub-status' + (expired ? ' bad' : '') },
      h('h3', {}, expired ? 'انتهى اشتراكك' : 'اشتراكك مفعّل' + (lic.name ? ` — ${lic.name}` : '')),
      h('p', {}, 'الأدوات المشمولة: ', titles.join('، ') || '—'),
      h('p', {}, lic.expires ? `${expired ? 'انتهى في' : 'صالح حتى'}: ${fmtDate(lic.expires)}` : 'دون تاريخ انتهاء'),
      h('p', { class: 'muted', dir: 'ltr', style: { textAlign: 'right' } }, lic.code || ''),
      h('div', { class: 'lock-actions' }, upd, out));
  }
  app.append(h('div', { class: 'container tool-page', style: { maxWidth: '980px' } },
    h('div', { class: 'tool-head' }, h('span', { class: 'ic', style: { background: CONFIG.site.primaryColor }, html: icon('crown', 34) }), h('h1', {}, S.title || 'الأدوات الاحترافية'), h('p', {}, S.intro || '')),
    status,
    paid.length ? h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, '١) اختر الأدوات'), grid,
      h('h3', {}, '٢) بياناتك'), h('div', { class: 'opts' }, h('label', { class: 'field' }, h('span', {}, 'الاسم'), name), h('label', { class: 'field' }, h('span', {}, 'مدة الاشتراك'), dur)),
      h('div', { class: 'lock-actions' }, wa), hint) : h('div', { class: 'panel center muted' }, 'لا توجد أدوات احترافية متاحة حاليًا.'),
    h('div', { class: 'panel' }, h('h3', { style: { marginTop: 0 } }, 'لديك كود اشتراك؟'), h('p', { class: 'muted' }, 'أدخل الكود الذي وصلك لتفعيل أدواتك على هذا الجهاز.'), codeBox(() => renderSubscribe(params)))));
  sync();
}

/* ---------- إحصاء الزيارات (مجهول الهوية) ---------- */
let firstView = true;
function trackView(parts) {
  try {
    if (localStorage.getItem('itq-admin') === '1') { window.__itqNoTrack = true; return; }
    const p = !parts.length ? 'home' : parts[0] === 'tool' ? 'tool:' + parts[1] : parts[0] === 's' ? 's:' + parts[1] : 'page:' + parts[0];
    const body = { e: 'view', p };
    if (firstView) {
      firstView = false;
      let r = ''; try { const u = new URL(document.referrer); if (u.host !== location.host) r = u.hostname.replace(/^www\./, ''); } catch { }
      if (/(^|\.)google\./.test(r)) r = 'google'; else if (/(^|\.)bing\./.test(r)) r = 'bing'; else if (/facebook|fb\.|messenger/.test(r)) r = 'facebook';
      else if (/instagram/.test(r)) r = 'instagram'; else if (/whatsapp|wa\.me/.test(r)) r = 'whatsapp'; else if (/t\.co$|twitter|x\.com/.test(r)) r = 'x';
      else if (/youtube|youtu\.be/.test(r)) r = 'youtube'; else if (/linkedin|lnkd/.test(r)) r = 'linkedin'; else if (/tiktok/.test(r)) r = 'tiktok'; else if (/telegram|t\.me/.test(r)) r = 'telegram';
      if (r) body.r = r;
    }
    navigator.sendBeacon('/api/track', JSON.stringify(body));
  } catch { }
}

function route() {
  const hash = location.hash.replace(/^#/, '') || '/';
  const [path, qs] = hash.split('?');
  const params = new URLSearchParams(qs || '');
  const parts = path.split('/').filter(Boolean);
  $$('#nav a').forEach(a => a.classList.toggle('active', a.getAttribute('href') === '#' + hash));
  window.scrollTo(0, 0);
  window.__itqTool = '';
  trackView(parts);
  if (!parts.length) return renderHome(params);
  if (parts[0] === 'subscribe') return renderSubscribe(params);
  if (parts[0] === 'tool' && parts[1]) return renderTool(parts[1]);
  if (parts[0] === 's' && parts[1]) return renderService(parts[1]);
  if (parts[0] === 'about') return renderText('عن المنصة', CONFIG.site.about);
  if (parts[0] === 'support') return renderSupport();
  if (parts[0] === 'privacy') return renderText('الخصوصية', CONFIG.site.privacy);
  renderNotFound();
}

await loadConfig();
applyBranding();
window.addEventListener('hashchange', route);
// زر «تحديث» بجانب أي رسالة تتعلق بانقطاع الاتصال، وإعادة تحميل الأداة تلقائيًا عند عودة الإنترنت
const NET_RX = /الاتصال|الإنترنت|إنترنت|تعذّر الوصول|تعذر الوصول|Failed to fetch|NetworkError|offline/i;
const ERR_RX = /تعذّر|تعذر|لا يوجد اتصال|انقطع|فشل|Failed to fetch|NetworkError/i;
function netRetry() {
  const b = document.createElement('button'); b.type = 'button'; b.className = 'btn ghost sm net-retry'; b.title = 'أعد المحاولة بعد عودة الاتصال';
  b.innerHTML = icon('refresh-cw', 15) + 'تحديث';
  b.onclick = (e) => { e.preventDefault(); e.stopPropagation(); b.closest('.toast')?.remove(); route(); };
  return b;
}
function scanNet(root) {
  const els = [root, ...(root.querySelectorAll ? root.querySelectorAll('p,div,small,span,li,b') : [])];
  for (const el of els) {
    if (el.nodeType !== 1 || el.dataset?.netRetry || el.closest('.net-retry,textarea,input,select,[contenteditable]')) continue;
    const t = el.textContent || '';
    if (t.length > 320 || !NET_RX.test(t) || !ERR_RX.test(t)) continue;
    if ([...el.children].some(c => NET_RX.test(c.textContent) && ERR_RX.test(c.textContent))) continue;
    if (el.closest('[data-net-retry]')) continue;
    el.dataset.netRetry = '1'; el.append(' ', netRetry());
  }
}
new MutationObserver((ms) => { for (const m of ms) for (const n of m.addedNodes) if (n.nodeType === 1) scanNet(n); else if (n.nodeType === 3 && n.parentElement) scanNet(n.parentElement); }).observe(document.body, { childList: true, subtree: true });
window.addEventListener('online', () => { if (document.querySelector('.net-retry')) { toast('عاد الاتصال بالإنترنت — جارٍ تحديث الأداة…'); route(); } });
if (window.itqDesktop) {
  document.documentElement.classList.add('is-desktop');
  import('./render/desktop.js').then(m => m.desktopStartup()).catch(() => { });
  // برنامج سطح المكتب: زر تحديث ظاهر في الشريط العلوي، و F5 لإعادة التحميل وجلب آخر نسخة من الأدوات
  const reload = () => { toast('جارٍ تحديث الأدوات…'); setTimeout(() => location.reload(), 150); };
  const bar = document.getElementById('nav') || document.querySelector('.site-header .container');
  if (bar && !document.querySelector('.dk-reload')) {
    const b = document.createElement('button'); b.type = 'button'; b.className = 'dk-reload'; b.title = 'تحديث (F5)'; b.setAttribute('aria-label', 'تحديث');
    b.innerHTML = icon('refresh-cw', 18) + '<span>تحديث</span>'; b.onclick = reload; bar.append(b);
  }
  window.addEventListener('keydown', (e) => { if (e.key === 'F5' || ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'r')) { e.preventDefault(); reload(); } });
}
route();
// تجديد رمز الاشتراك في الخلفية؛ إن أُوقف الكود تُقفل الأدوات عند التنقل التالي
refresh().catch(() => { });
