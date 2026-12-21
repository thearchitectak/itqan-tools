// تصدير الجولة إلى ملف HTML واحد يعمل دون إنترنت ودون استضافة: يُرسل للعميل عبر واتساب أو البريد ويفتح في أي متصفح.
import { toJpeg } from './convert.js';

const esc = (s) => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const toDataUrl = (blob) => new Promise((res, rej) => { const r = new FileReader(); r.onload = () => res(r.result); r.onerror = rej; r.readAsDataURL(blob); });

export async function exportTourHtml(tour, { maxW = 6144, quality = 0.88, onProgress } = {}) {
  const src = await (await fetch(new URL('./viewer.js', import.meta.url))).text();
  const code = src.replace(/^export\s+/gm, '');
  const scenes = [];
  for (let i = 0; i < tour.scenes.length; i++) {
    const s = tour.scenes[i];
    onProgress?.(i / tour.scenes.length, `تجهيز المشهد ${i + 1} من ${tour.scenes.length}…`);
    const { blob } = await toJpeg(s.image, maxW, quality);
    scenes.push({ name: s.name, view: s.view, hotspots: s.hotspots, thumb: s.thumb, src: await toDataUrl(blob) });
  }
  onProgress?.(1, 'جارٍ إنشاء الملف…');
  const data = JSON.stringify({ title: tour.title || '', start: tour.start || 0, scenes }).replace(/</g, '\\u003c');
  const title = esc(tour.title || 'جولة بانوراما ٣٦٠°');
  const html = `<!doctype html>
<html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex"><title>${title}</title>
<style>:root{color-scheme:dark}body{margin:0;background:#111315;color:#f4f2ec;font:15px/1.6 system-ui,"Segoe UI",Tahoma,sans-serif}main{max-width:1400px;margin:auto;padding:clamp(10px,2.5vw,26px)}h1{font-size:clamp(20px,4vw,30px);margin:0 0 10px}footer{margin-top:14px;font-size:12px;opacity:.6}.pv-box{block-size:clamp(280px,74dvh,900px)!important}</style>
</head><body><main><h1>${title}</h1><div id="tour"></div><footer>أُنشئت هذه الجولة بأداة «عارض البانوراما ٣٦٠°» من أدوات إتقان.</footer></main>
<script type="application/json" id="tour-data">${data}</script>
<script type="module">
${code}
const tour=JSON.parse(document.getElementById('tour-data').textContent);
const p=mountPlayer(document.getElementById('tour'),tour,{immersive:true});
p.go(tour.start||0);
</script></body></html>`;
  return new Blob([html], { type: 'text/html;charset=utf-8' });
}
