// تحويل ملفات البانوراما المختلفة إلى صورة كروية (equirectangular 2:1):
// كروية جاهزة، مكعّب 6×1 / 1×6 / 3×2 / 2×3 / صليب (من Corona و V-Ray وغيرهما)، مجسّم أعلى/أسفل، مكعّب مجسّم 12×1، وبانوراما الجوال الأفقية الجزئية.

export const FACE_ORDERS = [
  ['RLUDFB', 'R L U D F B — الشائع (V-Ray و Corona و Oculus)'],
  ['LRUDFB', 'L R U D F B'],
  ['FBUDLR', 'F B U D L R'],
  ['FRBLUD', 'F R B L U D — أفقي متصل ثم أعلى وأسفل'],
  ['RLUDBF', 'R L U D B F — الأمام والخلف مبدّلان'],
];
export const LAYOUTS = {
  equirect: 'كروية (Equirectangular 2:1)',
  'cube6x1': 'مكعّب 6×1', 'cube1x6': 'مكعّب 1×6', 'cube3x2': 'مكعّب 3×2', 'cube2x3': 'مكعّب 2×3',
  'cross-h': 'صليب أفقي 4×3', 'cross-v': 'صليب رأسي 3×4', 'cube12x1': 'مكعّب مجسّم 12×1 (العين اليسرى)',
  'stereo-tb': 'كروية مجسّمة أعلى/أسفل (العين اليسرى)', partial: 'بانوراما أفقية جزئية (الجوال)',
};
const near = (r, t, tol = 0.03) => Math.abs(r / t - 1) < tol;

export function detectLayout(w, h) {
  const r = w / h;
  if (near(r, 2, 0.01)) return 'equirect';
  if (near(r, 6)) return 'cube6x1';
  if (near(r, 1 / 6)) return 'cube1x6';
  if (near(r, 12)) return 'cube12x1';
  if (near(r, 1.5)) return 'cube3x2';
  if (near(r, 2 / 3)) return 'cube2x3';
  if (near(r, 4 / 3)) return 'cross-h';
  if (near(r, 3 / 4)) return 'cross-v';
  if (near(r, 1, 0.01)) return 'stereo-tb';
  if (r > 2.05) return 'partial';
  return null;
}
export const isCube = (l) => /^cube|^cross/.test(l || '');

export async function decodeFile(file) {
  if (!/^image\/(jpeg|png|webp)$/.test(file.type) && !/\.(jpe?g|png|webp)$/i.test(file.name)) throw new Error('الصيغة غير مدعومة. استخدم JPG أو PNG أو WebP.');
  if (file.size > 150 * 1024 * 1024) throw new Error('الملف أكبر من 150 ميجابايت.');
  try { return await createImageBitmap(file, { imageOrientation: 'none' }); }
  catch {
    const img = new Image(), url = URL.createObjectURL(file); img.src = url;
    try { await img.decode(); return img; } catch { throw new Error('تعذّرت قراءة الصورة. جرّب JPG أو PNG.'); } finally { setTimeout(() => URL.revokeObjectURL(url), 1000); }
  }
}
const dims = (img) => [img.naturalWidth || img.width, img.naturalHeight || img.height];
function canvas(w, h) { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
function maxGpu() {
  try { const gl = canvas(1, 1).getContext('webgl'); const m = gl.getParameter(gl.MAX_TEXTURE_SIZE); gl.getExtension('WEBGL_lose_context')?.loseContext(); return m; } catch { return 4096; }
}

// يُرجع canvas بنسبة 2:1 مع وصف ما حدث
export async function toEquirect(img, { layout, order = 'RLUDFB', udRot = 0, hfov = 360, maxW = 16384 } = {}) {
  const [w, h] = dims(img);
  layout ||= detectLayout(w, h);
  if (!layout) throw new Error(`نسبة الصورة (${w}×${h}) لا تطابق بانوراما كروية (2:1) ولا مكعّبًا. صدّر البانوراما من برنامج الريندر بنوع Spherical أو Cube.`);
  if (layout === 'equirect') return { canvas: img, layout, w, h, same: true };
  if (layout === 'stereo-tb') { const c = canvas(w, h / 2); c.getContext('2d').drawImage(img, 0, 0, w, h / 2, 0, 0, w, h / 2); return { canvas: c, layout, w, h: h / 2 }; }
  if (layout === 'partial') return { ...partial(img, w, h, hfov, maxW), layout };
  return { ...cubeToEquirect(img, w, h, layout, order, udRot, maxW), layout };
}

function partial(img, w, h, hfov, maxW) {
  const W0 = Math.round(w * 360 / clampN(hfov, 30, 360));
  const W = Math.min(W0, maxW, 16384), k = W / W0, H = Math.round(W / 2);
  const iw = Math.round(w * k), ih = Math.round(h * k);
  const c = canvas(W, H), x = c.getContext('2d');
  const top = Math.round((H - ih) / 2), left = Math.round((W - iw) / 2);
  x.fillStyle = '#16181c'; x.fillRect(0, 0, W, H);
  // تمديد الحافتين العلوية والسفلية لملء السماء والأرض بلون متدرّج بدل الأسود
  x.drawImage(img, 0, 0, w, 2, left, 0, iw, top + 1);
  x.drawImage(img, 0, h - 2, w, 2, left, top + ih - 1, iw, H - top - ih + 1);
  const g1 = x.createLinearGradient(0, 0, 0, top); g1.addColorStop(0, 'rgba(22,24,28,.85)'); g1.addColorStop(1, 'rgba(22,24,28,0)'); x.fillStyle = g1; x.fillRect(left, 0, iw, top);
  const g2 = x.createLinearGradient(0, top + ih, 0, H); g2.addColorStop(0, 'rgba(22,24,28,0)'); g2.addColorStop(1, 'rgba(22,24,28,.85)'); x.fillStyle = g2; x.fillRect(left, top + ih, iw, H - top - ih);
  x.drawImage(img, left, top, iw, ih);
  return { canvas: c, w: W, h: H };
}
const clampN = (v, a, b) => Math.max(a, Math.min(b, Number(v) || b));

// إعادة ترتيب الوجوه في شبكة داخلية 3×2 ثابتة: F B R / L U D
const SLOT = { F: 0, B: 1, R: 2, L: 3, U: 4, D: 5 };
function cells(layout, w, h, order) {
  const grid = { cube6x1: [6, 1], cube1x6: [1, 6], cube3x2: [3, 2], cube2x3: [2, 3], cube12x1: [12, 1] }[layout];
  if (grid) {
    const [cols, rows] = grid, f = Math.round(w / cols);
    return { f, list: [...order].slice(0, 6).map((ch, i) => [ch, (i % cols) * f, Math.floor(i / cols) * f]) };
  }
  if (layout === 'cross-h') { const f = Math.round(w / 4); return { f, list: [['U', f, 0], ['L', 0, f], ['F', f, f], ['R', 2 * f, f], ['B', 3 * f, f], ['D', f, 2 * f]] }; }
  if (layout === 'cross-v') { const f = Math.round(w / 3); return { f, list: [['U', f, 0], ['L', 0, f], ['F', f, f], ['R', 2 * f, f], ['D', f, 2 * f], ['B', f, 3 * f, 180]] }; }
  throw new Error('layout');
}

function cubeToEquirect(img, w, h, layout, order, udRot, maxW) {
  order = String(order || 'RLUDFB').toUpperCase();
  if (layout.startsWith('cube') && (order.length !== 6 || [...'RLUDFB'].some(c => !order.includes(c)))) throw new Error('ترتيب الوجوه يجب أن يحتوي الحروف R L U D F B مرة واحدة لكل منها.');
  const { f: f0, list } = cells(layout, w, h, order);
  const gpuMax = maxGpu();
  const f = Math.min(f0, Math.floor(gpuMax / 3), 4096);
  const grid = canvas(3 * f, 2 * f), g = grid.getContext('2d');
  g.imageSmoothingQuality = 'high';
  for (const [ch, sx, sy, extra = 0] of list) {
    const slot = SLOT[ch], dx = (slot % 3) * f, dy = Math.floor(slot / 3) * f;
    const rot = ((ch === 'U' || ch === 'D') ? Number(udRot) || 0 : 0) + extra;
    g.save(); g.translate(dx + f / 2, dy + f / 2); g.rotate(rot * Math.PI / 180);
    g.drawImage(img, sx, sy, f0, f0, -f / 2, -f / 2, f, f); g.restore();
  }
  const W = Math.min(4 * f, maxW, gpuMax), H = W / 2;
  return { canvas: renderCube(grid, f, W, H), w: W, h: H, grid };
}

const VS = 'attribute vec2 p;varying vec2 uv;void main(){uv=p*.5+.5;gl_Position=vec4(p,0.,1.);}';
const FS = `precision highp float;varying vec2 uv;uniform sampler2D g;uniform float f;const float PI=3.141592653589793;
vec2 cell(float i,vec2 st){vec2 o=vec2(mod(i,3.),floor(i/3.));st=clamp(st,.5/f,1.-.5/f);return (o+st)/vec2(3.,2.);}
void main(){float lon=(uv.x-.5)*2.*PI,lat=(uv.y-.5)*PI;vec3 d=vec3(sin(lon)*cos(lat),sin(lat),cos(lon)*cos(lat));vec3 a=abs(d);vec2 t;
if(a.z>=a.x&&a.z>=a.y){if(d.z>0.)t=cell(0.,vec2(.5+.5*d.x/a.z,.5-.5*d.y/a.z));else t=cell(1.,vec2(.5-.5*d.x/a.z,.5-.5*d.y/a.z));}
else if(a.x>=a.y){if(d.x>0.)t=cell(2.,vec2(.5-.5*d.z/a.x,.5-.5*d.y/a.x));else t=cell(3.,vec2(.5+.5*d.z/a.x,.5-.5*d.y/a.x));}
else{if(d.y>0.)t=cell(4.,vec2(.5+.5*d.x/a.y,.5+.5*d.z/a.y));else t=cell(5.,vec2(.5+.5*d.x/a.y,.5-.5*d.z/a.y));}
gl_FragColor=texture2D(g,t);}`;
function renderCube(grid, f, W, H) {
  const c = canvas(W, H), gl = c.getContext('webgl', { preserveDrawingBuffer: true, antialias: false });
  if (!gl) throw new Error('المتصفح لا يدعم WebGL اللازم لتحويل المكعّب.');
  const sh = (t, s) => { const x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); return x; };
  const pr = gl.createProgram(); gl.attachShader(pr, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(pr, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(pr); gl.useProgram(pr);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
  const l = gl.getAttribLocation(pr, 'p'); gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, 2, gl.FLOAT, false, 0, 0);
  const tex = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, tex);
  for (const [k, v] of [[gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE], [gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, grid);
  gl.uniform1f(gl.getUniformLocation(pr, 'f'), f);
  gl.viewport(0, 0, W, H); gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
  return c;
}

// نسخة JPEG بلا بيانات وصفية (EXIF/GPS) بعرض أقصى محدد — للمشاركة والتصدير
export async function toJpeg(src, maxW = 8192, q = 0.9) {
  const [w, h] = dims(src);
  const W = Math.min(w, maxW), H = Math.round(W / 2);
  const c = canvas(W, H), x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(src, 0, 0, W, H);
  const blob = await new Promise(r => c.toBlob(r, 'image/jpeg', q));
  if (!blob) throw new Error('تعذّر تجهيز الصورة.');
  return { blob, w: W, h: H };
}
export async function thumb(src, w = 320) {
  const c = canvas(w, w / 2); const x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(src, 0, 0, w, w / 2);
  return c.toDataURL('image/jpeg', 0.75);
}
