// Arte dos estudos: cidades desenhadas a pincel, retratos tratados e vitrais. Tudo em canvas.
const W = 1280, H = 800;
const rand = seed => () => { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const rgb = h => [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16)];
const canvas = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };

class Scene {
  constructor(seed, pal) { this.c = canvas(W, H); this.g = this.c.getContext('2d', { willReadFrequently: true }); this.r = rand(seed); this.pal = pal.map(p => '#' + p); }
  u(a, b) { return a + (b - a) * this.r(); }
  path(p, t) { const g = this.g; g.fillStyle = this.pal[t]; g.beginPath(); p.forEach((q, i) => i ? g.lineTo(q[0], q[1]) : g.moveTo(q[0], q[1])); g.closePath(); g.fill(); }
  poly(p, t, j = 1.5) {
    const o = [];
    p.forEach(([x, y], i) => { const [a, b] = p[(i + 1) % p.length], n = Math.max(1, Math.hypot(a - x, b - y) / 24 | 0); for (let k = 0; k < n; k++) o.push([x + (a - x) * k / n + this.u(-j, j), y + (b - y) * k / n + this.u(-j, j)]); });
    this.path(o, t);
  }
  rect(x, y, w, h, t, j = 1.5) { this.poly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]], t, j); }
  ell(x, y, r, t, ry = r) { const g = this.g; g.fillStyle = this.pal[t]; g.beginPath(); g.ellipse(x, y, Math.max(.1, r), Math.max(.1, ry), 0, 0, 7); g.fill(); }
  line(x, y, a, b, w, t) { const g = this.g; g.strokeStyle = this.pal[t]; g.lineWidth = w; g.lineCap = 'round'; g.beginPath(); g.moveTo(x, y); g.lineTo(a, b); g.stroke(); }
  stroke(x, y, a, b, w, t) { // pincelada que afina nas pontas
    const n = Math.atan2(b - y, a - x) + Math.PI / 2, m = this.u(.35, .65), mx = x + (a - x) * m, my = y + (b - y) * m, dx = Math.cos(n) * w / 2, dy = Math.sin(n) * w / 2, g = this.g;
    g.fillStyle = this.pal[t]; g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(mx + dx * 2, my + dy * 2, a, b); g.quadraticCurveTo(mx - dx * 2, my - dy * 2, x, y); g.fill();
  }
  sky(mx, my, mr, b = [3, 2, 1]) {
    this.g.fillStyle = this.pal[b[2]]; this.g.fillRect(0, 0, W, H);
    [5.2, 3.2].forEach((k, i) => { const p = []; for (let a = 0; a < 40; a++) { const R = mr * k * this.u(.86, 1.12), q = a / 40 * 2 * Math.PI; p.push([mx + Math.cos(q) * R * 1.35, my + Math.sin(q) * R]); } this.poly(p, b[1 - i], 3); });
    this.ell(mx, my, mr, 5);
    for (let i = 0; i < 6; i++) this.ell(mx + this.u(-.6, .6) * mr, my + this.u(-.6, .6) * mr, mr * this.u(.05, .16), 4);
    for (let i = 0; i < 30; i++) { const y = this.u(0, H * .6), x = this.u(-100, W); this.stroke(x, y, x + this.u(140, 460), y + this.u(-14, 14), this.u(3, 14), [0, 1, 1, 2][this.r() * 4 | 0]); }
  }
  win(x, y, w, h, t = 6) { const g = this.g; g.fillStyle = this.pal[t]; g.beginPath(); g.moveTo(x, y + h); g.lineTo(x, y); g.quadraticCurveTo(x + w * .1, y - w * .6, x + w / 2, y - w * .95); g.quadraticCurveTo(x + w * .9, y - w * .6, x + w, y); g.lineTo(x + w, y + h); g.fill(); }
  cross(x, y, h, t) { this.rect(x - 1.6, y - h, 3.2, h, t, .3); this.rect(x - h * .25, y - h * .72, h * .5, 3.2, t, .3); }
  spire(x, b, w, h, t, lit = true, side = null) {
    const y = b - h * .55; this.rect(x - w / 2, y, w, h * .55, t); this.poly([[x - w * .62, y + 4], [x - w * .1, b - h * .88], [x, b - h], [x + w * .1, b - h * .88], [x + w * .62, y + 4]], t);
    if (side != null) { this.poly([[x + w * .14, b], [x + w * .17, y], [x + w / 2, y], [x + w / 2, b]], side, 2); this.poly([[x + w * .14, y + 3], [x + 1, b - h + 8], [x + w * .6, y + 3]], side, 1); }
    this.cross(x, b - h + 3, Math.max(14, h * .09), t);
    if (lit) for (let k = 0; k < Math.max(1, h * .55 / 85 | 0); k++) this.win(x - w * .1, y + 34 + k * 74, w * .2, 24);
  }
  house(x, b, w, h, t, side = null, lit = .5) {
    const p = this.u(.25, .75); this.poly([[x, b], [x, b - h * .55], [x + w * p, b - h], [x + w, b - h * .55], [x + w, b]], t);
    if (side != null) this.poly([[x + w * p, b - h + 5], [x + w, b - h * .55], [x + w, b], [x + w * .74, b], [x + w * .72, b - h * .5]], side);
    if (this.r() < .4) this.rect(x + w * .2, b - h * .98, w * .1, h * .4, t);
    if (this.r() < lit) this.win(x + w * this.u(.2, .6), b - h * .38, w * .13, h * .14);
  }
  row(b, a, z, t, side = null, lit = .4, x0 = -40, x1 = W + 40, sp = .18) {
    for (let x = x0; x < x1;) { const w = this.u(50, 105), h = this.u(a, z); this.r() < sp ? this.spire(x + w / 2, b, w * .5, h * 1.8, t, this.r() < lit, side) : this.house(x, b, w, h, t, side, lit); x += w * this.u(.72, .98); }
    this.rect(x0, b - 6, x1 - x0, H, t);
  }
  ground(y, t, hatch) {
    const p = [[-20, y]]; for (let x = 0; x < W + 60; x += 60) p.push([x, y + this.u(-12, 12)]); p.push([W + 40, H + 20], [-20, H + 20]); this.poly(p, t);
    for (let i = 0; i < 70; i++) { const v = y + 8 + this.r() ** 1.4 * (H - y), x = this.u(-60, W); this.stroke(x, v, x + this.u(50, 260), v + this.u(-5, 5), this.u(2, 8), hatch); }
  }
  tree(x, y, h, t, a = -Math.PI / 2, w = h * .13, d = 6) { const p = x + Math.cos(a) * h, q = y + Math.sin(a) * h; this.line(x, y, p, q, Math.max(.8, w), t); if (d) for (let i = 0; i < (d > 1 ? 2 : 3); i++) this.tree(p, q, h * this.u(.55, .78), t, a + this.u(-.75, .75), w * .62, d - 1); }
  crow(x, y, w, t = 0) { this.path([[x - w, y - w * .3], [x - w * .35, y - w * .25], [x, y + w * .1], [x + w * .4, y - w * .35], [x + w, y - w * .2], [x + w * .3, y - w * .02], [x, y + w * .3], [x - w * .3, y + w * .02]], t); }
  crows(n, x, y, sx, sy) { for (let i = 0; i < n; i++) this.crow(x + (this.r() + this.r() - 1) * sx * 1.6, y + (this.r() + this.r() - 1) * sy * 1.6, this.u(9, 28)); }
  graves(y, n, t) { for (let i = 0; i < n; i++) { const x = this.u(0, W), h = this.u(26, 62); if (this.r() < .5) this.cross(x, y + this.u(6, 40), h * 1.3, t); else { this.rect(x, y - h * .5, h * .55, h + 30, t); this.ell(x + h * .275, y - h * .5, h * .27, t); } } }
  end(n = 90) { for (let i = 0; i < n; i++) this.ell(this.u(0, W), this.u(0, H), this.r() ** 4 * 5 + .6, [0, 0, 1, 3][this.r() * 4 | 0]); return this.c; }
}

const PLACES = {
  vila(p) {
    const s = new Scene(4, p); s.sky(930, 210, 92); s.row(520, 90, 170, 1, null, .25); s.row(590, 110, 200, 0, 1, .5, 180, 1120, .12); s.spire(640, 600, 96, 430, 0, true, 1);
    s.rect(60, 520, 1160, 150, 1); for (let x = 60; x < 1210; x += 44) s.rect(x, 500, 24, 26, 1);
    for (let i = 0; i < 130; i++) { const x = s.u(70, 1190), y = s.u(535, 640); s.stroke(x, y, x + 34, y + 2, 3, 2); }
    for (const x of [70, 420, 860, 1210]) { s.rect(x - 52, 450, 104, 220, 0); s.rect(x + 14, 452, 38, 218, 1); for (let k = 0; k < 4; k++) s.rect(x - 56 + k * 30, 430, 18, 26, 0); s.win(x - 20, 520, 14, 26); }
    s.rect(560, 540, 160, 130, 0); s.win(598, 600, 84, 80); for (let k = 0; k < 5; k++) s.rect(604 + k * 17, 530, 4, 150, 0, .4);
    s.ground(660, 0, 1); s.poly([[590, 664], [692, 664], [900, 810], [380, 810]], 2, 4); for (let i = 0; i < 34; i++) { const y = s.u(676, 800), k = (y - 664) / 146, x = s.u(590 - 200 * k, 692 + 160 * k); s.stroke(x, y, x + 60, y + 3, 5, 1); }
    s.tree(110, 720, 120, 0); s.graves(740, 10, 0); return s.end();
  },
  porto(p) {
    const s = new Scene(9, p); s.sky(330, 230, 76); s.row(500, 70, 140, 1, null, .4, 560); s.poly([[1030, 118], [-40, 30], [-40, 150]], 3, 2);
    s.rect(1020, 170, 84, 360, 0); s.rect(1064, 172, 40, 356, 1); s.rect(1004, 150, 116, 26, 0); s.rect(1028, 96, 68, 56, 6); s.poly([[1012, 100], [1062, 44], [1112, 100]], 0); s.rect(-20, 495, W + 40, 330, 1);
    for (let i = 0; i < 170; i++) { const y = 505 + s.r() * 300, x = s.u(-50, W); s.stroke(x, y, x + s.u(50, 260), y + 2, s.u(2, 9), [0, 0, 2][s.r() * 3 | 0]); }
    for (let i = 0; i < 28; i++) { const y = 505 + s.r() * 200; s.stroke(330 - 70 * s.r(), y, 345 + 90 * s.r(), y, 6, 5); }
    for (const [x, b, k] of [[610, 560, .72], [240, 600, 1], [870, 660, 1.15]]) {
      s.poly([[x - 160 * k, b - 46 * k], [x + 170 * k, b - 60 * k], [x + 120 * k, b + 34 * k], [x - 110 * k, b + 34 * k]], 0, 2);
      for (const [m, h] of [[-70, 250], [20, 320], [95, 220]]) { s.rect(x + m * k, b - h * k, 6 * k, h * k, 0, .6); for (const q of [.45, .72]) s.rect(x + (m - 46) * k, b - h * k * q, 98 * k, 4 * k, 0, .6); s.poly([[x + (m - 40) * k, b - h * k * .7], [x + (m + 44) * k, b - h * k * .7], [x + (m + 30) * k, b - h * k * .5], [x + (m + 4) * k, b - h * k * .56], [x + (m - 34) * k, b - h * k * .47]], 1, 4); }
      s.win(x - 130 * k, b - 16 * k, 12 * k, 10 * k);
    }
    for (let x = 30; x < W; x += 120) s.rect(x, 690 + s.u(-10, 20), 18, 130, 0); s.rect(-20, 730, W + 40, 24, 0); return s.end();
  },
  ponte(p) {
    const s = new Scene(15, p); s.sky(650, 190, 110); s.row(440, 60, 130, 1, null, .3, -40, 420, .3); s.row(430, 60, 120, 1, null, .3, 880, W + 60, .3);
    s.rect(230, 450, 820, 260, 1); for (let i = 0; i < 130; i++) { const x = s.u(240, 1020), y = s.u(470, 640); s.stroke(x, y, x + 26, y + 2, 3, 0); }
    for (let k = 0; k < 4; k++) { const x = 330 + k * 205; s.ell(x, 650, 82, 2, 132); s.rect(x - 82, 650, 164, 180, 2); } s.rect(200, 430, 880, 34, 0); for (let x = 210; x < 1070; x += 46) s.rect(x, 408, 26, 26, 0);
    for (let i = 0; i < 70; i++) { const y = s.u(716, 800), x = s.u(260, 960); s.stroke(x, y, x + 130, y, 6, [0, 1, 3][s.r() * 3 | 0]); }
    s.poly([[-20, 420], [300, 450], [380, 820], [-20, 820]], 0, 5); s.poly([[W + 20, 410], [990, 440], [900, 820], [W + 20, 820]], 0, 5);
    for (const x of [240, 640, 1040]) s.spire(x, 432, 66, 210, 0, true, 1); s.tree(90, 560, 130, 0); s.tree(1210, 560, 110, 0); s.crows(28, 650, 210, 380, 130); return s.end();
  },
  mosteiro(p) {
    const s = new Scene(22, p); s.sky(260, 180, 70); s.poly([[-20, 640], [180, 560], [330, 590], [520, 400], [700, 360], [980, 370], [1120, 520], [W + 20, 600], [W + 20, 820], [-20, 820]], 1, 7);
    s.poly([[420, 820], [560, 430], [720, 380], [780, 820]], 0, 7); s.poly([[860, 820], [960, 400], [1060, 480], [1140, 820]], 0, 7); for (let i = 0; i < 90; i++) { const x = s.u(300, 1200), y = s.u(520, 780); s.stroke(x, y, x + s.u(-24, 24), y + s.u(40, 120), 7, [0, 2][s.r() * 2 | 0]); }
    for (let k = 0; k < 30; k++) { const f = k / 30; s.ell(840 + 260 * f + s.u(-20, 20), 190 - 170 * f + s.u(-18, 18), 16 + 60 * f, k % 3 ? 1 : 0); }
    s.rect(590, 290, 380, 100, 0); s.rect(820, 292, 150, 98, 1); for (let x = 620; x < 960; x += 44) s.win(x, 330, 14, 30); s.poly([[580, 296], [640, 236], [930, 236], [984, 296]], 0); for (const [x, h] of [[600, 240], [780, 330], [960, 230]]) s.spire(x, 392, 66, h, 0, true, 1);
    s.tree(160, 650, 130, 0); s.tree(1200, 610, 90, 0); s.graves(740, 8, 0); return s.end(140);
  },
  minas(p) {
    const s = new Scene(31, p); s.sky(1010, 190, 64); s.poly([[-20, 560], [170, 330], [300, 400], [470, 190], [640, 380], [800, 300], [1010, 520], [W + 20, 430], [W + 20, 820], [-20, 820]], 1, 7);
    s.poly([[470, 190], [560, 330], [500, 400], [600, 560], [300, 600], [420, 360]], 2, 6); s.poly([[470, 190], [430, 262], [480, 250], [520, 285]], 5, 3); s.poly([[-20, 620], [420, 520], [760, 560], [W + 20, 600], [W + 20, 820], [-20, 820]], 0, 6);
    s.ell(470, 640, 108, 1, 130); s.rect(362, 640, 216, 120, 1); s.ell(470, 650, 80, 6, 100); s.rect(390, 650, 160, 110, 6); s.ell(470, 672, 70, 0, 96); s.rect(400, 670, 140, 100, 0); for (const x of [360, 566]) s.rect(x, 540, 20, 220, 0); s.rect(344, 524, 256, 26, 0);
    s.line(880, 640, 960, 250, 11, 0); s.line(1060, 640, 980, 250, 11, 0); for (let y = 330; y < 620; y += 62) { const f = (y - 250) / 390; s.line(960 - 80 * f, y, 980 + 80 * f, y + 40, 5, 0); s.line(960 - 80 * f, y, 980 + 80 * f, y, 5, 0); }
    s.ell(970, 250, 48, 0); s.ell(970, 250, 36, 2); s.rect(936, 247, 68, 6, 0); s.rect(967, 216, 6, 68, 0); s.row(660, 60, 110, 0, 1, .6, 1060, W + 60, 0); s.ground(752, 0, 2); s.tree(140, 640, 100, 0); return s.end();
  },
  catedral(p) {
    const s = new Scene(40, p); s.sky(640, 250, 190); s.row(640, 70, 150, 1, null, .3); for (const [x, h, w] of [[330, 420, 80], [950, 420, 80], [470, 640, 130], [810, 640, 130]]) s.spire(x, 690, w, h, 0, true, 1);
    s.poly([[540, 700], [540, 330], [640, 190], [740, 330], [740, 700]], 0); s.cross(640, 196, 64, 0); s.rose(640, 400, 62);
    for (const [r, t] of [[76, 1], [62, 0], [48, 6]]) s.win(640 - r * .7, 560 + (76 - r), r * 1.4, 160, t); s.rect(637, 530, 6, 180, 0); for (const x of [440, 500, 780, 840]) s.win(x - 12, 520, 20, 70);
    s.ground(690, 0, 1); for (let k = 0; k < 7; k++) s.rect(540 - k * 34, 694 + k * 15, 200 + k * 68, 10, k % 2 ? 2 : 1); s.graves(716, 16, 0); s.tree(120, 740, 150, 0); s.tree(1180, 740, 140, 0); s.crows(18, 640, 150, 460, 100); return s.end();
  },
  menu(p) {
    const s = new Scene(57, p); s.sky(500, 220, 130); s.row(500, 70, 160, 1, null, .25); s.row(600, 110, 230, 0, 1, .55, -40, W + 40, .22); s.spire(150, 610, 64, 320, 0, true, 1); s.spire(352, 610, 64, 320, 0, true, 1); s.spire(250, 610, 110, 500, 0, true, 1);
    s.ground(640, 0, 1); s.graves(690, 18, 0); s.tree(60, 760, 170, 0); s.tree(700, 720, 110, 0); s.crows(14, 560, 240, 260, 130); return s.end();
  },
};
Scene.prototype.rose = function (x, y, r) { this.ell(x, y, r * 1.12, 1); this.ell(x, y, r, 6); for (let k = 0; k < 8; k++) { const a = k / 8 * Math.PI; this.line(x + Math.cos(a) * r, y + Math.sin(a) * r, x - Math.cos(a) * r, y - Math.sin(a) * r, 5, 0); } this.ell(x, y, r * .28, 0); this.ell(x, y, r * .16, 6); };

// Mapa do condado, a nanquim, para a escolha de missões da direção A.
function countyMap(pal, spots) {
  const s = new Scene(88, pal), g = s.g; g.fillStyle = s.pal[1]; g.fillRect(0, 0, W, H);
  const coast = [[-20, 250], [90, 275], [150, 345], [120, 430], [215, 500], [190, 590], [300, 655], [420, 640], [520, 710], [700, 690], [820, 745], [960, 720], [1100, 820], [W + 30, 830], [W + 30, -30], [-20, -30]];
  for (let k = 5; k > 0; k--) { g.lineWidth = 2; g.save(); g.translate(-k * 7, k * 8); g.strokeStyle = s.pal[2]; g.globalAlpha = 1 - k * .16; g.beginPath(); coast.forEach((q, i) => i ? g.lineTo(...q) : g.moveTo(...q)); g.stroke(); g.restore(); }
  s.poly(coast, 2, 6);
  for (let i = 0; i < 260; i++) { const x = s.u(140, W), y = s.u(0, 640); if (g.getImageData(x, y, 1, 1).data[0] > 50) s.stroke(x, y, x + s.u(20, 90), y + s.u(-6, 6), s.u(1, 5), s.r() < .5 ? 1 : 3); }
  const hill = (x, y, h) => { s.poly([[x - h * .9, y], [x - h * .2, y - h * .8], [x, y - h], [x + h * .3, y - h * .6], [x + h, y]], 1, 2); s.poly([[x, y - h], [x + h * .3, y - h * .6], [x + h, y], [x + h * .2, y], [x + h * .05, y - h * .5]], 0, 2); };
  for (let i = 0; i < 26; i++) hill(s.u(560, 860), 70 + i * 5.5, s.u(30, 72)); for (let i = 0; i < 12; i++) hill(s.u(60, 300), 60 + i * 8, s.u(24, 48));
  for (let i = 0; i < 46; i++) { const x = s.u(330, 560), y = s.u(430, 600); s.line(x, y, x, y + 14, 2, 0); s.poly([[x - 9, y + 4], [x, y - 22], [x + 9, y + 4]], 0, 1); }
  g.lineWidth = 5; g.strokeStyle = s.pal[0]; g.beginPath(); g.moveTo(470, 60); g.bezierCurveTo(430, 200, 560, 300, 470, 400); g.bezierCurveTo(400, 480, 280, 500, 205, 560); g.stroke(); g.lineWidth = 2; g.strokeStyle = s.pal[3]; g.stroke();
  g.setLineDash([2, 13]); g.lineCap = 'round'; g.lineWidth = 5; g.strokeStyle = s.pal[5]; g.beginPath(); spots.forEach(([x, y], i) => { if (!i) g.moveTo(x, y); else { const [a, b] = spots[i - 1]; g.quadraticCurveTo((a + x) / 2 + (i % 2 ? 46 : -46), (a, b + y) / 2 + 20, x, y); } }); g.stroke(); g.setLineDash([]);
  return s.end(120);
}

// Retratos: 256 px ampliados e reduzidos a camadas chapadas, para a tinta voltar a ter borda.
const load = src => new Promise(r => { const i = new Image(); i.onload = () => r(i); i.src = src; });
function layers(img, size) { const c = canvas(size, size), g = c.getContext('2d', { willReadFrequently: true }); g.imageSmoothingQuality = 'high'; g.filter = `blur(${size / 256 * .7}px)`; g.drawImage(img, 0, 0, size, size); g.filter = 'none'; return [c, g, g.getImageData(0, 0, size, size)]; }
function inkPortrait(img, size = 1000) {
  const [c, g, d] = layers(img, size), a = d.data, cut = [22, 34, 50, 72, 100, 134, 172, 255], val = [7, 22, 44, 68, 100, 140, 186, 226];
  for (let i = 0; i < a.length; i += 4) { const l = a[i] * .3 + a[i + 1] * .59 + a[i + 2] * .11; let k = 0; while (l > cut[k]) k++; const t = k ? Math.min(1, Math.max(0, (l - cut[k - 1]) / 3.5)) : 1, v = k ? val[k - 1] + (val[k] - val[k - 1]) * t : val[0], f = v / Math.max(l, 6); a[i] = a[i] * f * 1.04; a[i + 1] *= f; a[i + 2] *= f * .94; }
  g.putImageData(d, 0, 0); return c;
}
function posterPortrait(img, pal, size = 1000) {
  const [c, g, d] = layers(img, size), a = d.data, P = pal.map(rgb), cut = [33, 56, 92, 138];
  for (let i = 0; i < a.length; i += 4) { const l = a[i] * .3 + a[i + 1] * .59 + a[i + 2] * .11, red = a[i] - (a[i + 1] + a[i + 2]) / 2; let k = 0; while (k < 4 && l > cut[k]) k++; const lo = P[Math.max(0, k - 1)], hi = P[k], t = k ? Math.min(1, (l - cut[k - 1]) / 3) : 1, u = l > 24 && l < 122 ? Math.min(1, Math.max(0, (red - 40) / 6)) : 0; for (let q = 0; q < 3; q++) { const v = lo[q] + (hi[q] - lo[q]) * t; a[i + q] = v + (P[5][q] - v) * u; } }
  g.putImageData(d, 0, 0); return c;
}
// Vitral: agrupa a imagem em cacos por cor e posição e põe o chumbo entre eles.
function glass(src, w, h, step, { weight = 1.6, lead = 2, seed = 3, soft = 3 } = {}) {
  const c = canvas(w, h), g = c.getContext('2d', { willReadFrequently: true }); g.filter = `blur(${soft}px)`; g.drawImage(src, 0, 0, w, h); g.filter = 'none';
  const d = g.getImageData(0, 0, w, h), a = d.data, r = rand(seed), nx = Math.ceil(w / step), ny = Math.ceil(h / step), n = nx * ny, C = new Float32Array(n * 5), k2 = (weight * 62 / step) ** 2, L = new Int32Array(w * h);
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) { const x = Math.min(w - 1, (i + .5 + (r() - .5) * .9) * step | 0), y = Math.min(h - 1, (j + .5 + (r() - .5) * .9) * step | 0), p = (y * w + x) * 4, q = (j * nx + i) * 5; C.set([a[p], a[p + 1], a[p + 2], x, y], q); }
  const assign = s => { for (let y = 0; y < h; y += s) for (let x = 0; x < w; x += s) { const p = (y * w + x) * 4, ci = x / step | 0, cj = y / step | 0; let best = 1e18, b = 0; for (let j = Math.max(0, cj - 2); j <= Math.min(ny - 1, cj + 2); j++) for (let i = Math.max(0, ci - 2); i <= Math.min(nx - 1, ci + 2); i++) { const q = (j * nx + i) * 5, e = (a[p] - C[q]) ** 2 + (a[p + 1] - C[q + 1]) ** 2 + (a[p + 2] - C[q + 2]) ** 2 + k2 * ((x - C[q + 3]) ** 2 + (y - C[q + 4]) ** 2); if (e < best) { best = e; b = j * nx + i; } } L[y * w + x] = b; } };
  for (let it = 0; it < 5; it++) { assign(4); const S = new Float64Array(n * 6); for (let y = 0; y < h; y += 4) for (let x = 0; x < w; x += 4) { const p = (y * w + x) * 4, q = L[y * w + x] * 6; S[q] += a[p]; S[q + 1] += a[p + 1]; S[q + 2] += a[p + 2]; S[q + 3] += x; S[q + 4] += y; S[q + 5]++; } for (let i = 0; i < n; i++) if (S[i * 6 + 5]) for (let q = 0; q < 5; q++) C[i * 5 + q] = S[i * 6 + q] / S[i * 6 + 5]; }
  assign(1); const tint = Float32Array.from({ length: n }, () => .84 + r() * .4), slope = Float32Array.from({ length: n }, () => r() * 6.28);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const i = y * w + x, l = L[i], q = l * 5, f = tint[l] * (1 + .2 * ((x - C[q + 3]) * Math.cos(slope[l]) + (y - C[q + 4]) * Math.sin(slope[l])) / step); for (let z = 0; z < 3; z++) a[i * 4 + z] = C[q + z] * f; }
  g.putImageData(d, 0, 0); // chumbo, suavizado por cima
  const e = canvas(w, h), eg = e.getContext('2d'), ed = eg.createImageData(w, h); for (let y = 0; y < h - 1; y++) for (let x = 0; x < w - 1; x++) { const i = y * w + x; if (L[i] !== L[i + 1] || L[i] !== L[i + w]) { ed.data[i * 4] = 13; ed.data[i * 4 + 1] = 10; ed.data[i * 4 + 2] = 15; ed.data[i * 4 + 3] = 255; } } eg.putImageData(ed, 0, 0);
  for (let i = 0; i < 12; i++) { const q = i / 12 * 6.283; g.drawImage(e, Math.cos(q) * lead, Math.sin(q) * lead); } g.drawImage(e, 0, 0); return c;
}
const INK = ['0b090b', '1d191b', '39302d', '5b4a41', 'a8977d', 'd9cbb0', 'e0792a'];
const POSTER = { menu: ['10201f', '17403b', '236158', '3f8a78', 'c9b98c', 'efe2c0', 'e2572b'], vila: ['10201f', '17403b', '236158', '3f8a78', 'c9b98c', 'efe2c0', 'e2572b'], porto: ['0f1a24', '173246', '24536b', '4a8494', 'c9b98c', 'efe2c0', 'e2572b'], ponte: ['1d1714', '3a2a22', '6b4530', 'a66a3c', 'd3bb8a', 'efe2c0', 'e2572b'], mosteiro: ['1c1210', '46201b', '7c2f25', 'b4482f', 'd3bb8a', 'efe2c0', 'f0a23a'], minas: ['161a14', '2b3526', '4d5a38', '7f8650', 'cdbf8c', 'efe2c0', 'e2572b'], catedral: ['180f16', '35192b', '5f2340', '923350', 'd3b18a', 'efe2c0', 'f0a23a'] };
const GLASS = { menu: ['0d1030', '1d2c6b', '2f5aa8', '4b8fc4', 'f0c65a', 'fff0b4', 'ffae2e'], vila: ['0d1030', '1d2c6b', '2f5aa8', '4b8fc4', 'f0c65a', 'fff0b4', 'ffae2e'], porto: ['07202a', '0d4756', '18808a', '49b8a8', 'f1d27a', 'fff3c4', 'ff8f3a'], ponte: ['1a0f2e', '3d1f63', '6f3b96', 'b066b4', 'f2c078', 'fff0cf', 'ffb02e'], mosteiro: ['230b12', '5c1420', 'a3262b', 'd8632f', 'f5b04a', 'ffe9b0', 'ffd24a'], minas: ['0b1c18', '164838', '2c7d55', '79ad5a', 'e6d27a', 'fff6cc', 'ffa62e'], catedral: ['12081c', '36113f', '741a4c', 'b82c48', 'f08a4a', 'ffe2a8', 'ffc83a'] };
const POSTER_HERO = { priest: ['10201f', '1f433e', '2f7568', 'c9b98c', 'efe2c0', 'd94a26'], bishop: ['2a0f0e', '5a1d17', 'a8371f', 'e0a65a', 'f6e6bf', 'd94a26'], pyro: ['171326', '3a2442', '8a3350', 'e08a52', 'f6dfb8', 'ee5a2c'] };
const GLASS_HERO = { priest: ['10244a', '1f4d86', '3f86b8', 'a9cfc8', 'fff0c0', 'c8342c'], bishop: ['3a1548', '7a2a58', 'b8603a', 'eec05a', 'fff2c8', 'd02a30'], pyro: ['4a1016', '9a241e', 'd65a24', 'f7ae4a', 'ffeab4', 'f0301e'] };

const cache = {};
async function art(id) { // ex.: ink/vila, poster/priest, glass/menu
  if (cache[id]) return cache[id]; const [style, name] = id.split('/');
  return cache[id] = (async () => {
    if (name in PORTRAITS) { const img = await load(PORTRAITS[name]); if (style === 'ink') return inkPortrait(img); if (style === 'poster') return posterPortrait(img, POSTER_HERO[name]); const tint = posterPortrait(img, GLASS_HERO[name], 800); if (style === 'tint') return tint; const c = glass(tint, 800, 800, 50, { weight: .8, lead: 1.6, soft: 2 }); const g = c.getContext('2d'); g.globalAlpha = .62; g.drawImage(tint, 0, 0); return c; }
    if (name === 'map') return countyMap(INK, SPOTS);
    if (style === 'ink') return PLACES[name](INK); if (style === 'poster') return PLACES[name](POSTER[name]);
    return glass(PLACES[name](GLASS[name]), 1024, 640, name === 'menu' ? 30 : 38, { weight: 1.2, lead: 1.5, soft: 1.5 });
  })();
}
