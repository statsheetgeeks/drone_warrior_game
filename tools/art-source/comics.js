// The panels of the comic pages in the story. Each panel is a small 3D scene with the game's own drones and robots,
// inked like a comic: flat colors, dots for the shade, and black outlines. The words are not in the pictures; the
// game writes them on top (scripts/comics.gd). render.mjs saves each panel to art/comics.
// As in models.js, forward is -Z. The camera mostly stands at -Z and looks back, so +x is on the LEFT of the picture.
const { THREE, M, glow, mats, add, box, cyl, ring, slab, mirror, MODELS, walker, thigh, shin, foot, claw } = window.kit;
const PI = Math.PI, V = (x, y, z) => new THREE.Vector3(x, y, z);
let seed = 1; const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647, R = (a, b) => a + rnd() * (b - a);
Object.assign(mats, {
  skin: M(0xb9794f), hair: M(0x2b2430), white: M(0xffffff), brick: M(0xc8553d), roofA: M(0x7a3b3b), roofB: M(0x3f5a63), cream: M(0xf0dcb4), sage: M(0xa9bd8f), sky: M(0x86b7cf),
  grass: M(0x6da04a), road: M(0x565a6b), line: M(0xf4e9c8), sand: M(0xe28a4a), mesa: M(0xc65f33), mesa2: M(0xe9a35f), deck: M(0x5e7480), sea: M(0x1f6f86), boxA: M(0xd9573a), boxB: M(0x2f9c97), boxC: M(0xe3ab35), junk: M(0x8a6a55), junk2: M(0x6d5a5e),
  wall: M(0x55506b), wall2: M(0x3c3850), floor: M(0x8b7f93), night: M(0x4a3550), window: glow(0xffd86a), pane: glow(0x2ad9e6), glass: M(0x123447), jacket: M(0x2d4a7c), smoke: M(0xd9d2cf), soot: M(0x6b6470), fireA: glow(0xfff2a8), fireB: glow(0xffb52e), fireC: glow(0xf2601d),
});

// ---- Things to put in a scene

const G = (...kids) => { const g = new THREE.Group(); g.add(...kids); return g; };
const made = f => { const g = new THREE.Group(); f(g); return g; };
const drone = n => MODELS[n](true);
const limb = (g, m, a, b, k = 1) => { m.position.copy(a).add(b).multiplyScalar(.5); m.lookAt(b); m.scale.set(k, k, a.distanceTo(b) / 36); g.add(m); };
// A robot with all its legs: the body, the gun on top, and pairs of legs at each z
const robot = (body, gun, { h = 30, r = 22, out = 26, zs = [-16, 16], k = .55, top = 12, aim = 0 } = {}) => made(g => {
  const b = MODELS[body](); b.position.y = h; g.add(b);
  if (gun) { const t = MODELS[gun](); t.position.y = h + top; t.rotation.y = aim; g.add(t); }
  for (const s of [-1, 1]) for (const z of zs) {
    const hip = V(s * r * .7, h, z * .7), knee = V(s * (r + out * .55), h + 9, z * 1.25), toe = V(s * (r + out), 3 * k, z * 1.6 + R(-4, 4));
    limb(g, thigh(), hip, knee, k); limb(g, shin(), toe, knee, k); const f = foot(); f.scale.setScalar(k); f.position.copy(toe); g.add(f);
  }
});
const BOTS = {
  walker, tusk: () => MODELS.tusk(), worker: () => { const w = robot('worker', '', { h: 14, r: 9, out: 10, zs: [-9, 9], k: .28 }); return w; },
  dozer: () => { const d = MODELS.dozer(); d.position.y = 8; return G(d); },
  scuttler: () => robot('scuttler', 'scuttler_gun', { h: 20, r: 13, out: 18, zs: [-12, 0, 12], k: .36, top: 9 }),
  broadside: () => robot('broadside', '', { h: 36, r: 24, out: 28, zs: [-28, 0, 28], k: .7 }),
  thumper: () => robot('thumper', 'thumper_gun', { h: 20, r: 13, out: 14, k: .4, top: 9 }),
  hailstorm: () => robot('hailstorm', 'hailstorm_gun', { h: 40, r: 30, out: 26, zs: [-24, 24], k: .85, top: 15 }),
  mite: () => robot('mite', '', { h: 9, r: 7, out: 12, zs: [-7, 0, 7], k: .2 }),
  lancer: () => robot('lancer', 'lancer_gun', { h: 24, r: 13, out: 15, k: .42, top: 9 }),
  warlord: () => robot('warlord', 'warlord_gun', { h: 44, r: 34, out: 30, zs: [-26, 0, 26], k: .9, top: 16 }),
  overseer: () => made(g => {
    const top = MODELS.overseer(); top.position.y = 78; g.add(top); const h = MODELS.hips(); h.position.y = 68; g.add(h);
    for (const s of [-1, 1]) { const hip = V(s * 18, 68, 4), knee = V(s * 27, 40, -14), toe = V(s * 25, 5, 6 - s * 10); limb(g, thigh(), hip, knee, .95); limb(g, shin(), toe, knee, .95); const c = claw(); c.position.copy(toe); g.add(c); }
  }),
};
const post = () => made(g => { g.add(MODELS.gunpost()); const t = MODELS.gunpost_gun(); t.position.y = 8; g.add(t); });
const house = (w, h, d, wall, roof) => made(g => {
  add(g, box(w, h, d, .5), wall, 0, h / 2, 0);
  const s = new THREE.Shape([[-w / 2 - 5, 0], [w / 2 + 5, 0], [0, h * .62]].map(p => new THREE.Vector2(...p))), r = new THREE.ExtrudeGeometry(s, { depth: d + 10, bevelEnabled: false }); add(g, r, roof, 0, h, -d / 2 - 5);
  for (const x of [-w * .27, w * .27]) { add(g, box(w * .2, h * .34, 1.5, .2), 'line', x, h * .56, -d / 2); add(g, box(w * .15, h * .27, 2, .2), 'window', x, h * .56, -d / 2 - .4); }
  add(g, box(w * .15, h * .5, 2, .2), roof, 0, h * .25, -d / 2 - .4); add(g, box(w * .1, h * .4, w * .1, .3), 'brick', w * .28, h * 1.35, 0);
});
const oak = (r = 16, col = 'leafB') => made(g => { add(g, cyl(r * .16, r * .22, r * 1.2, 8), 'junk', 0, r * .6, 0); for (const [x, y, z, k] of [[0, 1.8, 0, 1], [.65, 1.45, .1, .7], [-.65, 1.5, -.1, .72], [.1, 2.35, -.1, .65]]) add(g, new THREE.IcosahedronGeometry(r * k, 2), col, x * r, y * r, z * r); });
const block = (w, h, d, mat, lit = .5) => made(g => { add(g, box(w, h, d, .5), mat, 0, h / 2, 0); const n = Math.floor(w / 11), m = Math.floor(h / 15); for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) if (rnd() < lit) add(g, box(5, 7, 1, .1), 'window', (i - (n - 1) / 2) * 11, 11 + j * 15, -d / 2 - .3); });
const chimney = (h, r = 7) => made(g => { add(g, cyl(r * .8, r * 1.2, h, 16), 'wall', 0, h / 2, 0); add(g, cyl(r * .95, r * .95, h * .08, 16), 'rust', 0, h * .9, 0); });
const puffs = (n, spread, r, mat, up = 0) => made(g => { for (let i = 0; i < n; i++) { const a = rnd() * 7, t = i / n, d = Math.sqrt(rnd()) * spread; add(g, new THREE.IcosahedronGeometry(r * R(.6, 1.15), 3), mat, Math.cos(a) * d, t * up + R(-.3, .3) * spread, Math.sin(a) * d * .6); } });
const column = (h, r, mat = 'soot', lean = .3) => made(g => { for (let i = 0; i < 12; i++) { const t = i / 11; add(g, new THREE.IcosahedronGeometry(r * (.45 + t * 1.1) * R(.85, 1.15), 3), mat, t * h * lean + R(-1, 1) * r * .4, t * h, R(-1, 1) * r * .4); } });
const blast = r => G(puffs(12, r, r * .55, 'soot'), (() => { const p = puffs(12, r * .75, r * .5, 'fireC'); p.position.z = -r * .5; return p; })(), (() => { const p = puffs(9, r * .5, r * .42, 'fireB'); p.position.z = -r * .85; return p; })(), (() => { const p = puffs(6, r * .25, r * .34, 'fireA'); p.position.z = -r * 1.15; return p; })());
const crate = (mat, l = 60) => made(g => { add(g, box(l, 24, 24, .6), mat, 0, 12, 0); for (let x = -l / 2 + 6; x < l / 2; x += 8) add(g, box(2, 20, 25, .3), mat, x, 12, 0); });
const crane = (h = 170) => made(g => { for (const x of [-28, 28]) for (const z of [-14, 14]) add(g, box(6, h, 6, .5), 'orange', x, h / 2, z); for (const y of [h * .45, h * .95]) for (const z of [-14, 14]) add(g, box(62, 6, 5, .5), 'orange', 0, y, z); add(g, box(210, 8, 12, .5), 'orange', 50, h, 0); add(g, box(18, 14, 18, 1), 'shell', 20, h - 10, 0); add(g, box(6, 46, 6, .5), 'orange', 0, h + 20, 0); add(g, box(1.5, h * .4, 1.5, .1), 'dark', 95, h * .8, 0); add(g, box(120, 2, 2, .1), 'dark', 55, h + 22, 0, 0, 0, -.33); });
const heap = (w, h) => made(g => { add(g, new THREE.ConeGeometry(w * .6, h * .9, 7), 'junk2', 0, h * .45, 0); for (let i = 0; i < 34; i++) { const t = Math.sqrt(rnd()), a = rnd() * 7, y = (1 - t) * h; add(g, rnd() < .3 ? cyl(R(3, 7), R(3, 7), R(4, 14), 10) : box(R(6, 20), R(4, 14), R(6, 20), .8), ['junk', 'junk2', 'iron', 'rust', 'boxC', 'steel', 'teal'][Math.floor(rnd() * 7)], Math.cos(a) * w * .55 * t, y, Math.sin(a) * w * .55 * t, rnd(), rnd() * 6, rnd()); } });
const mesa = (w, h) => made(g => { let y = 0; for (const [k, m, t] of [[1, 'mesa', .45], [.86, 'mesa2', .15], [.8, 'mesa', .4]]) { add(g, cyl(w * k * .47, w * k * .53, h * t, 11), m, 0, y + h * t / 2, 0, 0, w); y += h * t; } });
const flat = (mat, w = 4000, d = 4000, x = 0, z = 0, y = 0) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, d).rotateX(-PI / 2), mats[mat]); m.position.set(x, y, z); m.receiveShadow = true; return G(m); };
const rampart = (l, h) => made(g => { add(g, box(l, h, 20, 1), 'wall', 0, h / 2, 0); add(g, box(l + 2, 5, 26, 1), 'wall2', 0, h, 0); for (let x = -l / 2 + 8; x < l / 2; x += 18) add(g, box(10, 9, 22, 1), 'wall', x, h + 6, 0); for (let x = -l / 2 + 25; x < l / 2; x += 50) { add(g, box(5, h, 24, .6), 'wall2', x, h / 2, 0); add(g, box(18, 3, 1, .2), 'red', x + 25, h * .72, -10.6); } });
const keep = () => made(g => { for (const [x, w, h, z] of [[0, 90, 150, 60], [-75, 60, 95, 70], [75, 60, 110, 70], [-130, 50, 60, 60], [130, 50, 70, 60]]) { add(g, box(w, h, 60, 1.5), 'wall2', x, h / 2, z); add(g, box(w + 8, 6, 66, 1), 'wall', x, h, z); add(g, box(w * .6, 4, 2, .5), 'red', x, h * .8, z - 31); add(g, cyl(1.5, 2.5, 34, 8), 'wall', x, h + 18, z); } add(g, new THREE.SphereGeometry(15, 24, 16), 'red', 0, 118, 30); add(g, ring(20, 4), 'wall', 0, 118, 28, PI / 2); });

// Your drone's pilot: a helmet with a wide visor, so it can be anybody
const pilot = () => made(g => {
  const ball = (r, m, sx, sy, sz, x, y, z) => { const b = add(g, new THREE.SphereGeometry(r, 48, 32), m, x, y, z); b.scale.set(sx, sy, sz); return b; };
  ball(30, 'shell', 1, 1.04, 1.06, 0, 0, 0); for (const [x, m] of [[0, 'teal'], [-5, 'orange'], [5, 'orange']]) { const b = add(g, new THREE.TorusGeometry(30.6 - Math.abs(x) * .12, x ? 1.4 : 3.6, 12, 48, PI * .8), m, x, 0, 0, 0, PI / 2, 0); b.rotation.set(0, PI / 2, PI * .1, 'YXZ'); b.scale.set(1.06, 1.04, 1); }
  const vis = add(g, new THREE.SphereGeometry(31.2, 48, 24, PI * 1.08, PI * .84, PI * .36, PI * .27), 'glass', 0, 1, -1.5); vis.scale.set(1, 1.04, 1.06);
  for (const [t, m] of [[.35, 'orange'], [.64, 'dark']]) { const rim = add(g, new THREE.TorusGeometry(31.4 * Math.sin(PI * t), 1.7, 10, 40, PI * .9), m, 0, 1 + 32.4 * Math.cos(PI * t), -1.5, PI / 2, 0, PI * 1.05); rim.scale.set(1, 1.06, 1); }
  for (const s of [-1, 1]) { add(g, cyl(10, 10, 6, 28), 'teal', s * 30, -3, 2, 0, 0, PI / 2); add(g, cyl(5, 5, 8, 20), 'orange', s * 30.6, -3, 2, 0, 0, PI / 2); }
  add(g, box(30, 13, 12, 5), 'shell', 0, -22, -22); for (const x of [-6, 0, 6]) add(g, box(2.4, 7, 2, .6), 'dark', x, -22, -28);
  add(g, cyl(15, 17, 18), 'dark', 0, -34, 4); add(g, box(92, 40, 42, 15), 'jacket', 0, -60, 8); add(g, box(24, 16, 40, 6), 'orange', 0, -43, 4); for (const s of [-1, 1]) add(g, box(22, 8, 30, 4), 'teal', s * 34, -42, 8);
});
// The captain, who talks to you by radio
const captain = (angry = 0) => made(g => {
  const e = (r, m, sx, sy, sz, x, y, z, rz = 0) => { const b = add(g, new THREE.SphereGeometry(r, 40, 28), m, x, y, z, 0, 0, rz); b.scale.set(sx, sy, sz); return b; };
  e(24, 'skin', .9, 1.12, .95, 0, 0, 0); add(g, box(31, 20, 28, 9), 'skin', 0, -17, -4);
  for (const s of [-1, 1]) { e(5.5, 'skin', .6, 1, .8, s * 22, -2, 2); e(4.4, 'white', 1.25, .78, .5, s * 8.6, 1, -20.6); e(2.1, 'hair', 1, 1.15, .6, s * 8.2, .6, -22.8); add(g, box(11, 2.6, 4, 1.1), 'hair', s * 9.4, 7.6 - angry * .1, -21.5, 0, 0, s * (.1 + angry * .06)); e(11, 'hair', .4, 1.2, 1.1, s * 20, 8, 7); }
  add(g, box(6.4, 12, 8, 2.8), 'skin', 0, -5, -23, -.15); if (angry < 0) { const m = add(g, new THREE.TorusGeometry(8, 1.5, 10, 30, PI * .8), 'hair', 0, -11.5, -19.6); m.rotation.z = PI * 1.1; } else add(g, box(angry ? 13 : 11, angry ? 7 : 2.2, 3, 1), 'hair', 0, -19, -18.6); if (angry > 0) add(g, box(10, 2.2, 3.4, .5), 'white', 0, -17, -18.8);
  e(26.5, 'hair', .92, .62, 1, 0, 13, 4); add(g, cyl(27, 23.5, 13, 40), 'jacket', 0, 22, 1); add(g, cyl(29, 28, 5, 40), 'jacket', 0, 30, 1); add(g, slab([[-20, -17], [-14, -34], [0, -39], [14, -34], [20, -17]], 2.4, 1), 'dark', 0, 14, 0, .12); add(g, box(9, 8, 3, 1.5), 'gold', 0, 23, -25.5); add(g, cyl(24.4, 24, 3.4, 40), 'gold', 0, 17.6, 1);
  add(g, cyl(8, 8, 6, 24), 'dark', -23, -2, 2, 0, 0, PI / 2); for (const [a, b] of [[V(-23, -6, 0), V(-20, -18, -12)], [V(-20, -18, -12), V(-9, -23.5, -21)]]) { const m = add(g, box(1.8, 1.8, a.distanceTo(b) + 1, .8), 'dark'); m.position.copy(a).add(b).multiplyScalar(.5); m.lookAt(b); } e(2.8, 'dark', 1.4, 1, 1, -8, -23.8, -21.5);
  add(g, cyl(12, 14, 18), 'skin', 0, -34, 4); add(g, box(88, 40, 40, 15), 'jacket', 0, -61, 8); for (const s of [-1, 1]) { add(g, box(17, 6, 20, 2), 'shell', s * 11, -42, -4, .4, 0, s * .5); add(g, box(20, 5, 24, 2), 'gold', s * 33, -42, 8); }
});
const person = (coat, k = 1, arm = 0, face = false) => made(g => {   // arm: 0 none, 1 one and 2 both arms up
  add(g, cyl(3.4, 5, 15, 14), coat, 0, 14, 0);
  for (const s of [-1, 1]) { const up = arm > 1 || arm && s > 0; add(g, cyl(1.9, 1.9, 9, 10), 'dark', s * 2.3, 4, 0); add(g, cyl(1.4, 1.4, 11, 10), coat, s * (up ? 6.4 : 5.4), up ? 24 : 15.5, 0, 0, 0, up ? s * -.45 : s * .25); if (up) add(g, new THREE.SphereGeometry(1.8, 12, 10), 'skin', s * 9, 30, 0); }
  add(g, new THREE.SphereGeometry(4.6, 24, 16), ['skin', 'cream'][Math.floor(rnd() * 2)], 0, 25.5, 0); add(g, new THREE.SphereGeometry(4.9, 24, 12, 0, 7, 0, face ? 1.75 : 2), ['hair', 'junk', 'rust'][Math.floor(rnd() * 3)], 0, face ? 26.4 : 25.9, face ? .9 : .6, face ? .62 : 0);
  if (face) { for (const s of [-1, 1]) add(g, new THREE.SphereGeometry(.75, 10, 8), 'hair', s * 1.7, 26, -4.3); const m = add(g, new THREE.CylinderGeometry(2.1, 2.1, 1.4, 20, 1, false, -PI / 2, PI), 'dead', 0, 24.4, -3.9); m.rotation.set(PI / 2 + .12, 0, 0); }
  g.scale.setScalar(k);
});
const screens = () => made(g => { for (let i = -2; i <= 2; i++) for (let j = 0; j < 2; j++) { add(g, box(52, 34, 5, 2), 'dark', i * 56, j * 39, Math.abs(i) * -7, 0, i * .16, 0); add(g, box(46, 28, 5.6, 1), 'pane', i * 56, j * 39, Math.abs(i) * -7 - .3, 0, i * .16, 0); } });

// ---- Painting behind and in front of the models

const ramp = (...cols) => (x, w, h) => { const g = x.createLinearGradient(0, 0, 0, h); cols.forEach((c, i) => g.addColorStop(i / (cols.length - 1), c)); x.fillStyle = g; x.fillRect(0, 0, w, h); };
const dots = (x, w, h, col, from, to, step = 17) => { x.fillStyle = col; for (let j = 0, y = 0; y < h; j++, y += step * .5) { const t = from + (to - from) * y / h; if (t <= 0) continue; for (let u = j % 2 ? step / 2 : 0; u < w; u += step) { x.beginPath(); x.arc(u, y, step * .5 * Math.min(1, t), 0, 7); x.fill(); } } };
const rays = (x, w, h, cx, cy, col, n = 40, inner = .3, thick = .5) => { x.fillStyle = col; const L = Math.hypot(w, h); for (let i = 0; i < n; i++) { const a = (i + R(-.35, .35)) / n * 2 * PI, r = L * inner * R(.75, 1.4), d = PI / n * thick * R(.4, 1.2); x.beginPath(); x.moveTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r); x.lineTo(cx + Math.cos(a - d) * L * 1.2, cy + Math.sin(a - d) * L * 1.2); x.lineTo(cx + Math.cos(a + d) * L * 1.2, cy + Math.sin(a + d) * L * 1.2); x.fill(); } };
const sunny = (x, w, h, cx, cy, r, col) => { x.fillStyle = col; x.beginPath(); x.arc(cx * w, cy * h, r * w, 0, 7); x.fill(); };
const cloud = (x, cx, cy, r, col) => { x.fillStyle = col; for (const [a, b, k] of [[0, 0, 1], [-1.1, .3, .7], [1.1, .25, .75], [-2, .5, .45], [2, .5, .5]]) { x.beginPath(); x.arc(cx + a * r, cy + b * r, r * k, 0, 7); x.fill(); } x.fillRect(cx - r * 2, cy + r * .5, r * 4, r * .5); };
const star = (x, cx, cy, r, col, n = 9, edge = 0) => { x.beginPath(); for (let i = 0; i < n * 2; i++) { const a = i * PI / n + .2, q = i % 2 ? r * .45 : r * R(.8, 1.25); x.lineTo(cx + Math.cos(a) * q, cy + Math.sin(a) * q); } x.closePath(); x.fillStyle = col; x.fill(); if (edge) { x.lineWidth = edge; x.strokeStyle = '#15121a'; x.lineJoin = 'round'; x.stroke(); } };
const flash = (x, p, r) => { star(x, p.x, p.y, r, '#ff9a1a', 9, 5); star(x, p.x, p.y, r * .6, '#fff6c0', 8); };
const eyes = (x, p, r, col = '#ff2a1a') => { const g = x.createRadialGradient(p.x, p.y, 0, p.x, p.y, r * 3.4); g.addColorStop(0, col); g.addColorStop(1, col + '00'); x.globalAlpha = .6; x.fillStyle = g; x.fillRect(p.x - r * 4, p.y - r * 4, r * 8, r * 8); x.globalAlpha = 1; };
const tracer = (x, a, b, w, col = '#ffe27a') => { for (const [k, c] of [[2, '#15121a'], [1, col]]) { const d = Math.atan2(b.y - a.y, b.x - a.x) + PI / 2, q = w * k / 2; x.fillStyle = c; x.beginPath(); x.moveTo(a.x + Math.cos(d) * q * .3, a.y + Math.sin(d) * q * .3); x.lineTo(b.x + Math.cos(d) * q, b.y + Math.sin(d) * q); x.lineTo(b.x - Math.cos(d) * q, b.y - Math.sin(d) * q); x.lineTo(a.x - Math.cos(d) * q * .3, a.y - Math.sin(d) * q * .3); x.fill(); } };
const mix = (a, b, t) => new THREE.Color(a).lerp(new THREE.Color(b), t);

// ---- Turning a scene into ink

const PANELS = {};
/// size: the panel in pixels. eye, look, fov: the camera. sun: where the light comes from. shade: the color of the dark
/// side. sky and over paint behind and in front. build places things: put(thing, {at, turn, size, fade: [color, how much], ink})
const panel = (id, o) => PANELS[id] = o;
window.comic = id => {
  const o = PANELS[id], [w, h] = o.size, S = 2, W = w * S, H = h * S; seed = o.seed || id.charCodeAt(0) * 91 + id.charCodeAt(1) * 7;
  const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true }); r.setSize(W, H); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap; r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
  const s = new THREE.Scene(), cam = new THREE.PerspectiveCamera(o.fov || 40, w / h, 1, 6000); cam.position.set(...o.eye); cam.lookAt(...o.look); if (o.roll) cam.rotateZ(o.roll); cam.updateMatrixWorld();
  const groups = [null], hold = new THREE.Group(); s.add(hold);
  const put = (g, { at = [0, 0, 0], turn = [0, 0, 0], size = 1, fade = null, ink = 1, line = '#15121a' } = {}) => { g.position.set(...at); g.rotation.set(...turn, 'YXZ'); g.scale.setScalar(size); groups.push({ fade, ink, line: new THREE.Color(line) }); g.userData.n = groups.length - 1; hold.add(g); return g; };
  o.build(put); s.updateMatrixWorld(true);
  const meshes = []; for (const g of hold.children) g.traverse(m => m.isMesh && meshes.push([m, g.userData.n, m.material]));
  const shot = () => { r.render(s, cam); const c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(r.domElement, 0, 0); return x.getImageData(0, 0, W, H).data; };
  const hex = c => { const q = new THREE.Color(c); return q.getHex(); }, bare = c => { const m = new THREE.MeshBasicMaterial({ side: THREE.DoubleSide }); m.color.setHex(hex(c), THREE.LinearSRGBColorSpace); return m; };
  // 1: the flat colors
  for (const [m, n, was] of meshes) { let c = was.emissiveIntensity > 1 ? was.emissive : was.color; const f = groups[n].fade; m.material = bare(f ? mix(c, f[0], f[1]) : c); } const flat_ = shot();
  // 2: which thing and which part of it each pixel shows
  meshes.forEach(([m, n], i) => { m.material = new THREE.MeshBasicMaterial({ side: THREE.DoubleSide }); m.material.color.setRGB(n / 255, (i % 251 + 1) / 255, (Math.floor(i / 251) + 1) / 255, THREE.LinearSRGBColorSpace); }); const who = shot();
  // 3: which way each face looks
  const nm = new THREE.MeshNormalMaterial({ side: THREE.DoubleSide }); for (const [m] of meshes) m.material = nm; const face = shot();
  // 4: light and shadow
  const pale = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide }), lamp = new THREE.MeshBasicMaterial({ color: 0xffffff }); for (const [m, , was] of meshes) m.material = was.emissiveIntensity > 1 ? lamp : pale;
  const sun = new THREE.DirectionalLight(0xffffff, 2.9), aim = V(...(o.lit || o.look)); sun.position.copy(aim).add(V(...(o.sun || [-60, 120, -90])).normalize().multiplyScalar(900)); sun.target.position.copy(aim); s.add(sun, sun.target); s.add(new THREE.AmbientLight(0xffffff, .55));
  const q = o.reach || 260; sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096); sun.shadow.bias = -.0008; sun.shadow.normalBias = q / 260; Object.assign(sun.shadow.camera, { left: -q, right: q, top: q, bottom: -q, near: 10, far: 2000 }); const light = shot();
  // put the four together
  const c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d', { willReadFrequently: true }); x.lineCap = 'round'; o.sky(x, W, H);
  const img = x.getImageData(0, 0, W, H), d = img.data, sh = new THREE.Color(o.shade || '#5a4a86'), sr = sh.r ** .4545, sg = sh.g ** .4545, sb = sh.b ** .4545, step = 13, line = new Float32Array(W * H), tone = new Uint8Array(W * H);
  for (let j = 0, k = 0; j < H; j++) for (let i = 0; i < W; i++, k += 4) {
    if (who[k + 3] < 128) continue; const n = who[k], L = light[k] / 255; let t = 1;   // 1 in the light, 0 in the dark
    if (L < .34) t = 0; else if (L < .74) { const u = (i + j) / 1.414 / step, v = (i - j) / 1.414 / step, a = u - Math.round(u), b = v - Math.round(v); t = Math.hypot(a, b) < (.74 - L) * 1.5 ? 0 : 1; }
    const k1 = groups[n].fade ? groups[n].fade[1] * .7 : 0, m = (1 - t) * (1 - k1);
    d[k] = flat_[k] * (1 - m + m * sr); d[k + 1] = flat_[k + 1] * (1 - m + m * sg); d[k + 2] = flat_[k + 2] * (1 - m + m * sb); d[k + 3] = 255;
  }
  const stamp = (i, j, rad, n) => { const q = Math.ceil(rad); for (let b = -q; b <= q; b++) for (let a = -q; a <= q; a++) { const y = j + b, z = i + a; if (y < 0 || z < 0 || y >= H || z >= W) continue; const v = Math.min(1, rad + .5 - Math.hypot(a, b)); if (v > line[y * W + z]) { line[y * W + z] = v; tone[y * W + z] = n; } } };
  const big = (o.ink || 1) * W / 2000;
  for (let j = 1; j < H - 1; j++) for (let i = 1; i < W - 1; i++) { const k = (j * W + i) * 4, a = who[k + 3] > 127 ? who[k] : 0;
    for (const e of [k + 4, k + W * 4]) { const b = who[e + 3] > 127 ? who[e] : 0; if (a !== b) { const n = a && b ? (groups[a].ink > groups[b].ink ? a : b) : a || b; stamp(i, j, 5.2 * big * groups[n].ink, n); } else if (a) {
      if (who[k + 1] !== who[e + 1] || who[k + 2] !== who[e + 2]) stamp(i, j, 2.5 * big * groups[a].ink, a);
      else if (Math.abs(face[k] - face[e]) + Math.abs(face[k + 1] - face[e + 1]) + Math.abs(face[k + 2] - face[e + 2]) > 70) stamp(i, j, 1.6 * big * groups[a].ink, a); } } }
  for (let p = 0, k = 0; p < W * H; p++, k += 4) if (line[p] > 0) { const l = groups[tone[p]].line, v = line[p]; d[k] += ((l.r ** .4545) * 255 - d[k]) * v; d[k + 1] += ((l.g ** .4545) * 255 - d[k + 1]) * v; d[k + 2] += ((l.b ** .4545) * 255 - d[k + 2]) * v; d[k + 3] = 255; }
  x.putImageData(img, 0, 0);
  const spot = (a, b, e) => { const v = V(a, b, e).project(cam); return { x: (v.x + 1) / 2 * W, y: (1 - v.y) / 2 * H }; };
  if (o.over) o.over(x, W, H, spot);
  const out = document.createElement('canvas'); out.width = w; out.height = h; const y = out.getContext('2d'); y.imageSmoothingQuality = 'high'; y.drawImage(c, 0, 0, w, h); r.dispose(); r.forceContextLoss(); return out.toDataURL('image/webp', .9).split(',')[1];
};

let hero;   // your drone in the panel being drawn, and its guns
const gun = (at, s, z) => at(...hero.localToWorld(V(s * 5.6, 1, z)).toArray());
const shoot = (x, at, far, w) => { for (const s of [-1, 1]) { const a = gun(at, s, -27); tracer(x, gun(at, s, far), a, w); flash(x, a, w * 2); } };

// ---- Page 1: the uprising

const angry = g => { g.traverse(m => { if (m.isMesh && m.material === mats.cyan) m.material = mats.red; }); return g; };   // a worker whose light has turned red
panel('1a', { size: [1080, 640], eye: [30, 34, -330], look: [0, 78, 0], fov: 42, sun: [120, 90, -120], shade: '#3d2350', reach: 420,
  sky: (x, w, h) => { ramp('#2a1140', '#8e1f3c', '#f2602c', '#ffb347')(x, w, h); sunny(x, w, h, .7, .42, .13, '#ffd98a'); dots(x, w, h, '#2a114077', .9, -.5, 26); },
  build: put => {
    put(flat('night'), { ink: .5 }); const far = { fade: ['#6b1d3f', .55], ink: .7 };
    put(block(190, 120, 80, 'wall2', .4), { at: [40, 0, 260], ...far }); put(block(120, 180, 80, 'wall', .3), { at: [-130, 0, 300], ...far }); put(block(130, 80, 60, 'wall', .5), { at: [190, 0, 220], ...far });
    for (const [x, z, h] of [[110, 250, 230], [150, 260, 260], [-40, 290, 250]]) { put(chimney(h, 11), { at: [x, 0, z], ...far }); put(column(110, 16, 'soot', -.7), { at: [x, h + 10, z], fade: ['#4a1838', .6], ink: .7 }); }
    put(BOTS.walker(), { at: [0, 0, 60], turn: [0, .15, 0], size: 1.35 }); put(BOTS.walker(), { at: [165, 0, 150], turn: [0, -.3, 0], fade: ['#6b1d3f', .25] }); put(BOTS.walker(), { at: [-190, 0, 130], turn: [0, .4, 0], size: 1.1, fade: ['#6b1d3f', .2] });
    for (const [x, z, t] of [[96, -110, -.3], [44, -140, -.05], [-26, -130, .1], [-88, -120, .3], [140, -60, -.5], [-140, -60, .5]]) put(angry(BOTS.worker()), { at: [x, 0, z], turn: [0, t, 0], size: 1.15 });
  }, over: (x, w, h, at) => { for (const [a, z] of [[96, -124], [44, -156], [-26, -146], [-88, -134], [140, -72], [-140, -72]]) eyes(x, at(a, 24, z), 22); eyes(x, at(0, 118, 40), 50); } });
panel('1b', { size: [620, 700], eye: [40, 12, -210], look: [0, 92, 0], fov: 50, sun: [-90, 60, -100], shade: '#4b3a80', reach: 340,
  sky: (x, w, h) => { ramp('#3b2a6b', '#b8476a', '#ffa45e')(x, w, h); dots(x, w, h, '#ffd98a88', -.7, .9, 24); },
  build: put => {
    put(flat('grass'), { ink: .5 }); put(house(92, 52, 60, 'cream', 'roofB'), { at: [66, 0, 40], turn: [0, -.35, 0] }); put(house(84, 46, 60, 'sage', 'roofA'), { at: [-74, 0, 70], turn: [0, .3, 0] }); put(oak(17), { at: [-10, 0, 30] });
    for (const [n, x, y, z, k, t] of [['stinger', 18, 152, -40, 1.25, .2], ['stinger', -62, 122, 0, 1, .4], ['stinger', 84, 136, 40, 1, -.2], ['midge', -20, 116, -50, 1, .1], ['midge', 46, 112, -30, .9, 0], ['midge', -92, 168, 10, 1, .3], ['midge', 50, 190, 0, 1, 0], ['hive', -22, 200, 60, 1.1, .2]]) put(drone(n), { at: [x, y, z], turn: [-1.15 + R(-.15, .15), t, R(-.3, .3)], size: k });
    for (let i = 0; i < 26; i++) put(drone('midge'), { at: [R(-260, 260), R(130, 380), R(220, 420)], turn: [.3, R(-1, 1), 0], fade: ['#5d2f62', .75], ink: .35, size: .9 });
  } });
const war_room = (id, size, col, mad, turn, tilt = 0) => panel(id, { size, eye: [-6, -4, -150], look: [0, -9, 0], fov: 36, sun: [90, 60, -100], shade: '#41407c', reach: 160,
  sky: ramp('#0f2c40', '#1c5a6b'), roll: tilt, build: put => { put(screens(), { at: [0, -30, 120], fade: [col, .35], ink: .5 }); put(captain(mad), { turn: [0, turn, 0] }); } });
war_room('1c', [620, 700], '#8b1d2c', 5, .22, .05);
const cockpit = (id, size, turn, sky, seen, look = [0, -6, 0], fov = 34, roll = 0) => panel(id, { size, eye: [0, -2, -150], look, fov, roll, sun: [80, 90, -90], shade: '#4a5590', reach: 160,
  sky, build: put => put(pilot(), { turn: [.02, turn, 0] }),
  over: (x, w, h, at) => { const s = Math.sin(turn), c = Math.cos(turn), on = (a, b) => { const X = Math.sin(a) * 31, Z = -Math.cos(a) * 33; return at(X * c + Z * s, b, -X * s + Z * c); }; seen(x, on, w / 1240); } });
const glint = (x, on, k) => { x.strokeStyle = '#ffffffcc'; for (const [y, from, to, q] of [[10, .85, .2, 20], [6.6, .88, .55, 14]]) { x.lineWidth = q * k; x.beginPath(); for (let t = 0; t <= 8; t++) { const p = on(from + (to - from) * t / 8, y); t ? x.lineTo(p.x, p.y) : x.moveTo(p.x, p.y); } x.stroke(); } };
const swarm = (x, on, k) => { for (const [a, b, r] of [[-.55, 4, 11], [-.3, 8, 8], [-.12, 2, 14], [.1, 7, 9], [.3, 1, 12], [.5, 5, 9], [-.42, -1, 8], [.02, -2, 8], [.62, -.5, 7]]) { const p = on(a, b); eyes(x, p, r * 2 * k); x.fillStyle = '#ff4a34'; x.beginPath(); x.arc(p.x, p.y, r * k, 0, 7); x.fill(); x.fillStyle = '#ffd0b0'; x.beginPath(); x.arc(p.x - r * .2 * k, p.y - r * .2 * k, r * .4 * k, 0, 7); x.fill(); } glint(x, on, k); };
cockpit('1d', [560, 620], -.25, (x, w, h) => { ramp('#8b1d2c', '#e0532f')(x, w, h); rays(x, w, h, w * .5, h * .45, '#ffb34755', 36, .25); }, swarm);
panel('1e', { size: [900, 760], eye: [-50, 96, -210], look: [0, 122, 0], fov: 42, sun: [-90, 120, -80], shade: '#3f4a90', reach: 300,
  sky: (x, w, h) => { ramp('#1a7fa8', '#6fd0d8', '#ffe2a0')(x, w, h); rays(x, w, h, w * .5, h * .5, '#ffffff66', 54, .2, .6); },
  build: put => { put(drone('kestrel'), { at: [2, 128, -60], turn: [-.34, .32, .2], size: 1.6 });
    put(flat('grass', 1600, 900, 0, 380), { ink: .5 }); for (const [x, z, a, b, k] of [[140, 200, 'cream', 'roofA', 1.1], [20, 260, 'sky', 'roofB', 1], [-120, 210, 'sage', 'roofA', 1.1], [-230, 300, 'cream', 'roofB', 1.1], [270, 320, 'cream', 'roofB', 1.1]]) put(house(80, 44, 56, a, b), { at: [x, 0, z], turn: [0, R(-.3, .3), 0], size: k, ink: .7 }); for (const [x, z] of [[80, 190], [-50, 200], [-180, 240], [210, 240]]) put(oak(20), { at: [x, 0, z], ink: .7 }); } });

// ---- Page 2: twice as many

const grid = put => { put(flat('wall2'), { ink: .4 }); for (let i = -6; i <= 6; i++) { put(flat('wall', 2, 900, i * 50, 100, .4), { ink: 0 }); put(flat('wall', 900, 2, 0, i * 50, .4), { ink: 0 }); } for (const [x, z, l, t] of [[130, 130, 150, .1], [-130, 170, 170, -.1], [0, 260, 200, 0]]) put(made(g => { add(g, box(l, 46, 14, 1), 'navy', 0, 23, 0); add(g, box(l, 3, 15, .5), 'red', 0, 45, 0); }), { at: [x, 0, z], turn: [0, t, 0], ink: .8 }); };
panel('2a', { size: [1080, 600], eye: [20, 84, -200], look: [0, 40, 0], fov: 42, sun: [90, 110, -80], shade: '#33305e', reach: 300,
  sky: (x, w, h) => { ramp('#1c2550', '#5a4a8e', '#f09a6a')(x, w, h); dots(x, w, h, '#ffd98a66', -.6, .8, 26); },
  build: put => { grid(put); const v = drone('viper'); put(v, { at: [52, 11, -50], turn: [-.12, .75, .32], size: 1.3 }); put(column(120, 13, 'soot', .22), { at: [62, 26, -28] }); put(drone('mantis'), { at: [-10, 6, 60], turn: [-.2, 2, .5], size: 1, fade: ['#33305e', .3] }); put(column(90, 9, 'soot', .2), { at: [-6, 16, 74], fade: ['#33305e', .25] }); put(drone('longbow'), { at: [130, 6, 70], turn: [.2, 1, .4], fade: ['#33305e', .3] });
    put(drone('kestrel'), { at: [-44, 74, -40], turn: [-.3, .45, -.12], size: 1 }); for (let i = 0; i < 12; i++) put(made(g => add(g, box(R(3, 9), R(2, 5), R(3, 9), .5), ['dark', 'red', 'steel', 'plum'][i % 4])), { at: [R(-20, 120), 2, R(-110, -40)], turn: [rnd(), rnd() * 6, rnd()] }); },
  over: (x, w, h, at) => { for (const [a, b, c] of [[40, 20, -80], [80, 26, -70]]) flash(x, at(a, b, c), 34); } });
cockpit('2b', [560, 620], .3, (x, w, h) => { ramp('#2b6d86', '#7cc7c4')(x, w, h); dots(x, w, h, '#ffffff44', .1, .9, 26); }, (x, on, k) => { glint(x, on, k); });
panel('2c', { size: [640, 620], eye: [0, 0, -100], look: [0, 0, 0], sky: (x, w, h) => {   // the radar, all paint
  ramp('#062a30', '#0c4a4c')(x, w, h); const c = { x: w * .5, y: h * .6 }, r = w * .56; x.strokeStyle = '#3fe0c077'; x.lineWidth = 6; for (const k of [.25, .5, .75, 1]) { x.beginPath(); x.arc(c.x, c.y, r * k, 0, 7); x.stroke(); } for (let i = 0; i < 4; i++) { const a = i * PI / 4; x.beginPath(); x.moveTo(c.x - Math.cos(a) * r, c.y - Math.sin(a) * r); x.lineTo(c.x + Math.cos(a) * r, c.y + Math.sin(a) * r); x.stroke(); }
  const g = x.createConicGradient(-1.9, c.x, c.y); g.addColorStop(0, '#5fffd000'); g.addColorStop(.16, '#5fffd0aa'); g.addColorStop(.161, '#5fffd000'); g.addColorStop(1, '#5fffd000'); x.fillStyle = g; x.beginPath(); x.arc(c.x, c.y, r, 0, 7); x.fill();
  for (let i = 0; i < 74; i++) { const a = R(0, 6.28), q = r * R(.34, 1.02), p = { x: c.x + Math.cos(a) * q, y: c.y + Math.sin(a) * q }, m = R(9, 17); eyes(x, p, m * 1.3); x.fillStyle = '#ff4a34'; x.strokeStyle = '#2a0808'; x.lineWidth = 4; x.beginPath(); x.moveTo(p.x, p.y - m * 1.3); x.lineTo(p.x + m, p.y + m); x.lineTo(p.x, p.y + m * .4); x.lineTo(p.x - m, p.y + m); x.closePath(); x.fill(); x.stroke(); }
  x.fillStyle = '#f1f5f4'; x.strokeStyle = '#062a30'; x.lineWidth = 7; x.beginPath(); x.moveTo(c.x, c.y - 34); x.lineTo(c.x + 26, c.y + 24); x.lineTo(c.x, c.y + 8); x.lineTo(c.x - 26, c.y + 24); x.closePath(); x.stroke(); x.fill(); }, build: () => {} });
const red_mesa = put => { put(flat('sand'), { ink: .5 }); for (const [x, z, w, h] of [[230, 330, 190, 150], [-250, 360, 220, 190], [40, 560, 260, 130], [-90, 700, 200, 180], [420, 520, 220, 210]]) put(mesa(w, h), { at: [x, 0, z], fade: ['#ffb070', z > 450 ? .5 : .25], ink: .8 }); };
panel('2d', { size: [1080, 780], eye: [-34, 62, -250], look: [0, 92, 0], fov: 42, sun: [120, 80, -60], shade: '#6a2f6e', reach: 420,
  sky: (x, w, h) => { ramp('#5a2a6e', '#e0535a', '#ffb04f', '#ffe39a')(x, w, h); sunny(x, w, h, .5, .42, .2, '#fff0b0'); dots(x, w, h, '#5a2a6e88', .9, -.6, 28); },
  build: put => { red_mesa(put); put(drone('bulwark'), { at: [-60, 116, 20], turn: [-.42, .22, .1], size: 1.5 }); put(drone('gnat'), { at: [70, 104, -20], turn: [-.75, -.3, -.2], size: 1.45 });
    for (const [n, x, y, z] of [['midge', 10, 168, 40], ['midge', 104, 176, 50], ['buckler', -128, 164, 90], ['midge', 124, 112, 50], ['buckler', 4, 96, 100], ['mender', -30, 186, 120], ['midge', -112, 90, 0]]) put(drone(n), { at: [x, y, z], turn: [-.35, R(-.3, .3), R(-.2, .2)] });
    for (let i = 0; i < 34; i++) put(drone(i % 3 ? 'midge' : 'buckler'), { at: [R(-330, 330), R(110, 330), R(260, 420)], turn: [-.3, R(-.5, .5), 0], fade: ['#8a3560', .75], ink: .35 });
    put(drone('kestrel'), { at: [4, 48, -90], turn: [-.5, PI - .2, .16], size: .8 }); } });

// ---- Page 3: was that a robot?

const maple = put => { put(flat('grass'), { ink: .5 }); put(flat('road', 110, 3000, 0, 0, .3), { ink: .5 }); for (let z = -200; z < 900; z += 60) put(flat('line', 5, 28, 0, z, .6), { ink: .2 }); for (const [x, z, a, b, t] of [[150, 90, 'cream', 'roofA', -.5], [-150, 130, 'sky', 'roofB', .5], [170, 260, 'sage', 'roofB', -.3], [-170, 300, 'cream', 'roofA', .3]]) put(house(90, 50, 60, a, b), { at: [x, 0, z], turn: [0, t, 0], ink: .8 }); for (const [x, z] of [[90, 40], [-92, 60], [100, 190], [-100, 220]]) put(oak(17), { at: [x, 0, z], ink: .8 }); };
panel('3a', { size: [1080, 780], eye: [20, 26, -240], look: [0, 66, 0], fov: 42, sun: [-100, 90, -80], shade: '#4a2f6a', reach: 340, roll: .06,
  sky: (x, w, h) => { ramp('#f2601d', '#ffb52e', '#fff2a8')(x, w, h); rays(x, w, h, w * .5, h * .45, '#d9381e99', 44, .24, .75); },
  build: put => { maple(put); put(blast(62), { at: [0, 84, 130] }); put(BOTS.overseer(), { at: [-30, 4, 0], turn: [-.12, .4, .42], size: 1.25 }); for (let i = 0; i < 16; i++) put(made(g => add(g, box(R(4, 12), R(3, 7), R(4, 12), .6), ['gold', 'black', 'rust', 'steel'][i % 4])), { at: [(i % 2 ? 1 : -1) * R(60, 140), R(10, 170), R(-30, 60)], turn: [rnd() * 3, rnd() * 6, rnd() * 3] }); put(puffs(16, 90, 13, 'smoke'), { at: [10, 2, 40] }); } });
cockpit('3b', [560, 640], -.2, (x, w, h) => { ramp('#ffb52e', '#ffe39a')(x, w, h); rays(x, w, h, w * .5, h * .5, '#f2601d88', 40, .28, .7); }, (x, on, k) => { const p = on(-.05, 3); star(x, p.x, p.y, 74 * k, '#f2601d', 10); star(x, p.x, p.y, 46 * k, '#ffe39a', 9); glint(x, on, k); }, [0, -3, 0], 28, .06);
panel('3c', { size: [620, 640], eye: [0, 90, -190], look: [10, 52, 60], fov: 50, sun: [120, 60, 60], shade: '#5a3a5e', reach: 420,
  sky: (x, w, h) => { ramp('#c9574a', '#ffb36b', '#ffe0a0')(x, w, h); }, build: put => { put(flat('mesa2'), { ink: .5 });
    for (let i = 0; i < 11; i++) { const z = -90 + i * 46, x = Math.sin(i * .5) * 22 + (i % 2 ? 17 : -17); put(made(g => { for (const a of [-.5, 0, .5]) add(g, box(8, .8, 26, 3), 'junk2', Math.sin(a) * 15, .3, Math.cos(a) * 15, 0, a, 0); add(g, cyl(10, 10, 2), 'junk2', 0, .3, 0); add(g, box(8, 1.4, 13, 3), 'junk2', 0, .3, -13); }), { at: [x, 0, z], turn: [0, PI + .1, 0], ink: .7 }); }
    for (const [x, z, w, h] of [[120, 470, 160, 90], [-60, 520, 200, 120], [-210, 480, 150, 80], [260, 540, 200, 110]]) put(heap(w, h), { at: [x, 0, z], fade: ['#a5505a', .5], ink: .5 }); put(chimney(170, 9), { at: [40, 0, 560], fade: ['#a5505a', .6], ink: .5 }); put(column(120, 16, 'soot', -.6), { at: [40, 176, 560], fade: ['#a5505a', .55], ink: .5 }); } });
panel('3d', { size: [1080, 800], eye: [24, 58, -230], look: [0, 70, 0], fov: 44, sun: [60, 90, -120], shade: '#3a2850', reach: 420,
  sky: (x, w, h) => { ramp('#43204f', '#b5404a', '#ff9a4a', '#ffd98a')(x, w, h); sunny(x, w, h, .5, .5, .17, '#ffefb0'); dots(x, w, h, '#43204f88', .9, -.6, 28); },
  build: put => { put(flat('junk'), { ink: .5 }); for (const [x, z, w, h] of [[210, 120, 170, 130], [-210, 140, 180, 150], [310, 280, 200, 190], [-330, 300, 220, 210]]) put(heap(w, h), { at: [x, 0, z] });
    const f = { fade: ['#2a1436', .82], ink: .8 }; put(BOTS.overseer(), { at: [10, 0, 300], turn: [0, -.1, 0], size: 1.5, ...f }); put(BOTS.dozer(), { at: [-80, 0, 250], turn: [0, .2, 0], size: 1.5, ...f }); put(BOTS.hailstorm(), { at: [-150, 0, 350], size: 1.4, ...f }); for (const x of [-20, 95, -115, 8]) put(BOTS.tusk(), { at: [x, 6, 180 + x * .2], turn: [0, x * .003, 0], size: 1.1, ...f });
    put(drone('kestrel'), { at: [50, 100, -70], turn: [-.55, PI - .35, .22], size: 1.05 }); },
  over: (x, w, h, at) => { for (const [a, b, c, r] of [[10, 152, 270, 26], [-80, 42, 240, 22], [-150, 88, 330, 20], [-20, 17, 170, 12], [95, 17, 194, 12], [-115, 17, 150, 12], [8, 17, 176, 12]]) { const p = at(a, b, c); eyes(x, p, r * 1.6); x.fillStyle = '#ff3b22'; for (const s of [-1, 1]) { x.beginPath(); x.ellipse(p.x + s * r * .8, p.y, r * .6, r * .28, s * .3, 0, 7); x.fill(); } } } });

// ---- Page 4: more robots at the harbor

const harbor = (put, fog, k) => { put(flat('deck'), { ink: .4 }); put(flat('sea', 4000, 1600, 0, 1020, 1), { fade: [fog, .3], ink: .5 }); for (const [x, z, t] of [[210, 280, .2], [-190, 330, 2.9], [40, 460, .1]]) put(crane(), { at: [x, 0, z], turn: [0, t, 0], fade: [fog, k * (z / 500)], ink: .7 }); };
const stack = (put, x, z, t, n, o = {}) => { for (let i = 0; i < n; i++) put(crate(['boxA', 'boxB', 'boxC'][(i + Math.abs(x)) % 3]), { at: [x + R(-3, 3), i * 24, z], turn: [0, t, 0], ...o }); };
panel('4a', { size: [1080, 680], eye: [40, 60, -240], look: [0, 82, 0], fov: 44, sun: [-120, 80, -60], shade: '#24506e', reach: 420,
  sky: (x, w, h) => { ramp('#3b7f92', '#8fc7c0', '#e6ecc8')(x, w, h); sunny(x, w, h, .3, .4, .09, '#fbffe0'); dots(x, w, h, '#3b7f9288', .8, -.7, 28); },
  build: put => { harbor(put, '#9fcfc6', .75); stack(put, 150, 60, -.3, 3); stack(put, 92, 120, .1, 2, { fade: ['#9fcfc6', .15] }); stack(put, -160, 80, .35, 4); stack(put, -100, 150, -.1, 2, { fade: ['#9fcfc6', .2] }); stack(put, 0, 230, 0, 3, { fade: ['#9fcfc6', .4], ink: .7 });
    put(drone('kestrel'), { at: [-8, 84, -70], turn: [-.16, PI - .5, .24], size: 1.15 }); },
  over: (x, w, h) => { for (const [y, a] of [[.8, .5], [.66, .35]]) { x.fillStyle = `rgba(230,240,225,${a * .5})`; for (let i = 0; i < 7; i++) { x.beginPath(); x.ellipse(w * (i / 6 + R(-.05, .05)), h * (y + R(-.03, .03)), w * .17, h * .035, 0, 0, 7); x.fill(); } } } });
panel('4b', { size: [560, 640], eye: [0, 36, -170], look: [0, 40, 0], fov: 40, sun: [-60, 120, -60], shade: '#101b38', reach: 200,
  sky: ramp('#0b1430', '#16304a'), build: put => { put(flat('wall2'), { fade: ['#0b1430', .6], ink: .4 }); for (const s of [-1, 1]) for (let i = 0; i < 5; i++) put(crate(i % 2 ? 'boxB' : 'boxA', 90), { at: [s * 62, i * 24, 0], turn: [0, PI / 2 - s * .12, 0], fade: ['#0b1430', .45] }); put(BOTS.dozer(), { at: [0, 0, 90], fade: ['#0b1430', .8], ink: .5 }); put(BOTS.scuttler(), { at: [12, 0, 20], fade: ['#0b1430', .78], ink: .5 }); put(BOTS.scuttler(), { at: [-16, 0, 40], fade: ['#0b1430', .8], ink: .5 }); },
  over: (x, w, h) => { for (const [a, b, r] of [[.5, .44, 44], [.38, .56, 24], [.6, .6, 26], [.46, .7, 32], [.57, .3, 20], [.41, .33, 18], [.53, .17, 14], [.62, .75, 20]]) { const p = { x: a * w, y: b * h }; eyes(x, p, r * 1.7); for (const s of [-1, 1]) { x.fillStyle = '#ff3b22'; x.beginPath(); x.ellipse(p.x + s * r, p.y, r * .7, r * .36, s * .35, 0, 7); x.fill(); x.fillStyle = '#ffe0b0'; x.beginPath(); x.ellipse(p.x + s * r, p.y, r * .28, r * .16, s * .35, 0, 7); x.fill(); } } } });
cockpit('4c', [620, 640], .22, (x, w, h) => { ramp('#123a52', '#2f8f98')(x, w, h); rays(x, w, h, w * .5, h * .45, '#0b1f3077', 40, .3, .6); }, swarm, [0, -4, 0], 30, -.06);
panel('4d', { size: [1080, 800], eye: [-30, 62, -270], look: [0, 60, 0], fov: 44, sun: [-90, 110, -90], shade: '#24406a', reach: 340, roll: -.04,
  sky: (x, w, h) => { ramp('#2b6d86', '#8fd0c0', '#fff0b0')(x, w, h); rays(x, w, h, w * .45, h * .5, '#ffffff77', 50, .22, .55); },
  build: put => { harbor(put, '#9fcfc6', .7); stack(put, 190, 120, -.4, 4, { ink: .8 }); stack(put, -200, 130, .4, 4, { ink: .8 }); put(BOTS.hailstorm(), { at: [-78, 0, 70], turn: [0, .25, 0], size: 1.35 }); put(BOTS.dozer(), { at: [44, 0, -50], turn: [.04, -.3, 0], size: 1.35 });
    for (const [n, x, z, t] of [['scuttler', 120, 30, -.4], ['scuttler', -84, -70, .4], ['thumper', 78, 110, -.1], ['tusk', -34, 10, .2], ['thumper', 150, 90, -.4], ['scuttler', 10, 150, 0], ['thumper', -160, 60, .3]]) put(BOTS[n](), { at: [x, n === 'tusk' ? 6 : 0, z], turn: [0, t, 0], size: 1.05 });
  },
  over: (x, w, h, at) => { for (const [a, b] of [[-96, 118], [-80, 122], [-64, 118]]) { const p = at(a, b, 30); flash(x, { x: p.x, y: p.y - 30 }, 46); } } });

// ---- Page 5: on the run

const citadel = (put, fire) => { put(keep(), { at: [0, 0, 330], size: 1.5, fade: [fire, .4], ink: .7 }); put(rampart(260, 60), { at: [210, 0, 260], turn: [0, -.15, 0], fade: [fire, .25], ink: .8 }); put(rampart(260, 60), { at: [-210, 0, 260], turn: [0, .15, 0], fade: [fire, .25], ink: .8 }); };
panel('5a', { size: [1080, 720], eye: [-30, 56, -240], look: [0, 74, 0], fov: 46, sun: [60, 100, -100], shade: '#3e2560', reach: 420,
  sky: (x, w, h) => { ramp('#2c1850', '#7c2f7a', '#f0703a', '#ffc860')(x, w, h); dots(x, w, h, '#2c185088', .95, -.5, 28); },
  build: put => { put(flat('floor'), { ink: .5 }); citadel(put, '#8a3a62'); for (const [x, y, z, r] of [[90, 90, 270, 34], [-120, 60, 230, 30]]) put(blast(r), { at: [x, y, z], ink: .8 }); put(column(190, 26, 'soot', .3), { at: [100, 120, 300], fade: ['#5a2a5a', .3], ink: .8 }); put(column(170, 22, 'soot', .35), { at: [-110, 90, 280], fade: ['#5a2a5a', .3], ink: .8 });
    for (const [n, x, z, t, k] of [['walker', 96, 40, 2.5, 1], ['lancer', 30, -20, 2.8, 1.2], ['scuttler', -20, 20, 3.4, 1.2], ['lancer', -84, 10, 3.6, 1.2], ['mite', 0, -90, 2.9, 1.3], ['mite', 60, -84, 2.7, 1.3], ['mite', -50, -80, 3.5, 1.3], ['tusk', 140, -20, 2.4, 1.1], ['thumper', -130, 50, 3.7, 1.2]]) put(BOTS[n](), { at: [x, n === 'tusk' ? 6 : 0, z], turn: [0, t, 0], size: k });
    hero = put(drone('kestrel'), { at: [-46, 112, -40], turn: [-.6, PI - .3, .22], size: .85 }); },
  over: (x, w, h, at) => shoot(x, at, -110, 14) });
panel('5b', { size: [560, 640], eye: [4, 96, -150], look: [0, 64, 0], fov: 46, sun: [80, 60, -100], shade: '#2b1244', reach: 200,
  sky: (x, w, h) => { ramp('#14081f', '#5a0f2a')(x, w, h); rays(x, w, h, w * .5, h * .5, '#d9261e77', 30, .2, .7); }, build: put => put(BOTS.warlord(), { turn: [0, .12, 0], size: 1.05 }),
  over: (x, w, h, at) => { const p = at(3, 78, -54); eyes(x, p, 130); star(x, p.x, p.y, 84, '#ff3b22', 12, 6); star(x, p.x, p.y, 44, '#fff0c0', 9); } });
panel('5c', { size: [620, 640], eye: [30, 30, -230], look: [0, 74, 0], fov: 46, sun: [90, 110, -80], shade: '#3e2560', reach: 420,
  sky: (x, w, h) => { ramp('#7c2f7a', '#f0703a', '#ffd98a')(x, w, h); dots(x, w, h, '#7c2f7a77', .9, -.6, 26); },
  build: put => { put(flat('floor'), { ink: .5 }); put(BOTS.broadside(), { at: [20, 0, 0], turn: [0, -.25, 0], size: 1.35 }); put(BOTS.overseer(), { at: [-74, 0, 110], turn: [0, .2, 0], size: 1.2 }); put(BOTS.overseer(), { at: [100, 0, 130], turn: [0, -.2, 0], size: 1.2 }); put(drone('gnat'), { at: [-36, 128, -20], turn: [-.4, .3, .2], size: 1.3 });
    for (const [n, x, z] of [['scuttler', -50, -50], ['lancer', 86, -30], ['mite', 20, -100], ['mite', -20, -84], ['mite', 56, -90]]) put(BOTS[n](), { at: [x, 0, z], turn: [0, -x * .004, 0], size: 1.1 }); for (const [x, y, z] of [[60, 150, 20], [10, 176, 60], [96, 188, 80], [-90, 176, 60]]) put(drone(x % 4 ? 'stinger' : 'midge'), { at: [x, y, z], turn: [-.4, R(-.3, .3), R(-.2, .2)] });
    for (let i = 0; i < 40; i++) put(i % 2 ? drone('midge') : BOTS.walker(), { at: [R(-260, 260), i % 2 ? R(150, 320) : 0, R(260, 460)], turn: [0, R(-.3, .3), 0], fade: ['#6a2a62', .75], ink: .35 }); } });
panel('5d', { size: [1080, 720], eye: [40, 52, -190], look: [0, 62, 0], fov: 42, sun: [90, 130, -90], shade: '#3f4a90', reach: 260,
  sky: (x, w, h) => { ramp('#f0703a', '#ffc04a', '#fff0b0')(x, w, h); rays(x, w, h, w * .5, h * .5, '#ffffffaa', 60, .22, .6); },
  build: put => { hero = put(drone('kestrel'), { at: [0, 66, -40], turn: [-.38, -.24, -.16], size: 1.75 }); },
  over: (x, w, h, at) => { for (const s of [-1, 1]) { const a = gun(at, s, -27), b = gun(at, s, -72); tracer(x, a, b, 60); flash(x, a, 74); } } });

// ---- Page 6: their base

panel('6a', { size: [1080, 720], eye: [0, 96, -330], look: [0, 74, 0], fov: 44, sun: [-120, 70, -60], shade: '#4a3a7a', reach: 520,
  sky: (x, w, h) => { ramp('#2a4a86', '#8a6ab0', '#ff9a7a', '#ffe0a0')(x, w, h); sunny(x, w, h, .5, .52, .24, '#fff4c8'); rays(x, w, h, w * .5, h * .52, '#fff4c855', 26, .2, .9); },
  build: put => { put(flat('floor'), { ink: .5 }); put(keep(), { at: [0, 0, 260], size: 1.25, fade: ['#7a5a8a', .2] }); for (const [x, t] of [[172, -.28], [0, 0], [-172, .28]]) put(rampart(176, 48), { at: [x, 0, 110 + (x ? 26 : 0) * -1], turn: [0, t, 0] }); for (const x of [-190, -68, 68, 190]) put(post(), { at: [x, 4, x * x > 9000 ? -30 : 20], turn: [0, -x * .002, 0], size: 1.1 });
    for (const [x, z] of [[-20, -60], [30, -90], [110, -100], [-120, -90]]) put(BOTS.walker(), { at: [x, 0, z], turn: [0, -x * .003, 0], size: .55 }); for (const [x, y] of [[120, 170], [90, 196], [-110, 180], [-140, 156], [-70, 206]]) put(drone('stinger'), { at: [x, y, 60], turn: [-.2, 0, 0], ink: .7 });
    for (const [x, z, w, h] of [[250, -170, 260, 40], [-250, -180, 260, 46]]) put(mesa(w, h), { at: [x, -6, z], fade: ['#2a2348', .75] }); } });
war_room('6b', [560, 660], '#1c5a6b', 4, -.2);
panel('6c', { size: [620, 660], eye: [10, 14, -120], look: [0, 44, 0], fov: 50, sun: [-90, 80, -70], shade: '#5a4a86', reach: 260,
  sky: (x, w, h) => { ramp('#5aa7c8', '#bfe3d0', '#ffe9b0')(x, w, h); cloud(x, w * .25, h * .2, 90, '#ffffff'); cloud(x, w * .82, h * .34, 70, '#ffffffcc'); },
  build: put => { put(flat('grass'), { ink: .5 }); put(flat('road', 900, 70, 0, 20, .3), { ink: .5 }); put(house(86, 48, 56, 'cream', 'roofA'), { at: [70, 0, 130], turn: [0, -.2, 0], ink: .8 }); put(house(86, 48, 56, 'sky', 'roofB'), { at: [-60, 0, 150], turn: [0, .2, 0], ink: .8 }); put(oak(18), { at: [6, 0, 120], ink: .8 });
    for (const [c, x, z, k, a, t] of [['orange', 26, -10, 1.15, 1, PI + .3], ['jacket', 6, -4, 1.3, 0, PI], ['teal', -14, -14, .8, 1, PI - .2], ['brick', -34, 0, 1.2, 1, PI - .3], ['gold', 44, 6, 1, 0, PI + .2], ['plum', -54, 16, 1.15, 0, PI]]) put(person(c, k, a), { at: [x, 0, z], turn: [0, t, 0] });
    put(drone('kestrel'), { at: [-16, 76, 40], turn: [-.7, PI - .5, .3], size: .7 }); } });
panel('6d', { size: [1080, 840], eye: [40, 150, -260], look: [0, 74, 0], fov: 46, sun: [100, 120, -80], shade: '#3a3070', reach: 460,
  sky: (x, w, h) => { ramp('#ff8a5a', '#ffd98a')(x, w, h); }, build: put => { put(flat('floor'), { ink: .5 }); put(keep(), { at: [-20, 0, 250], size: 1.3 }); for (const [x, t] of [[190, -.28], [16, 0], [-158, .28]]) put(rampart(178, 48), { at: [x, 0, x === 16 ? 130 : 104], turn: [0, t, 0] }); put(post(), { at: [100, 4, 10], turn: [.0, -.5, 0], size: 1.35 }); put(post(), { at: [-150, 4, 0], turn: [0, .5, 0], size: 1.35 }); put(blast(34), { at: [-66, 34, 90] }); put(blast(16), { at: [170, 56, 90] }); put(column(130, 16, 'soot', -.3), { at: [-76, 70, 120] });
    hero = put(drone('kestrel'), { at: [44, 120, -90], turn: [-.42, PI - .5, .24], size: 1.25 }); },
  over: (x, w, h, at) => { rays(x, w, h, w * .5, h * .5, '#ffffff55', 50, .5, .5); shoot(x, at, -170, 26); } });
// ---- The closing page: the base is gone, and one chip still has power

Object.assign(mats, { pcb: M(0x1f8a5b), pcb2: M(0x166b48), trace: M(0xe9c25a), chip: M(0x23262f), pin: M(0xd9dee2), dead: M(0x2a1416), shell2: M(0x8e2b22) });
const rubble = (w, h, n = 40) => made(g => { add(g, new THREE.ConeGeometry(w * .55, h * .8, 9), 'wall2', 0, h * .4, 0); for (let i = 0; i < n; i++) { const t = Math.sqrt(rnd()), a = rnd() * 7; add(g, box(R(8, 26), R(6, 18), R(8, 22), 1), ['wall', 'wall2', 'wall', 'iron', 'floor'][i % 5], Math.cos(a) * w * .52 * t, (1 - t) * h * .9 + 3, Math.sin(a) * w * .4 * t, rnd(), rnd() * 6, rnd()); } });
const off = g => { g.traverse(m => { if (m.isMesh && m.material === mats.red) m.material = mats.dead; }); return g; };   // its red lights are out
panel('7a', { size: [1080, 700], eye: [20, 62, -240], look: [0, 84, 0], fov: 44, sun: [-110, 90, -70], shade: '#4a4a86', reach: 460,
  sky: (x, w, h) => { ramp('#3f7fb0', '#9fd0cc', '#ffd9a0', '#ffb27a')(x, w, h); sunny(x, w, h, .24, .56, .1, '#fff6d0'); rays(x, w, h, w * .24, h * .56, '#fff6d055', 30, .16, .7); },
  build: put => { put(flat('floor'), { ink: .5 }); const far = { fade: ['#b08a96', .25], ink: .8 };
    put(rubble(260, 90, 60), { at: [-20, 0, 270], ...far }); put(made(g => { add(g, box(70, 120, 55, 1.5), 'wall2', 0, 50, 0); add(g, box(42, 4, 2, .5), 'dead', 0, 78, -28); for (const [x, y, z] of [[-22, 112, 0], [4, 118, -8], [24, 108, 6]]) add(g, box(20, R(14, 34), 44, 1), 'wall2', x, y, z, 0, 0, R(-.3, .3)); }), { at: [40, -8, 280], turn: [0, .2, .24], ...far }); put(made(g => { add(g, box(56, 84, 50, 1.5), 'wall2', 0, 36, 0); add(g, box(30, 4, 2, .5), 'dead', 0, 58, -26); add(g, cyl(1.5, 2.5, 34, 8), 'wall', 10, 92, 0, 0, 0, .5); }), { at: [-100, -8, 270], turn: [0, -.2, -.3], ...far });
    put(made(g => { add(g, new THREE.SphereGeometry(20, 24, 16), 'dead'); add(g, ring(26, 5), 'wall', 0, 0, -2, PI / 2 - .2); }), { at: [-66, 18, 170], turn: [.2, .3, .4] });
    for (const [x, z, t, l] of [[190, 150, -.1, 110], [-210, 140, .12, 120]]) put(off(rampart(l, 44)), { at: [x, -8, z], turn: [.0, x > 0 ? -.3 : .3, t], ink: .9 }); for (const [x, z, w, h] of [[100, 140, 90, 26], [-130, 130, 80, 22], [10, 160, 110, 24]]) put(rubble(w, h, 22), { at: [x, 0, z], ink: .9 });
    for (const [x, y, z, r, h] of [[30, 118, 290, 20, 170], [-96, 78, 280, 15, 150], [130, 20, 170, 10, 120]]) put(column(h, r, 'soot', -.35), { at: [x, y, z], fade: ['#8a7f98', .35], ink: .8 });
    put(off(BOTS.walker()), { at: [120, -22, 60], turn: [.25, .7, .5], size: .8 }); hero = put(drone('kestrel'), { at: [-34, 104, -70], turn: [-.85, .4, .2], size: 1.2 }); } });
panel('7b', { size: [660, 660], eye: [4, 24, -130], look: [0, 44, 0], fov: 50, sun: [80, 90, -90], shade: '#5a4a86', reach: 280,
  sky: (x, w, h) => { ramp('#4aa3cf', '#bfe6dc', '#fff0bd')(x, w, h); rays(x, w, h, w * .5, h * .3, '#ffffff88', 40, .16, .6); },
  build: put => { put(flat('grass'), { ink: .5 }); put(house(86, 48, 56, 'cream', 'roofA'), { at: [76, 0, 150], turn: [0, -.2, 0], ink: .8 }); put(house(86, 48, 56, 'sky', 'roofB'), { at: [-70, 0, 160], turn: [0, .2, 0], ink: .8 }); put(oak(18), { at: [4, 0, 150], ink: .8 });
    const coats = ['orange', 'jacket', 'teal', 'brick', 'gold', 'plum', 'moss', 'sky']; for (let row = 0; row < 3; row++) for (let i = -4; i <= 4; i++) put(person(coats[(i + 4 + row * 3) % 8], R(.9, 1.2) * (row === 0 && i % 3 === 0 ? .8 : 1), (i + row) % 3 ? 2 : 1, true), { at: [i * 17 + row * 7 + R(-3, 3), 0, -34 + row * 24], turn: [0, R(-.25, .25), R(-.06, .06)] });
    put(drone('kestrel'), { at: [2, 96, 20], turn: [-.75, -.25, -.18], size: .9 }); },
  over: (x, w, h) => { for (let i = 0; i < 70; i++) { x.save(); x.translate(R(0, w), R(0, h * .62)); x.rotate(R(0, 6)); x.fillStyle = ['#ff8a1f', '#35d3d6', '#ffe14a', '#ff5a3c', '#ffffff'][i % 5]; x.strokeStyle = '#15121a'; x.lineWidth = 3; x.beginPath(); x.rect(-9, -5, 18, 10); x.fill(); x.stroke(); x.restore(); } } });
war_room('7c', [560, 660], '#1c5a6b', -1, .2);
const bolt = (x, a, b, w) => { const n = 7, pts = [a]; for (let i = 1; i < n; i++) { const t = i / n, d = Math.hypot(b.x - a.x, b.y - a.y) * .13 * (1 - t * .4); pts.push({ x: a.x + (b.x - a.x) * t + R(-d, d), y: a.y + (b.y - a.y) * t + R(-d, d) }); } pts.push(b); for (const [k, c] of [[3.4, '#0c2b4a'], [2, '#4fe3ff'], [.8, '#ffffff']]) { x.strokeStyle = c; x.lineWidth = w * k; x.lineJoin = 'miter'; x.beginPath(); pts.forEach((p, i) => i ? x.lineTo(p.x, p.y) : x.moveTo(p.x, p.y)); x.stroke(); } };
panel('7d', { size: [1080, 880], eye: [-16, 112, -146], look: [-2, 14, 14], fov: 46, sun: [-70, 90, -20], shade: '#1d2350', reach: 200,
  sky: ramp('#0b1026', '#1f2a55'),
  build: put => { put(flat('night'), { fade: ['#141a3a', .35], ink: .5 });
    put(made(g => {   // the body, lying on its back edge, with the lid torn open
      add(g, box(108, 22, 84, 7), 'rust', 0, 8, 0); add(g, box(88, 4, 64, 2), 'black', 0, 18, 0); add(g, box(82, 2.4, 58, .8), 'pcb', 0, 20, 0);
      for (let i = 0; i < 9; i++) { const z = -24 + i * 6; add(g, box(R(14, 26), .7, 1.1, .1), 'trace', -26 + R(-3, 3), 21.4, z); add(g, box(R(14, 26), .7, 1.1, .1), 'trace', 26 + R(-3, 3), 21.4, z); add(g, box(1.1, .7, R(6, 14), .1), 'trace', -18 + i * 4.5, 21.4, i % 2 ? 20 : -20); }
      add(g, box(25, 6, 25, 1), 'chip', 0, 24, 0); add(g, box(17, 1.4, 17, .6), 'steel', 0, 27.4, 0); add(g, box(9, 1.2, 9, .4), 'cyan', 0, 28.4, 0); for (let i = -4; i <= 4; i++) for (const s of [-1, 1]) { add(g, box(4, 1.6, 1.3, .3), 'pin', s * 14, 22.4, i * 2.6); add(g, box(1.3, 1.6, 4, .3), 'pin', i * 2.6, 22.4, s * 14); }
      for (const [x, z, a, b] of [[-29, -17, 11, 7], [-30, 14, 8, 12], [29, -14, 9, 13], [27, 17, 13, 7]]) { add(g, box(a, 4, b, .7), 'chip', x, 22.6, z); for (let i = -1; i <= 1; i++) for (const s of [-1, 1]) add(g, box(1.2, 1.4, 2.4, .2), 'pin', x + i * a * .3, 21.8, z + s * b * .6); }
      for (const [x, z, m] of [[-17, 22, 'boxC'], [-10, 24, 'boxB'], [16, -23, 'boxA'], [10, -24, 'boxC'], [37, 2, 'boxB'], [-38, -2, 'boxA']]) add(g, cyl(2.4, 2.4, 8, 16), m, x, 25, z);
      const lid = (pts, m, x, y, z, rx, ry, rz) => add(g, slab(pts, 5, 1), m, x, y, z, rx, ry, rz);   // jagged pieces of the shell around the hole
      lid([[-56, -44], [-30, -44], [-36, -32], [-24, -26], [-38, -14], [-30, -2], [-42, 8], [-33, 20], [-44, 30], [-34, 44], [-56, 44]], 'rust', 0, 20, 0, 0, 0, .1); lid([[56, -44], [22, -44], [30, -34], [40, -30], [34, -16], [45, -6], [36, 6], [46, 16], [38, 30], [44, 44], [56, 44]], 'rust', 0, 20, 0, 0, 0, -.1);
      lid([[-34, 44], [-26, 32], [-12, 38], [0, 29], [12, 37], [26, 31], [40, 44]], 'shell2', 0, 21, 0, 0, 0, 0); lid([[-20, -16], [4, -20], [18, -4], [6, 4], [12, 16], [-10, 14], [-22, 4]], 'rust', -70, 2, -36, .3, .6, -.25); lid([[-12, -10], [10, -12], [6, 2], [12, 10], [-8, 9]], 'shell2', 74, 1, -44, .2, 1, .3);
      for (const [x, m, r] of [[-20, 'red', 9], [-8, 'boxC', 12], [14, 'boxB', 10]]) { const c = add(g, new THREE.TorusGeometry(r, 1.1, 8, 30, PI * 1.05), m, x, 20, -34); c.rotation.set(.35, .5, 0); }
    }), { at: [0, 0, 4], turn: [-.1, .16, .05] });
    const t = off(MODELS.turret()); put(t, { at: [-52, 26, 84], turn: [.1, .75, -.42], size: 1.45 });
    put(made(g => { limb(g, thigh(), V(0, 10, 0), V(46, 16, 22), 1.1); limb(g, shin(), V(92, 6, -12), V(46, 16, 22), 1.1); const f = foot(); f.position.set(94, 8, -16); f.rotation.z = 1.2; g.add(f); }), { at: [52, 0, 40] }); put(made(g => { limb(g, thigh(), V(0, 8, 0), V(-42, 8, -26), 1.1); const f = foot(); f.position.set(-70, 7, -54); f.rotation.x = 1.3; g.add(f); }), { at: [-56, 0, 6] });
    for (let i = 0; i < 26; i++) { const a = R(0, 6.28), d = R(78, 150); put(made(g => add(g, box(R(4, 14), R(3, 8), R(4, 12), .8), ['wall', 'iron', 'wall2', 'steel', 'rust'][i % 5])), { at: [Math.cos(a) * d, 2, Math.sin(a) * d], turn: [rnd(), rnd() * 6, rnd()] }); } put(column(110, 12, 'soot', -.2), { at: [70, 10, 110], fade: ['#1f2a55', .4] }); },
  over: (x, w, h, at) => { const c = at(-1, 33, 3); eyes(x, c, 150, '#4fe3ff'); eyes(x, c, 60, '#aef6ff'); for (const [a, b, z] of [[-34, 52, -14], [30, 58, -8], [-12, 74, 10], [38, 26, -34], [-40, 26, 30], [14, 78, 18]]) bolt(x, c, at(a, b, z), 7); star(x, c.x, c.y, 66, '#4fe3ff', 11, 6); star(x, c.x, c.y, 38, '#ffffff', 9); for (let i = 0; i < 16; i++) { const a = R(0, 6.28), d = R(90, 330); star(x, c.x + Math.cos(a) * d, c.y + Math.sin(a) * d * .8, R(5, 13), i % 3 ? '#aef6ff' : '#ffe14a', 4); }
    const g = x.createRadialGradient(c.x, c.y, w * .3, c.x, c.y, w * .72); g.addColorStop(0, '#05081a00'); g.addColorStop(1, '#05081acc'); x.fillStyle = g; x.fillRect(0, 0, w, h); } });
window.panels = Object.keys(PANELS);
