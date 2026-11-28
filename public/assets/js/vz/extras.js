// أدوات إضافية في استوديو Viz:
// 1) استخراج خامة PBR من جزء في الصورة المولدة (تسطيح بالذكاء الاصطناعي + خرائط + ملفات Corona و V-Ray لماكس)
// 2) تفكيك الصورة إلى طبقات PSD (سماء، مبنى، نباتات، أشخاص، سيارات، أرضيات، مياه) لـ Photoshop
// 3) لوحة عرض جاهزة للطباعة (A3 / A1) من صور المشروع، بصيغة PNG و PDF
import { h, ico, toast, download, libs } from '../ui.js';
import { BW } from '../render/photoshop.js';

const loadBmp = (b) => createImageBitmap(b);
const canvasOf = (w, hh) => { const c = document.createElement('canvas'); c.width = w; c.height = hh; return c; };
const toBlob = (c, type = 'image/png', q) => new Promise(r => c.toBlob(r, type, q));

/* =============================================================== 1) خامة PBR */
export const MAT_CATS = [['wood', 'خشب'], ['floor_wood', 'أرضية خشب'], ['marble', 'رخام'], ['stone', 'حجر'], ['tiles', 'بلاط'], ['brick', 'طوب'], ['concrete', 'خرسانة'], ['plaster', 'لياسة ودهان'], ['fabric', 'قماش'], ['leather', 'جلد'], ['metal', 'معدن'], ['other', 'أخرى']];
const FLATTEN = (desc) => `Create a seamless, tileable, flat orthographic texture (top-down, perfectly square) of the exact material shown in this crop${desc ? ' (' + desc + ')' : ''}. Even diffuse lighting with no shadows, no reflections, no highlights, no perspective, no vignette, no objects, no edges or borders. Preserve the real color, pattern scale, grain, veins and texture detail of the material. It must tile without visible seams. Photographic quality, 4K-like detail.`;

// يعرض نافذة لتحديد جزء من الصورة، ثم ينتج ملف ZIP بالخامة لماكس
export async function extractMaterialDialog({ blob, modal, runImage, models, defaultModel }) {
  const bmp = await loadBmp(blob), k = Math.min(1, 1000 / Math.max(bmp.width, bmp.height));
  const view = canvasOf(Math.round(bmp.width * k), Math.round(bmp.height * k)); view.className = 'vs-maskc';
  const vx = view.getContext('2d');
  let rect = { x: view.width * 0.35, y: view.height * 0.55, w: view.width * 0.25, h: view.width * 0.25 }, drag = null;
  const paint = () => { vx.drawImage(bmp, 0, 0, view.width, view.height); vx.fillStyle = 'rgba(0,0,0,.45)'; vx.fillRect(0, 0, view.width, view.height); vx.drawImage(bmp, rect.x / k, rect.y / k, rect.w / k, rect.h / k, rect.x, rect.y, rect.w, rect.h); vx.strokeStyle = '#22d3ee'; vx.lineWidth = 3; vx.strokeRect(rect.x, rect.y, rect.w, rect.h); };
  const pt = (e) => { const r = view.getBoundingClientRect(); return [(e.clientX - r.left) * view.width / r.width, (e.clientY - r.top) * view.height / r.height]; };
  view.onpointerdown = (e) => { const [x, y] = pt(e); drag = [x, y]; view.setPointerCapture(e.pointerId); };
  view.onpointermove = (e) => { if (!drag) return; const [x, y] = pt(e); const s = Math.max(Math.abs(x - drag[0]), Math.abs(y - drag[1])); rect = { x: Math.min(x, drag[0]) | 0, y: Math.min(y, drag[1]) | 0, w: Math.max(16, s), h: Math.max(16, s) }; paint(); };
  view.onpointerup = () => { drag = null; };
  const name = h('input', { class: 'input', placeholder: 'اسم الخامة (مثل: رخام الأرضية)', value: '' });
  const cat = h('select', { class: 'input' }, ...MAT_CATS.map(([v, t]) => h('option', { value: v }, t)));
  const finish = h('select', { class: 'input' }, h('option', { value: 'matte' }, 'مطفي'), h('option', { value: 'satin' }, 'نصف لامع'), h('option', { value: 'glossy' }, 'لامع'));
  const useAI = h('input', { type: 'checkbox', checked: true });
  const modelSel = h('select', { class: 'input' }, ...models.map(m => h('option', { value: m.id, selected: m.id === defaultModel }, m.name)));
  const size = h('select', { class: 'input' }, h('option', { value: 1024 }, '1K'), h('option', { value: 2048, selected: true }, '2K'), h('option', { value: 4096 }, '4K'));
  const go = h('button', { type: 'button', class: 'btn' }, ico('download', 16), 'إنشاء الخامة وتنزيلها لماكس');
  const st = h('p', { class: 'muted', style: { margin: 0 } });
  const dlg = modal('استخراج خامة PBR من الصورة', h('div', {},
    h('p', { class: 'muted' }, 'اسحب على الصورة لتحديد مربع داخل السطح المطلوب فقط (أرضية، جدار، قماش…) دون حواف أو ظلال قوية.'), view,
    h('div', { class: 'vs-2', style: { marginTop: '10px' } }, h('label', { class: 'field' }, h('span', {}, 'الاسم'), name), h('label', { class: 'field' }, h('span', {}, 'النوع'), cat)),
    h('div', { class: 'vs-2' }, h('label', { class: 'field' }, h('span', {}, 'اللمعة'), finish), h('label', { class: 'field' }, h('span', {}, 'دقة الخرائط'), size)),
    h('label', { class: 'check' }, useAI, ' تسطيح وتكرار بالذكاء الاصطناعي (أفضل جودة، يستهلك عملية واحدة)'), h('label', { class: 'field' }, h('span', {}, 'نموذج التسطيح'), modelSel),
    h('div', { class: 'row', style: { gap: '8px', alignItems: 'center', marginTop: '8px' } }, go, st)), { wide: true });
  paint();
  go.onclick = async () => {
    go.disabled = true;
    try {
      const crop = canvasOf(Math.round(rect.w / k), Math.round(rect.h / k));
      crop.getContext('2d').drawImage(bmp, rect.x / k, rect.y / k, rect.w / k, rect.h / k, 0, 0, crop.width, crop.height);
      let src = crop;
      if (useAI.checked) {
        st.textContent = 'جارٍ تسطيح الخامة بالذكاء الاصطناعي…';
        const out = await runImage(modelSel.value, { prompt: FLATTEN(name.value), image: await toBlob(crop, 'image/jpeg', 0.95), aspect: '1:1', res: '2K', n: 1 });
        src = await loadBmp(out.images[0]);
      }
      st.textContent = 'جارٍ استخراج الخرائط (Normal و Roughness و AO و Height)…';
      const { imageToMaps } = await import('../render/maps.js');
      const { makeInfo, materialFiles, rootFiles } = await import('../render/pack.js');
      const mp = await imageToMaps(src, { size: +size.value, seamless: !useAI.checked, finish: finish.value, metal: cat.value === 'metal', strength: 2 }, (m) => { st.textContent = m; });
      const maps = Object.fromEntries(Object.entries(mp).map(([k2, v]) => [k2, v.blob]));
      const m = { src: 'ai', id: 'viz-' + Date.now(), name: name.value.trim() || 'Viz Material', key: (name.value.trim() || 'Viz_Material').replace(/[^\w]+/g, '_') || 'Viz_Material', license: 'مولّدة' };
      const info = makeInfo(m, { category: cat.value, finish: finish.value, metal: cat.value === 'metal' }, 'jpg', maps);
      const files = [...await materialFiles(info, maps), ...rootFiles()];
      const JSZip = await libs.jszip(), z = new JSZip(); files.forEach(([p, b]) => z.file('ITQAN_Materials/' + p, b));
      download(await z.generateAsync({ type: 'blob' }), `ITQAN_Material_${info.key}.zip`);
      st.textContent = '✓ تم. فك الضغط وشغّل ملف Corona أو V-Ray داخل ماكس.'; st.className = 'ok-t';
    } catch (e) { st.textContent = 'تعذّر: ' + e.message; st.className = 'no-t'; }
    go.disabled = false;
  };
  return dlg;
}

/* =============================================================== 2) طبقات PSD */
export const SEG = [['Sky', 'السماء', [0, 0, 255]], ['Building', 'المبنى والعمارة', [255, 0, 0]], ['Vegetation', 'النباتات والأشجار', [0, 255, 0]], ['People', 'الأشخاص', [255, 255, 0]],
  ['Vehicles', 'السيارات', [255, 0, 255]], ['Ground', 'الأرضيات والطرق', [128, 128, 128]], ['Water', 'المياه', [0, 255, 255]], ['Interior', 'الأثاث والعناصر الداخلية', [255, 128, 0]]];
export const SEG_PROMPT = 'Produce a semantic segmentation map of this exact image with the SAME size, framing and alignment. Use ONLY flat solid colors with hard edges, no shading, no texture, no outlines, no text: sky = pure blue #0000FF; buildings, walls, facades, ceilings and architecture = pure red #FF0000; trees, plants, grass and vegetation = pure green #00FF00; people = pure yellow #FFFF00; cars and vehicles = pure magenta #FF00FF; ground, floors, roads, paving and sidewalks = gray #808080; water and pools = cyan #00FFFF; furniture and interior objects = orange #FF8000; anything else = black #000000. Every pixel must belong to one of these colors.';

// يحوّل خريطة الألوان إلى أقنعة لكل فئة بدقة الصورة الأصلية
async function masksFrom(segBlob, W, H) {
  const sb = await loadBmp(segBlob), s = Math.min(1, 640 / Math.max(W, H)), w = Math.round(W * s), hh = Math.round(H * s);
  const c = canvasOf(w, hh), x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(sb, 0, 0, w, hh);
  const d = x.getImageData(0, 0, w, hh).data, lab = new Int8Array(w * hh).fill(-1);
  for (let i = 0, p = 0; p < w * hh; i += 4, p++) {
    let best = -1, bd = 1e9;
    for (let k = 0; k < SEG.length; k++) { const [r, g, b] = SEG[k][2]; const dd = (d[i] - r) ** 2 + (d[i + 1] - g) ** 2 + (d[i + 2] - b) ** 2; if (dd < bd) { bd = dd; best = k; } }
    lab[p] = bd < 120 * 120 ? best : -1;
  }
  // تنعيم بالأغلبية لإزالة النقاط الشاردة
  const out = new Int8Array(lab), R = 2;
  for (let y = 0; y < hh; y++) for (let xx = 0; xx < w; xx++) {
    const cnt = new Int16Array(SEG.length + 1);
    for (let dy = -R; dy <= R; dy++) for (let dx = -R; dx <= R; dx++) { const yy = Math.min(hh - 1, Math.max(0, y + dy)), x2 = Math.min(w - 1, Math.max(0, xx + dx)); cnt[lab[yy * w + x2] + 1]++; }
    let bi = 0; for (let k = 1; k < cnt.length; k++) if (cnt[k] > cnt[bi]) bi = k; out[y * w + xx] = bi - 1;
  }
  return SEG.map((_, k) => {
    const m = canvasOf(w, hh), mx = m.getContext('2d'), id = mx.createImageData(w, hh); let any = 0;
    for (let p = 0; p < w * hh; p++) { const v = out[p] === k ? 255 : 0; any += v ? 1 : 0; id.data[p * 4] = id.data[p * 4 + 1] = id.data[p * 4 + 2] = 255; id.data[p * 4 + 3] = v; }
    mx.putImageData(id, 0, 0);
    if (any < w * hh * 0.002) return null;
    const full = canvasOf(W, H), fx = full.getContext('2d'); fx.imageSmoothingQuality = 'high'; fx.filter = 'blur(1px)'; fx.drawImage(m, 0, 0, W, H);
    return full;
  });
}
// كاتب PSD بسيط: طبقات RGBA غير مضغوطة + الصورة المدمجة
function psdFile(W, H, base, layers) {
  const w = new BW();
  w.ascii('8BPS').u16(1).push(new Uint8Array(6)).u16(3).u32(H).u32(W).u16(8).u16(3);
  w.u32(0); w.u32(0);
  const recs = new BW(), chans = new BW();
  const all = [{ name: 'Original', ar: 'الصورة الأصلية', canvas: base, box: [0, 0, H, W] }, ...layers];
  for (const L of all) {
    const [t, l, b, r] = L.box, lw = r - l, lh = b - t;
    const px = L.canvas.getContext('2d', { willReadFrequently: true }).getImageData(l, t, lw, lh).data;
    const planes = [3, 0, 1, 2].map(ch => { const a = new Uint8Array(lw * lh); for (let i = 0, j = ch; i < a.length; i++, j += 4) a[i] = px[j]; return a; });
    recs.u32(t).u32(l).u32(b).u32(r).u16(4);
    for (const id of [0xFFFF, 0, 1, 2]) recs.u16(id).u32(2 + lw * lh);
    recs.ascii('8BIM').ascii('norm').u8(255).u8(0).u8(L.hidden ? 2 : 0).u8(0);
    const extra = new BW(); extra.u32(0).u32(0);
    const nm = new TextEncoder().encode(L.name).slice(0, 255), padded = new Uint8Array(Math.ceil((nm.length + 1) / 4) * 4); padded[0] = nm.length; padded.set(nm, 1); extra.push(padded);
    const uni = new BW(); const ut = L.ar || L.name; uni.u32(ut.length); for (let i = 0; i < ut.length; i++) uni.u16(ut.charCodeAt(i)); if (uni.len % 2) uni.u8(0);
    extra.ascii('8BIM').ascii('luni').u32(uni.len).push(uni.bytes());
    recs.u32(extra.len).push(extra.bytes());
    for (const pl of planes) chans.u16(0).push(pl);
  }
  const info = new BW(); info.u16(all.length).push(recs.bytes()).push(chans.bytes()); if (info.len % 2) info.u8(0);
  const lmi = new BW(); lmi.u32(info.len).push(info.bytes()).u32(0);
  w.u32(lmi.len).push(lmi.bytes());
  const px = base.getContext('2d', { willReadFrequently: true }).getImageData(0, 0, W, H).data;
  w.u16(0); for (const ch of [0, 1, 2]) { const a = new Uint8Array(W * H); for (let i = 0, j = ch; i < a.length; i++, j += 4) a[i] = px[j]; w.push(a); }
  return new Blob([w.bytes()], { type: 'image/vnd.adobe.photoshop' });
}
export async function psdLayers({ blob, runImage, modelId, onStep }) {
  const bmp = await loadBmp(blob), s = Math.min(1, 2400 / Math.max(bmp.width, bmp.height)), W = Math.round(bmp.width * s), H = Math.round(bmp.height * s);
  const base = canvasOf(W, H); base.getContext('2d').drawImage(bmp, 0, 0, W, H);
  onStep?.('جارٍ تحليل عناصر الصورة بالذكاء الاصطناعي…');
  const seg = await runImage(modelId, { prompt: SEG_PROMPT, image: await toBlob(base, 'image/jpeg', 0.92), aspect: 'original', n: 1 });
  onStep?.('جارٍ فصل الطبقات…');
  const masks = await masksFrom(seg.images[0], W, H), layers = [];
  masks.forEach((m, k) => {
    if (!m) return;
    const c = canvasOf(W, H), x = c.getContext('2d'); x.drawImage(base, 0, 0); x.globalCompositeOperation = 'destination-in'; x.drawImage(m, 0, 0);
    // حدود الطبقة الفعلية لتقليل حجم الملف
    const d = x.getImageData(0, 0, W, H).data; let t = H, l = W, b = 0, r = 0;
    for (let y = 0; y < H; y++) for (let xx = 0; xx < W; xx++) if (d[(y * W + xx) * 4 + 3] > 8) { if (y < t) t = y; if (y > b) b = y; if (xx < l) l = xx; if (xx > r) r = xx; }
    if (b > t && r > l) layers.push({ name: SEG[k][0], ar: SEG[k][1], canvas: c, box: [t, l, b + 1, r + 1] });
  });
  onStep?.('جارٍ كتابة ملف PSD…');
  return { psd: psdFile(W, H, base, layers.reverse()), count: layers.length, seg: seg.images[0] };
}

/* =============================================================== 3) لوحة العرض */
export const LAYOUTS = [['hero3', 'صورة رئيسية + 3 صور', 4], ['grid4', 'شبكة 2×2', 4], ['hero2', 'رئيسية بالأعلى + صورتان', 3], ['row3', 'ثلاث صور متجاورة', 3], ['single', 'صورة واحدة كبيرة', 1]];
export const PAPERS = [['a3l', 'A3 أفقي', 4961, 3508], ['a3p', 'A3 رأسي', 3508, 4961], ['a1l', 'A1 أفقي', 7016, 4961], ['hd', 'شاشة 16:9', 3840, 2160]];
const cover = (x, img, X, Y, Wd, Ht) => { const k = Math.max(Wd / img.width, Ht / img.height), sw = Wd / k, sh = Ht / k; x.drawImage(img, (img.width - sw) / 2, (img.height - sh) / 2, sw, sh, X, Y, Wd, Ht); };
export async function renderBoard({ blobs, layout, paper, title, subtitle, footer, captions = [], dark }) {
  const [, , PW, PH] = PAPERS.find(p => p[0] === paper) || PAPERS[0];
  const S = PW / 4961, c = canvasOf(PW, PH), x = c.getContext('2d');
  const bg = dark ? '#111418' : '#ffffff', ink = dark ? '#f1f5f9' : '#0f172a', mute = dark ? '#94a3b8' : '#64748b', accent = '#0f766e';
  x.fillStyle = bg; x.fillRect(0, 0, PW, PH);
  const M = 150 * S, headH = 380 * S, footH = 160 * S, G = 60 * S;
  x.direction = 'rtl'; x.textAlign = 'right'; x.fillStyle = ink; x.font = `800 ${150 * S}px Cairo, Tajawal, sans-serif`; x.fillText(title || 'المشروع', PW - M, M + 150 * S);
  x.fillStyle = mute; x.font = `500 ${70 * S}px Cairo, Tajawal, sans-serif`; x.fillText(subtitle || '', PW - M, M + 260 * S);
  x.fillStyle = accent; x.fillRect(PW - M - 260 * S, M + 300 * S, 260 * S, 12 * S);
  const top = M + headH, bot = PH - M - footH, L = M, R = PW - M, W = R - L, H = bot - top;
  const imgs = await Promise.all(blobs.map(loadBmp));
  const cells = {
    single: [[0, 0, 1, 1]], row3: [[0, 0, 1 / 3, 1], [1 / 3, 0, 1 / 3, 1], [2 / 3, 0, 1 / 3, 1]],
    grid4: [[0, 0, .5, .5], [.5, 0, .5, .5], [0, .5, .5, .5], [.5, .5, .5, .5]], hero2: [[0, 0, 1, .62], [0, .62, .5, .38], [.5, .62, .5, .38]],
    hero3: [[1 / 3, 0, 2 / 3, 1], [0, 0, 1 / 3, 1 / 3], [0, 1 / 3, 1 / 3, 1 / 3], [0, 2 / 3, 1 / 3, 1 / 3]],
  }[layout] || [[0, 0, 1, 1]];
  cells.forEach(([cx, cy, cw, ch], i) => {
    const img = imgs[i]; if (!img) return;
    const X = L + cx * W + (cx > 0 ? G / 2 : 0), Y = top + cy * H + (cy > 0 ? G / 2 : 0), Wd = cw * W - (cx > 0 ? G / 2 : 0) - (cx + cw < 1 ? G / 2 : 0), Ht = ch * H - (cy > 0 ? G / 2 : 0) - (cy + ch < 1 ? G / 2 : 0);
    // في اتجاه عربي: الصورة الرئيسية على اليمين
    const Xr = L + (W - (X - L) - Wd);
    cover(x, img, Xr, Y, Wd, Ht);
    if (captions[i]) { x.fillStyle = 'rgba(0,0,0,.55)'; x.fillRect(Xr, Y + Ht - 110 * S, Wd, 110 * S); x.fillStyle = '#fff'; x.font = `600 ${55 * S}px Cairo, Tajawal, sans-serif`; x.fillText(captions[i], Xr + Wd - 40 * S, Y + Ht - 38 * S); }
  });
  x.fillStyle = mute; x.font = `500 ${55 * S}px Cairo, Tajawal, sans-serif`; x.fillText(footer || '', PW - M, PH - M - 30 * S);
  x.textAlign = 'left'; x.direction = 'ltr'; { const d = new Date(); x.fillText(`${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`, M, PH - M - 30 * S); }
  return c;
}
export async function boardPdf(canvas) {
  const PDFLib = await libs.pdfLib(), doc = await PDFLib.PDFDocument.create();
  const jpg = await doc.embedJpg(await (await toBlob(canvas, 'image/jpeg', 0.93)).arrayBuffer());
  const pw = canvas.width / 300 * 72, ph = canvas.height / 300 * 72, p = doc.addPage([pw, ph]);
  p.drawImage(jpg, { x: 0, y: 0, width: pw, height: ph });
  return new Blob([await doc.save()], { type: 'application/pdf' });
}
