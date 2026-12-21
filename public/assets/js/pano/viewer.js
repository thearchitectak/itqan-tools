// عارض البانوراما ٣٦٠° — ملف مستقل بلا اعتماديات، يُستخدم في الأداة ويُضمَّن كما هو في ملف الجولة المُصدَّر (HTML واحد).
// الإحداثيات: الاتجاه (yaw, pitch) بالراديان؛ yaw موجب = يمين، pitch موجب = أعلى؛ منتصف الصورة = yaw 0.

const RAD = Math.PI / 180;
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
const wrapAngle = (a) => Math.atan2(Math.sin(a), Math.cos(a));

/* ---------- الرياضيات: رباعيات الدوران (مأخوذة من حساسات الجوال) ---------- */
const qx = (a) => [Math.sin(a / 2), 0, 0, Math.cos(a / 2)];
const qy = (a) => [0, Math.sin(a / 2), 0, Math.cos(a / 2)];
const qz = (a) => [0, 0, Math.sin(a / 2), Math.cos(a / 2)];
function qmul([a, b, c, d], [x, y, z, w]) {
  return [d * x + a * w + b * z - c * y, d * y - a * z + b * w + c * x, d * z + a * y - b * x + c * w, d * w - a * x - b * y - c * z];
}
function deviceQuat(al, be, ga, screenAngle) {
  return qmul(qmul(qmul(qmul(qy(al * RAD), qx(be * RAD)), qz(-ga * RAD)), qx(-Math.PI / 2)), qz(-screenAngle * RAD));
}
function relativeQuat(start, end) {
  const [x, y, z, w] = start; const [a, b, c, d] = qmul([-x, -y, -z, w], end);
  return [-a, -b, c, d];
}
// مصفوفة 3×3 بترتيب الأعمدة (كما يتوقعها WebGL)
function orientMatrix(yaw, pitch, delta) {
  const [x, y, z, w] = qmul(qmul(qy(yaw), qx(-pitch)), delta || [0, 0, 0, 1]);
  return new Float32Array([1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w), 2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w), 2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y)]);
}
const mulM = (m, v) => [m[0] * v[0] + m[3] * v[1] + m[6] * v[2], m[1] * v[0] + m[4] * v[1] + m[7] * v[2], m[2] * v[0] + m[5] * v[1] + m[8] * v[2]];
const mulMT = (m, v) => [m[0] * v[0] + m[1] * v[1] + m[2] * v[2], m[3] * v[0] + m[4] * v[1] + m[5] * v[2], m[6] * v[0] + m[7] * v[1] + m[8] * v[2]];
const dirOf = (yaw, pitch) => [Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), Math.cos(yaw) * Math.cos(pitch)];

/* ---------- المظلّل: إسقاط عادي (مستقيم) أو «كوكب صغير» (مجسّم) ---------- */
const VS = 'attribute vec2 pos;varying vec2 xy;void main(){xy=pos;gl_Position=vec4(pos,0.,1.);}';
const FS = `precision highp float;varying vec2 xy;uniform sampler2D tex;uniform mat3 orient;uniform float spread;uniform float ratio;uniform vec2 pixels;uniform float mode;
const float PI=3.141592653589793;
vec4 tap(vec2 uv){vec2 p=uv*pixels-0.5;vec2 i=floor(p);vec2 f=fract(p);vec2 a=(i+0.5)/pixels;vec2 b=(i+1.5)/pixels;
a.y=clamp(a.y,0.5/pixels.y,1.-0.5/pixels.y);b.y=clamp(b.y,0.5/pixels.y,1.-0.5/pixels.y);
return mix(mix(texture2D(tex,vec2(fract(a.x),a.y)),texture2D(tex,vec2(fract(b.x),a.y)),f.x),mix(texture2D(tex,vec2(fract(a.x),b.y)),texture2D(tex,vec2(fract(b.x),b.y)),f.x),f.y);}
void main(){vec3 d;vec2 s=vec2(xy.x*ratio,xy.y)*spread;
if(mode<0.5){d=vec3(s,1.);}else{float r2=dot(s,s);d=vec3(2.*s,1.-r2)/(1.+r2);}
vec3 q=normalize(orient*d);
vec2 uv=vec2(0.5+atan(q.x,q.z)/(2.*PI),0.5-asin(clamp(q.y,-1.,1.))/PI);
gl_FragColor=tap(uv);}`;

function maxTexWidth(gl) {
  const hw = gl.getParameter(gl.MAX_TEXTURE_SIZE) || 4096;
  const coarse = typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches;
  const mem = navigator.deviceMemory || 8;
  return Math.min(hw, coarse || mem < 6 ? 8192 : 16384);
}

/* ---------- العارض ---------- */
export class PanoViewer {
  constructor(host, opts = {}) {
    injectCss();
    this.opts = opts;
    this.host = host;
    this.root = el('div', 'pv-stage');
    this.canvas = el('canvas', 'pv-canvas'); this.canvas.tabIndex = 0; this.canvas.setAttribute('aria-label', 'عرض بانوراما تفاعلي');
    this.layer = el('div', 'pv-layer');
    this.flatImg = el('img', 'pv-flat'); this.flatImg.alt = 'البانوراما بشكلها المسطّح'; this.flatImg.hidden = true;
    this.root.append(this.canvas, this.layer, this.flatImg);
    host.append(this.root);
    this.pose = { yaw: 0, pitch: 0, fov: 80, rot: null };
    this.mode = 'normal';
    this.vr = false;
    this.hotspots = [];
    this.spots = [];
    this.auto = 0; this.idleAt = 0;
    this.listeners = {};
    this.gl = null;
    this.levels = [];
    this.pending = 0;
    this._initGL();
    this._bindInput();
    this.ro = new ResizeObserver(() => this.draw()); this.ro.observe(this.root);
    this._tick = this._tick.bind(this);
  }
  on(ev, fn) { (this.listeners[ev] ||= []).push(fn); return this; }
  emit(ev, ...a) { for (const f of this.listeners[ev] || []) f(...a); }

  _initGL() {
    const gl = this.canvas.getContext('webgl', { alpha: false, antialias: false, depth: false, premultipliedAlpha: false });
    if (!gl) return;
    const sh = (t, s) => { const x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(x)); return x; };
    try {
      const p = gl.createProgram(); gl.attachShader(p, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(p, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(p);
      if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error('link');
      gl.useProgram(p);
      const b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
      const loc = gl.getAttribLocation(p, 'pos'); gl.enableVertexAttribArray(loc); gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
      this.u = Object.fromEntries(['orient', 'spread', 'ratio', 'pixels', 'mode', 'tex'].map(n => [n, gl.getUniformLocation(p, n)]));
      gl.uniform1i(this.u.tex, 0);
      this.gl = gl; this.maxW = maxTexWidth(gl);
      this.canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); this.gl = null; this._flat(); });
    } catch { this.gl = null; }
  }
  get ready() { return !!this.src; }

  // src: صورة equirectangular (HTMLImageElement أو canvas أو ImageBitmap أو رابط)
  async setImage(src, view) {
    const token = ++this.pending;
    let img = src;
    if (typeof src === 'string') { img = new Image(); img.decoding = 'async'; img.src = src; await img.decode(); }
    if (token !== this.pending) return false;
    const w = img.naturalWidth || img.width, hgt = img.naturalHeight || img.height;
    if (!w || Math.abs(w / hgt - 2) > 0.02) throw new Error('ratio');
    this.src = img;
    if (view) this.setView(view, false);
    if (!this.gl) { this._flat(); return true; }
    this._upload(img, w);
    this.draw();
    return true;
  }
  _upload(img, w) {
    const gl = this.gl;
    for (const l of this.levels) gl.deleteTexture(l.tex);
    this.levels = [];
    // مستويات مصغّرة يدويًا لمنع التشويش عند التصغير (بدون الحاجة إلى WebGL2)
    let cur = img, cw = w;
    if (cw > this.maxW) { cur = scaleTo(img, this.maxW); cw = this.maxW; }
    for (let i = 0; i < 3 && cw >= 512; i++) {
      const tex = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, tex);
      for (const [k, v] of [[gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE], [gl.TEXTURE_MIN_FILTER, gl.NEAREST], [gl.TEXTURE_MAG_FILTER, gl.NEAREST]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, cur);
      this.levels.push({ tex, w: cw, h: cw / 2 });
      cw = Math.round(cw / 2); cur = scaleTo(cur, cw);
    }
    this.texW = this.levels[0]?.w || 0;
  }
  _flat() {
    this.canvas.hidden = true; this.layer.hidden = true;
    if (this.src) { this.flatImg.src = this.src.src || (this.src.toDataURL ? this.src.toDataURL('image/jpeg', 0.85) : ''); this.flatImg.hidden = false; }
    this.emit('fallback');
  }

  /* ----- الاتجاه والتكبير ----- */
  _ratio() { const w = this.root.clientWidth, h = this.root.clientHeight; return w && h ? (w / (this.vr ? 2 : 1)) / h : 1.6; }
  fovRange() {
    if (this.mode === 'planet') return [90, 330];
    const ratio = this._ratio();
    return [20, Math.min(120, 2 * Math.atan(Math.tan(50 * RAD) / ratio) / RAD)];
  }
  setView({ yaw = this.pose.yaw, pitch = this.pose.pitch, fov = this.pose.fov } = {}, animate = true) {
    const [a, b] = this.fovRange();
    const target = { yaw: wrapAngle(yaw), pitch: clamp(pitch, -Math.PI / 2, Math.PI / 2), fov: clamp(fov, a, b) };
    this._keepDirection();
    if (!animate) { Object.assign(this.pose, target); this.draw(); return; }
    const from = { ...this.pose }, t0 = performance.now(), dur = 450;
    let dy = target.yaw - from.yaw; dy = wrapAngle(dy);
    this.anim = (now) => {
      const k = Math.min(1, (now - t0) / dur), e = k < .5 ? 2 * k * k : 1 - Math.pow(-2 * k + 2, 2) / 2;
      this.pose.yaw = wrapAngle(from.yaw + dy * e); this.pose.pitch = from.pitch + (target.pitch - from.pitch) * e; this.pose.fov = from.fov + (target.fov - from.fov) * e;
      if (k >= 1) this.anim = null;
    };
    this._loop();
  }
  getView() { this._keepDirection(); return { yaw: this.pose.yaw, pitch: this.pose.pitch, fov: this.pose.fov }; }
  adjust(dYaw = 0, dPitch = 0, zoom = 1) {
    const [a, b] = this.fovRange();
    this.pose.yaw = wrapAngle(this.pose.yaw + dYaw);
    this.pose.pitch = clamp(this.pose.pitch + dPitch, -Math.PI / 2, Math.PI / 2);
    this.pose.fov = clamp(this.pose.fov / zoom, a, b);
    this.draw();
  }
  setMode(m) {
    this.mode = m === 'planet' ? 'planet' : 'normal';
    if (this.mode === 'planet') this.setView({ pitch: -Math.PI / 2, fov: 260 });
    else this.setView({ pitch: 0, fov: 80 });
    this.emit('mode', this.mode);
  }
  setAutoRotate(on, speed = 0.12) { this.auto = on ? speed : 0; this.idleAt = 0; this._loop(); this.emit('auto', !!on); }
  setVR(on) { this.vr = !!on; this.layer.hidden = this.vr; this.draw(); }

  /* ----- النقاط التفاعلية ----- */
  setHotspots(list) {
    this.hotspots = list || [];
    this.layer.innerHTML = '';
    this.spots = this.hotspots.map((hs, i) => {
      const b = el('button', 'pv-spot ' + (hs.type === 'info' ? 'info' : 'go'));
      b.type = 'button';
      b.innerHTML = hs.type === 'info' ? ICON.info : ICON.go;
      const lab = el('span', 'pv-lab'); lab.textContent = hs.label || hs.text || ''; if (lab.textContent) b.append(lab);
      b.setAttribute('aria-label', hs.label || (hs.type === 'info' ? 'ملاحظة' : 'انتقال'));
      b.onclick = (e) => { e.stopPropagation(); this.emit('hotspot', hs, i, b); };
      b.onpointerdown = (e) => e.stopPropagation();
      this.layer.append(b);
      return b;
    });
    this.draw();
  }
  // من موضع على الشاشة إلى اتجاه
  pick(clientX, clientY) {
    const r = this.canvas.getBoundingClientRect();
    const x = ((clientX - r.left) / r.width) * 2 - 1, y = 1 - ((clientY - r.top) / r.height) * 2;
    const ratio = r.width / r.height, sp = this._spread(ratio);
    const s = [x * ratio * sp, y * sp];
    let d;
    if (this.mode === 'planet') { const r2 = s[0] * s[0] + s[1] * s[1]; d = [2 * s[0] / (1 + r2), 2 * s[1] / (1 + r2), (1 - r2) / (1 + r2)]; }
    else d = [s[0], s[1], 1];
    const q = mulM(this._matrix(), d), n = Math.hypot(...q);
    return { yaw: Math.atan2(q[0], q[2]), pitch: Math.asin(clamp(q[1] / n, -1, 1)) };
  }
  // من اتجاه إلى موضع على الشاشة (أو null إن كان خلف الكاميرا)
  project(yaw, pitch, w, h) {
    const v = mulMT(this._matrix(), dirOf(yaw, pitch)), ratio = w / h, sp = this._spread(ratio);
    let sx, sy;
    if (this.mode === 'planet') { if (v[2] < -0.92) return null; sx = v[0] / (1 + v[2]); sy = v[1] / (1 + v[2]); }
    else { if (v[2] < 0.05) return null; sx = v[0] / v[2]; sy = v[1] / v[2]; }
    const x = sx / (ratio * sp), y = sy / sp;
    if (Math.abs(x) > 1.3 || Math.abs(y) > 1.3) return null;
    return [(x + 1) / 2 * w, (1 - y) / 2 * h];
  }
  // الزاوية رأسية؛ وتُحدّ أفقيًا عند 100° في العرض العادي حتى لا تتشوه الشاشات العريضة
  _spread(ratio) {
    const f = this.pose.fov * RAD;
    if (this.mode === 'planet') return Math.tan(f / 4);
    ratio ||= this._ratio();
    return Math.min(Math.tan(f / 2), Math.tan(50 * RAD) / ratio);
  }
  _matrix() { return orientMatrix(this.pose.yaw, this.pose.pitch, this.pose.rot); }

  /* ----- الرسم ----- */
  draw() { if (!this.raf) this.raf = requestAnimationFrame(() => { this.raf = 0; this._render(); }); }
  _loop() { if (!this.looping) { this.looping = true; this.lastT = performance.now(); requestAnimationFrame(this._tick); } }
  _tick(now) {
    const dt = Math.min(0.1, (now - this.lastT) / 1000); this.lastT = now;
    let busy = false;
    if (this.anim) { this.anim(now); busy = true; }
    if (this.auto && !this.dragging && this.sensor !== 'active' && now > this.idleAt) { this.pose.yaw = wrapAngle(this.pose.yaw + this.auto * dt); busy = true; }
    else if (this.auto) busy = true;
    this._render();
    if (busy) requestAnimationFrame(this._tick); else this.looping = false;
  }
  _render(target) {
    const gl = this.gl; if (!gl || !this.levels.length) return;
    const cw = this.root.clientWidth, ch = this.root.clientHeight; if (!cw || !ch) return;
    let w, h;
    if (target) { w = target.w; h = target.h; }
    else {
      const scale = Math.min(window.devicePixelRatio || 1, 2, 2400 / cw);
      w = Math.round(cw * scale); h = Math.round(ch * scale);
      if (this.canvas.width !== w || this.canvas.height !== h) { this.canvas.width = w; this.canvas.height = h; }
    }
    const views = this.vr && !target ? [[0, 0, w / 2, h], [w / 2, 0, w / 2, h]] : [[0, 0, w, h]];
    // اختيار مستوى التفاصيل: عدد بكسلات الصورة لكل بكسل شاشة في منتصف العرض
    const vw = views[0][2], vh = views[0][3], sp = this._spread(vw / vh);
    const tpp = (this.texW / (2 * Math.PI)) * (2 * Math.atan(sp) / vh) * (this.mode === 'planet' ? 2 : 1);
    const lvl = clamp(Math.floor(Math.log2(Math.max(1, tpp))), 0, this.levels.length - 1);
    const L = this.levels[lvl];
    gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, L.tex);
    gl.uniform2f(this.u.pixels, L.w, L.h);
    gl.uniformMatrix3fv(this.u.orient, false, this._matrix());
    gl.uniform1f(this.u.spread, sp);
    gl.uniform1f(this.u.mode, this.mode === 'planet' ? 1 : 0);
    for (const [x, y, vw2, vh2] of views) { gl.viewport(x, y, vw2, vh2); gl.uniform1f(this.u.ratio, vw2 / vh2); gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4); }
    if (!target) this._placeSpots(cw, ch);
    this.emit('render', this.pose);
  }
  _placeSpots(w, h) {
    if (this.vr) return;
    this.hotspots.forEach((hs, i) => {
      const p = this.project(hs.yaw, hs.pitch, w, h), b = this.spots[i];
      if (!b) return;
      if (!p) { b.style.display = 'none'; return; }
      b.style.display = ''; b.style.transform = `translate(${p[0]}px,${p[1]}px) translate(-50%,-50%)`;
    });
  }
  // لقطة للعرض الحالي بدقة محددة
  async snapshot(w = 3840, h = 2160, type = 'image/jpeg') {
    const gl = this.gl; if (!gl) throw new Error('webgl');
    const max = Math.min(gl.getParameter(gl.MAX_RENDERBUFFER_SIZE), gl.getParameter(gl.MAX_VIEWPORT_DIMS)[0]);
    const k = Math.min(1, max / Math.max(w, h)); w = Math.round(w * k); h = Math.round(h * k);
    const fb = gl.createFramebuffer(), tex = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, tex); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, w, h, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
    gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0);
    const savedMode = this.mode;
    this._render({ w, h });
    const px = new Uint8Array(w * h * 4); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, px);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(fb); gl.deleteTexture(tex);
    this.mode = savedMode; this.draw();
    const c = document.createElement('canvas'); c.width = w; c.height = h;
    const ctx = c.getContext('2d'), id = ctx.createImageData(w, h), row = w * 4;
    for (let y = 0; y < h; y++) id.data.set(px.subarray((h - 1 - y) * row, (h - y) * row), y * row);
    ctx.putImageData(id, 0, 0);
    return new Promise(r => c.toBlob(r, type, 0.93));
  }

  /* ----- الإدخال: سحب، قرص، عجلة، لوحة مفاتيح ----- */
  _bindInput() {
    const c = this.canvas, ptr = new Map();
    const touch = () => { this.idleAt = performance.now() + 3500; };
    c.addEventListener('pointerdown', (e) => {
      if (e.button !== 0) return; c.focus({ preventScroll: true }); c.setPointerCapture(e.pointerId);
      ptr.set(e.pointerId, { x: e.clientX, y: e.clientY, x0: e.clientX, y0: e.clientY, t: performance.now() }); this.dragging = true; touch();
    });
    c.addEventListener('pointermove', (e) => {
      const old = ptr.get(e.pointerId); if (!old) return;
      const p = { ...old, x: e.clientX, y: e.clientY }; ptr.set(e.pointerId, p);
      const other = [...ptr].find(([id]) => id !== e.pointerId)?.[1];
      if (other) { const d = Math.hypot(old.x - other.x, old.y - other.y); if (d > 12) this.adjust(0, 0, Math.hypot(p.x - other.x, p.y - other.y) / d); return; }
      if (this.sensor === 'active') this.stopMotion();
      const k = (2 * Math.atan(this._spread()) * (this.mode === 'planet' ? 2 : 1)) / Math.max(175, c.clientHeight);
      this.adjust((old.x - p.x) * k, (p.y - old.y) * k * (this.mode === 'planet' ? -1 : 1)); touch();
    });
    const up = (e) => {
      const p = ptr.get(e.pointerId); ptr.delete(e.pointerId); if (!ptr.size) this.dragging = false; touch();
      if (p && e.type === 'pointerup' && Math.hypot(p.x - p.x0, p.y - p.y0) < 6 && performance.now() - p.t < 500) this.emit('tap', this.pick(e.clientX, e.clientY), e);
    };
    for (const t of ['pointerup', 'pointercancel', 'lostpointercapture']) c.addEventListener(t, up);
    c.addEventListener('wheel', (e) => { e.preventDefault(); touch(); this.adjust(0, 0, Math.exp(-e.deltaY * 0.0015)); }, { passive: false });
    c.addEventListener('dblclick', (e) => { const d = this.pick(e.clientX, e.clientY); this.setView({ yaw: d.yaw, pitch: d.pitch, fov: this.pose.fov / 1.5 }); });
    c.addEventListener('keydown', (e) => {
      const s = 0.13 * this.pose.fov / 80; touch();
      if (e.key.startsWith('Arrow') && this.sensor === 'active') this.stopMotion();
      switch (e.key) {
        case 'ArrowLeft': this.adjust(-s); break; case 'ArrowRight': this.adjust(s); break;
        case 'ArrowUp': this.adjust(0, s); break; case 'ArrowDown': this.adjust(0, -s); break;
        case '+': case '=': this.adjust(0, 0, 1.2); break; case '-': this.adjust(0, 0, 1 / 1.2); break;
        default: return;
      }
      e.preventDefault();
    });
  }

  /* ----- تحريك بحركة الجوال ----- */
  _keepDirection() {
    const r = this.pose.rot; if (!r) return;
    const m = this._matrix(), f = mulM(m, [0, 0, 1]);
    this.pose.yaw = Math.atan2(f[0], f[2]); this.pose.pitch = Math.asin(clamp(f[1], -1, 1)); this.pose.rot = null;
    this.anchor = this.latest;
  }
  stopMotion(state = 'off') {
    this.detach?.(); this.detach = null; this._keepDirection(); this.anchor = this.latest = undefined;
    this.sensor = state; this.emit('motion', state); this.draw();
  }
  async toggleMotion() {
    if (['request', 'waiting', 'active'].includes(this.sensor)) { this.stopMotion(); return; }
    const pol = document.permissionsPolicy || document.featurePolicy;
    if (pol && ['accelerometer', 'gyroscope'].some(f => pol.features().includes(f) && !pol.allowsFeature(f))) { this.stopMotion('blocked'); return; }
    const C = window.DeviceOrientationEvent;
    if (!window.isSecureContext || !C) { this.stopMotion('missing'); return; }
    if (typeof C.requestPermission === 'function') {
      this.sensor = 'request'; this.emit('motion', 'request');
      let live = true; this.detach = () => { live = false; };
      try { const a = await C.requestPermission(); if (!live) return; if (a !== 'granted') { this.stopMotion('denied'); return; } }
      catch { if (live) this.stopMotion('denied'); return; }
    }
    this.sensor = 'waiting'; this.emit('motion', 'waiting');
    const timer = setTimeout(() => this.stopMotion('missing'), 3200);
    let lastAngle = 0;
    const upd = (e) => {
      const { alpha, beta, gamma } = e; if (![alpha, beta, gamma].every(x => typeof x === 'number' && Number.isFinite(x))) return;
      const angle = screen.orientation?.angle ?? Number(window.orientation ?? 0), q = deviceQuat(alpha, beta, gamma, angle);
      if (!this.anchor || angle !== lastAngle) { this._keepDirection(); this.anchor = q; }
      lastAngle = angle; this.latest = q; this.pose.rot = relativeQuat(this.anchor, q);
      if (this.sensor !== 'active') { clearTimeout(timer); this.sensor = 'active'; this.emit('motion', 'active'); }
      this.draw();
    };
    const hide = () => { if (document.hidden) this.stopMotion(); };
    window.addEventListener('deviceorientation', upd); document.addEventListener('visibilitychange', hide);
    this.detach = () => { clearTimeout(timer); window.removeEventListener('deviceorientation', upd); document.removeEventListener('visibilitychange', hide); };
  }
  destroy() {
    this.stopMotion(); this.ro.disconnect(); this.pending++;
    if (this.gl) for (const l of this.levels) this.gl.deleteTexture(l.tex);
    this.root.remove();
  }
}

function scaleTo(src, w) {
  const c = document.createElement('canvas'); c.width = w; c.height = Math.round(w / 2);
  const x = c.getContext('2d'); x.imageSmoothingEnabled = true; x.imageSmoothingQuality = 'high'; x.drawImage(src, 0, 0, c.width, c.height);
  return c;
}
function el(tag, cls) { const e = document.createElement(tag); if (cls) e.className = cls; return e; }

/* ---------- واجهة المشغّل: جولة بعدة مشاهد، شريط أدوات، نقاط انتقال وملاحظات ---------- */
const svg = (p) => `<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${p}</svg>`;
export const ICON = {
  plus: svg('<path d="M12 5v14M5 12h14"/>'), minus: svg('<path d="M5 12h14"/>'),
  home: svg('<path d="M3 11l9-8 9 8"/><path d="M5 10v10h14V10"/>'),
  play: svg('<path d="M21 12a9 9 0 1 1-3-6.7"/><path d="M21 3v6h-6"/>'),
  phone: svg('<rect x="7" y="2" width="10" height="20" rx="2"/><path d="M11 18h2"/>'),
  planet: svg('<circle cx="12" cy="12" r="5"/><path d="M3 15c3 2 15 2 18 0M4 9c3-2 13-2 16 0"/>'),
  vr: svg('<path d="M3 8h18v9h-6l-3-3-3 3H3z"/><circle cx="8" cy="12" r="1.5"/><circle cx="16" cy="12" r="1.5"/>'),
  full: svg('<path d="M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5"/>'),
  camera: svg('<path d="M4 7h3l2-3h6l2 3h3v13H4z"/><circle cx="12" cy="13" r="4"/>'),
  info: svg('<circle cx="12" cy="12" r="10"/><path d="M12 16v-5M12 8h.01"/>'),
  go: svg('<circle cx="12" cy="12" r="10"/><path d="M8 13l4-4 4 4"/>'),
  list: svg('<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 15l5-5 4 4 3-3 6 6"/>'),
  chev: svg('<path d="M15 6l-6 6 6 6"/>'),
};
const MOTION_TEXT = {
  off: 'اسحب الصورة للدوران، وقرّب بإصبعين أو بعجلة الفأرة أو بزرّي التكبير.',
  request: 'وافق على إذن الحركة إن طلبه المتصفح.',
  waiting: 'حرّك الجوال برفق ليستجيب العرض.',
  active: 'حرّك الجوال يمينًا ويسارًا وأعلى وأسفل. اضغط «البداية» لضبط الاتجاه من جديد.',
  denied: 'إذن الحركة غير متاح. يمكنك المتابعة بالسحب.',
  missing: 'لم يرسل المتصفح بيانات حركة. جرّب Safari أو Chrome على الجوال، أو تابع بالسحب.',
  blocked: 'حركة الجوال غير متاحة في هذه الصفحة. افتحها مباشرةً في المتصفح أو استخدم السحب.',
};

// tour: { title, start, scenes: [{ name, src, view:{yaw,pitch,fov}, hotspots:[{type:'go'|'info', yaw, pitch, to, label, text}] }] }
export function mountPlayer(host, tour, opts = {}) {
  injectCss();
  const wrap = el('div', 'pv-player');
  const box = el('div', 'pv-box');
  const bar = el('div', 'pv-bar'); bar.setAttribute('role', 'toolbar'); bar.setAttribute('aria-label', 'التحكم في العرض');
  const hint = el('p', 'pv-hint'); hint.setAttribute('aria-live', 'polite'); hint.textContent = MOTION_TEXT.off;
  const scenesBar = el('div', 'pv-scenes');
  const note = el('div', 'pv-note'); note.hidden = true;
  const title = el('div', 'pv-title');
  wrap.append(box, bar, hint, scenesBar);
  host.append(wrap);
  const v = new PanoViewer(box, opts);
  box.append(title, note);
  // وضع العرض الكامل: تختفي الأزرار، ولمسة واحدة دون سحب تُظهر سهمًا صغيرًا على الجانب يفتحها
  const handle = el('button', 'pv-handle'); handle.type = 'button'; handle.innerHTML = ICON.chev;
  handle.setAttribute('aria-label', 'إظهار أزرار التحكم'); handle.setAttribute('aria-expanded', 'false');
  wrap.append(handle);
  let hideT = 0;
  const imm = () => wrap.classList.contains('pv-fs');
  function showHandle(ms = 3500) {
    wrap.classList.add('pv-hshow'); clearTimeout(hideT);
    hideT = setTimeout(() => { if (!wrap.classList.contains('pv-ui')) wrap.classList.remove('pv-hshow'); }, ms);
  }
  function openUi(on) {
    wrap.classList.toggle('pv-ui', on); handle.setAttribute('aria-expanded', String(on));
    handle.setAttribute('aria-label', on ? 'إخفاء أزرار التحكم' : 'إظهار أزرار التحكم');
    if (on) clearTimeout(hideT); else wrap.classList.remove('pv-hshow');
    v.draw();
  }
  handle.onclick = (e) => { e.stopPropagation(); openUi(!wrap.classList.contains('pv-ui')); };
  handle.onpointerdown = (e) => e.stopPropagation();
  v.on('tap', () => { if (!imm()) return; if (wrap.classList.contains('pv-ui')) openUi(false); else showHandle(); });
  let cur = -1;

  const btn = (icon, label, fn, cls = '') => { const b = el('button', 'pv-btn ' + cls); b.type = 'button'; b.innerHTML = icon; b.title = label; b.setAttribute('aria-label', label); b.onclick = fn; bar.append(b); return b; };
  btn(ICON.plus, 'تكبير', () => v.adjust(0, 0, 1.25));
  btn(ICON.minus, 'تصغير', () => v.adjust(0, 0, 0.8));
  btn(ICON.home, 'البداية', () => { const s = tour.scenes[cur]; v.stopMotion(); v.setView(s?.view || { yaw: 0, pitch: 0, fov: 80 }); });
  const bAuto = btn(ICON.play, 'دوران تلقائي', () => v.setAutoRotate(!v.auto));
  const bMotion = btn(ICON.phone, 'تحريك بالجوال', () => v.toggleMotion());
  const bPlanet = btn(ICON.planet, 'كوكب صغير', () => v.setMode(v.mode === 'planet' ? 'normal' : 'planet'));
  const bVR = btn(ICON.vr, 'نظارة الواقع الافتراضي', async () => {
    const on = !v.vr; v.setVR(on); bVR.setAttribute('aria-pressed', on);
    if (on) { await enterFull(); openUi(false); try { await screen.orientation?.lock?.('landscape'); } catch { } if (v.sensor !== 'active') v.toggleMotion(); }
    else exitFull();
  });
  // ملء الشاشة: واجهة المتصفح إن توفرت، وإلا (مثل iPhone الذي لا يدعمها إلا للفيديو) يملأ العارض الشاشة بنفسه
  const fsEl = () => document.fullscreenElement || document.webkitFullscreenElement;
  const isFull = () => fsEl() === wrap || wrap.classList.contains('pv-pseudo');
  const setPseudo = (on) => {
    wrap.classList.toggle('pv-pseudo', on); wrap.classList.toggle('pv-fs', on);
    openUi(false); if (on) showHandle(2500);
    document.documentElement.classList.toggle('pv-lock', on);
    bFull.setAttribute('aria-pressed', on); bFull.title = on ? 'الخروج من ملء الشاشة' : 'ملء الشاشة'; bFull.setAttribute('aria-label', bFull.title);
    v.draw();
  };
  async function enterFull() {
    const req = wrap.requestFullscreen || wrap.webkitRequestFullscreen;
    if (req) { try { await req.call(wrap); if (fsEl() === wrap) return; } catch { } }
    setPseudo(true);
  }
  function exitFull() {
    if (wrap.classList.contains('pv-pseudo')) setPseudo(false);
    if (fsEl()) (document.exitFullscreen || document.webkitExitFullscreen)?.call(document);
  }
  const bFull = btn(ICON.full, 'ملء الشاشة', () => { if (isFull()) exitFull(); else enterFull(); });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && wrap.classList.contains('pv-pseudo')) { setPseudo(false); if (v.vr) { v.setVR(false); bVR.setAttribute('aria-pressed', false); } } });
  if (opts.snapshot !== false) btn(ICON.camera, 'حفظ لقطة من العرض الحالي', async () => {
    try {
      const blob = await v.snapshot(3840, 2160);
      const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = ((tour.scenes[cur]?.name || 'panorama').replace(/[\\/:*?"<>|]+/g, '-')) + '-view.jpg'; a.click();
      setTimeout(() => URL.revokeObjectURL(a.href), 4000);
    } catch { hint.textContent = 'تعذّر حفظ اللقطة في هذا المتصفح.'; }
  });
  if (!('DeviceOrientationEvent' in window)) bMotion.hidden = true;
  v.on('auto', on => bAuto.setAttribute('aria-pressed', on));
  v.on('mode', m => bPlanet.setAttribute('aria-pressed', m === 'planet'));
  v.on('motion', s => { bMotion.setAttribute('aria-pressed', ['request', 'waiting', 'active'].includes(s)); hint.textContent = MOTION_TEXT[s] || MOTION_TEXT.off; });
  v.on('fallback', () => { bar.hidden = true; hint.textContent = 'العرض التفاعلي غير متاح في هذا المتصفح، وهذه الصورة بشكلها المسطّح.'; });
  const onFs = () => {
    const on = fsEl() === wrap;
    const was = imm();
    wrap.classList.toggle('pv-fs', on || wrap.classList.contains('pv-pseudo'));
    if (imm() !== was) { openUi(false); if (imm()) showHandle(2500); }
    bFull.setAttribute('aria-pressed', on || wrap.classList.contains('pv-pseudo'));
    if (!on && !wrap.classList.contains('pv-pseudo') && v.vr) { v.setVR(false); bVR.setAttribute('aria-pressed', false); }
    v.draw();
  };
  document.addEventListener('fullscreenchange', onFs); document.addEventListener('webkitfullscreenchange', onFs);

  v.on('hotspot', (hs, i, b) => {
    if (opts.onHotspot && opts.onHotspot(hs, i, b) === false) return;
    if (hs.type === 'go' && Number.isInteger(hs.to) && tour.scenes[hs.to]) { go(hs.to, { yaw: hs.yaw, pitch: hs.pitch }); return; }
    if (hs.type === 'info') { note.innerHTML = ''; const h = el('b'); h.textContent = hs.label || 'ملاحظة'; const p = el('p'); p.textContent = hs.text || ''; const x = el('button', 'pv-x'); x.type = 'button'; x.textContent = '×'; x.setAttribute('aria-label', 'إغلاق'); x.onclick = () => { note.hidden = true; }; note.append(x, h, p); note.hidden = false; }
  });

  function renderScenes() {
    scenesBar.innerHTML = '';
    scenesBar.hidden = tour.scenes.length < 2 && !opts.alwaysShowScenes;
    tour.scenes.forEach((s, i) => {
      const b = el('button', 'pv-scene' + (i === cur ? ' on' : '')); b.type = 'button';
      if (s.thumb) { const im = el('img'); im.src = s.thumb; im.alt = ''; b.append(im); }
      const t = el('span'); t.textContent = s.name || `مشهد ${i + 1}`; b.append(t);
      b.onclick = () => go(i);
      scenesBar.append(b);
    });
  }
  async function go(i, from) {
    const s = tour.scenes[i]; if (!s) return;
    cur = i; note.hidden = true; renderScenes();
    title.textContent = [tour.title, tour.scenes.length > 1 ? s.name : ''].filter(Boolean).join(' — ');
    title.hidden = !title.textContent;
    box.classList.add('pv-fade');
    try {
      if (v.mode === 'planet') { v.mode = 'normal'; v.emit('mode', 'normal'); }
      await v.setImage(s.src, s.view || { yaw: 0, pitch: 0, fov: 80 });
      v.setHotspots(s.hotspots || []);
    } catch (e) { opts.onError?.(e); }
    box.classList.remove('pv-fade');
    opts.onScene?.(i, s);
  }
  renderScenes();
  if (opts.immersive) setPseudo(true);
  return { viewer: v, go, refresh() { renderScenes(); v.setHotspots(tour.scenes[cur]?.hotspots || []); }, get index() { return cur; }, el: wrap, tour, destroy() { v.destroy(); wrap.remove(); } };
}

let cssDone = false;
function injectCss() {
  if (cssDone || typeof document === 'undefined') return; cssDone = true;
  const s = document.createElement('style'); s.id = 'pv-css';
  s.textContent = `.pv-player{display:grid;gap:8px}.pv-box{position:relative;block-size:clamp(260px,62vh,780px);block-size:clamp(260px,62dvh,780px);border-radius:14px;overflow:hidden;background:#0d0f12;isolation:isolate}
.pv-stage,.pv-canvas,.pv-flat{position:absolute;inset:0;inline-size:100%;block-size:100%}.pv-canvas{display:block;touch-action:none;cursor:grab;outline:none}.pv-canvas:active{cursor:grabbing}.pv-flat{object-fit:contain}
.pv-layer{position:absolute;inset:0;pointer-events:none;overflow:hidden}.pv-spot{position:absolute;inset-block-start:0;inset-inline-start:0;left:0;right:auto;pointer-events:auto;display:flex;align-items:center;gap:6px;border:0;background:none;padding:0;cursor:pointer;color:#fff;font:600 13px/1.3 system-ui,sans-serif;filter:drop-shadow(0 2px 4px rgba(0,0,0,.6))}
.pv-spot svg{inline-size:38px;block-size:38px;background:rgba(15,118,110,.82);border-radius:50%;padding:6px;border:2px solid #fff;transition:transform .15s}.pv-spot.info svg{background:rgba(219,39,119,.85)}.pv-spot:hover svg,.pv-spot:focus-visible svg{transform:scale(1.15)}
.pv-lab{background:rgba(0,0,0,.62);padding:3px 8px;border-radius:6px;white-space:nowrap;max-inline-size:220px;overflow:hidden;text-overflow:ellipsis}
.pv-title{position:absolute;inset-block-start:10px;inset-inline-start:10px;background:rgba(0,0,0,.55);color:#fff;padding:4px 10px;border-radius:8px;font:600 14px system-ui,sans-serif;pointer-events:none;max-inline-size:70%}
.pv-note{position:absolute;inset-block-end:12px;inset-inline:12px;max-inline-size:440px;background:rgba(18,20,24,.92);color:#fff;border-radius:10px;padding:12px 14px;font:14px/1.6 system-ui,sans-serif}.pv-note p{margin:4px 0 0;white-space:pre-wrap}.pv-x{float:left;border:0;background:none;color:#fff;font-size:22px;cursor:pointer;line-height:1}
.pv-bar{display:flex;flex-wrap:wrap;gap:6px}.pv-btn{min-inline-size:44px;min-block-size:44px;border-radius:10px;border:1px solid rgba(127,127,127,.35);background:var(--pv-btn,#1f2328);color:var(--pv-fg,#f4f2ec);display:inline-flex;align-items:center;justify-content:center;cursor:pointer}.pv-btn[aria-pressed=true]{background:#0f766e;border-color:#0f766e;color:#fff}.pv-btn:focus-visible{outline:2px solid #14b8a6;outline-offset:2px}
.pv-hint{margin:0;font:13px/1.5 system-ui,sans-serif;opacity:.75}.pv-scenes{display:flex;gap:8px;overflow-x:auto;padding-block-end:4px}.pv-scene{flex:0 0 auto;display:grid;gap:4px;inline-size:132px;padding:4px;border-radius:10px;border:2px solid transparent;background:rgba(127,127,127,.12);color:inherit;cursor:pointer;font:13px system-ui,sans-serif;text-align:center}.pv-scene.on{border-color:#0f766e}.pv-scene img{inline-size:100%;aspect-ratio:2/1;object-fit:cover;border-radius:6px;display:block}.pv-scene span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.pv-fade .pv-canvas{opacity:.35;transition:opacity .2s}
.pv-player{position:relative}.pv-handle{display:none}
.pv-player.pv-fs{display:block;background:#000;padding:0}.pv-fs .pv-box{position:absolute;inset:0;block-size:auto!important;min-block-size:0;border-radius:0}
.pv-player.pv-pseudo{position:fixed;inset:0;z-index:2147483000;inline-size:100vw;block-size:100vh;block-size:100dvh}
.pv-fs .pv-hint{display:none}.pv-fs:not(.pv-ui) .pv-bar,.pv-fs:not(.pv-ui) .pv-scenes,.pv-fs:not(.pv-ui) .pv-title{display:none}
.pv-fs .pv-bar{position:absolute;z-index:6;inset-inline:0;inset-block-end:max(12px,env(safe-area-inset-bottom));justify-content:center;padding:0 60px}
.pv-fs .pv-btn{--pv-btn:rgba(20,22,26,.72);--pv-fg:#fff;border-color:rgba(255,255,255,.25);backdrop-filter:blur(6px)}
.pv-fs .pv-scenes{position:absolute;z-index:6;inset-inline:12px 56px;inset-block-start:calc(max(10px,env(safe-area-inset-top)) + 40px);background:rgba(15,17,20,.72);border-radius:12px;padding:6px;color:#fff}
.pv-fs .pv-title{inset-block-start:max(10px,env(safe-area-inset-top))}
.pv-fs.pv-hshow .pv-handle,.pv-fs.pv-ui .pv-handle{display:flex}
.pv-handle{position:absolute;z-index:7;top:50%;right:max(6px,env(safe-area-inset-right));transform:translateY(-50%);inline-size:34px;block-size:64px;align-items:center;justify-content:center;border:1px solid rgba(255,255,255,.3);border-radius:12px;background:rgba(15,17,20,.6);color:#fff;cursor:pointer;backdrop-filter:blur(6px);animation:pvIn .2s ease}
.pv-ui .pv-handle svg{transform:scaleX(-1)}@keyframes pvIn{from{opacity:0}to{opacity:1}}
html.pv-lock,html.pv-lock body{overflow:hidden!important;overscroll-behavior:none}
@media (max-width:599px){.pv-box{block-size:clamp(240px,52dvh,520px)}.pv-lab{max-inline-size:140px}}`;
  document.head.append(s);
}
