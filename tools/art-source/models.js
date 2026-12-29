// The 3D models for Drone Warrior. render.mjs photographs them from above for the game,
// and from an angle for the title page and icon. Forward is -Z. One unit is one game unit.
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
const M = (color, o = {}) => new THREE.MeshStandardMaterial({ color, roughness: .5, metalness: .25, ...o });
const glow = (color, k = 1.6) => new THREE.MeshStandardMaterial({ color: 0x000000, emissive: color, emissiveIntensity: k });
const mats = {
  shell: M(0xf1f5f4), teal: M(0x12a5a8), dark: M(0x27313a), steel: M(0x7d8a94, { metalness: .6 }), orange: M(0xff8a1f),
  rust: M(0xb5382c), char: M(0x3a3336), iron: M(0x5b5558, { metalness: .5 }), bone: M(0xd8b9a0),
  cyan: glow(0x35f0ff), red: glow(0xff2a1a, 2), hot: glow(0xff9a1a, 1.8), green: glow(0x55ff88),
};
const add = (g, geo, mat, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) => {
  const m = new THREE.Mesh(geo, mats[mat]); m.position.set(x, y, z); m.rotation.set(rx, ry, rz); m.castShadow = m.receiveShadow = true; g.add(m); return m;
};
const box = (w, h, d, r = 1) => new RoundedBoxGeometry(w, h, d, 3, Math.min(r, w / 2.01, h / 2.01, d / 2.01));
const cyl = (a, b, h, n = 32) => new THREE.CylinderGeometry(a, b, h, n);
const ring = (r, t) => { const g = new THREE.TorusGeometry(r, t, 12, 48); g.rotateX(Math.PI / 2); return g; };
// a tapering slab seen from above, from a list of [x, z]
const slab = (pts, h, bevel = 1) => {
  const s = new THREE.Shape(pts.map(p => new THREE.Vector2(p[0], -p[1])));
  const g = new THREE.ExtrudeGeometry(s, { depth: h, bevelEnabled: true, bevelSize: bevel, bevelThickness: bevel, bevelSegments: 3 });
  g.rotateX(-Math.PI / 2); return g;
};
const mirror = pts => [...pts, ...pts.slice().reverse().map(([x, z]) => [-x, z])];
const blades = (g, x, y, z, r) => { for (const a of [.5, .5 + Math.PI / 2]) add(g, box(r * 1.9, .5, 2.2, .2), 'dark', x, y, z, 0, a, 0); };

// Your first drone: four guarded rotors, twin guns
function kestrel(withBlades) {
  const g = new THREE.Group();
  for (const [x, z] of [[-18, -13], [18, -13], [-17, 16], [17, 16]]) {
    const len = Math.hypot(x, z), a = Math.atan2(x, z);
    add(g, box(5, 3, len, 1), 'dark', x / 2, 0, z / 2, 0, a, 0);
    add(g, ring(11.5, 1.6), z < 0 ? 'shell' : 'teal', x, 1, z);
    add(g, cyl(2.8, 3.4, 5), 'steel', x, 1, z);
    if (withBlades) blades(g, x, 3.4, z, 10);
  }
  add(g, slab(mirror([[3, -23], [7.5, -10], [9, 4], [6, 17], [4, 20]]), 6, 1.4), 'shell', 0, -1, 0);
  add(g, slab(mirror([[1.4, -13], [4.6, -4], [4.8, 6], [2.8, 12]]), 2.4, .8), 'teal', 0, 6, 0);
  add(g, box(4.6, 2, 8, .9), 'dark', 0, 9.2, -5);
  add(g, box(3, 1.2, 5, .5), 'cyan', 0, 10.2, -5.5);
  for (const s of [-1, 1]) {
    add(g, cyl(1.3, 1.3, 17), 'dark', s * 5.6, 1, -19, Math.PI / 2);
    add(g, cyl(1.8, 1.8, 4), 'orange', s * 5.6, 1, -24, Math.PI / 2);
    add(g, box(2.2, 2, 5, .6), 'cyan', s * 4, 3.5, 19);
  }
  return g;
}
// The enemy drone: three rotors, blades forward, one red eye
function stinger(withBlades) {
  const g = new THREE.Group();
  for (const [x, z] of [[-15, -5], [15, -5], [0, 17]]) {
    add(g, box(5, 3, Math.hypot(x, z), 1), 'char', x / 2, 0, z / 2, 0, Math.atan2(x, z), 0);
    add(g, ring(9.5, 1.5), 'char', x, 1, z); add(g, cyl(2.4, 3, 4), 'iron', x, 1, z);
    if (withBlades) blades(g, x, 3, z, 8);
  }
  add(g, slab(mirror([[1.5, -21], [6, -8], [9, 2], [4, 10]]), 5, 1.2), 'rust', 0, 0, 0);
  add(g, slab(mirror([[1, -15], [3, -6], [3.4, 3], [1.4, 7]]), 2, .6), 'char', 0, 5.6, 0);
  add(g, new THREE.SphereGeometry(3.1, 24, 16), 'red', 0, 7.4, -4);
  for (const s of [-1, 1]) add(g, slab([[s * 6, -8], [s * 9.5, -21], [s * 9, -5]], 2.4, .5), 'bone', 0, 1.5, 0);
  return g;
}
// The walking war robot, in pieces so that its legs and guns can move
function hull() {
  const g = new THREE.Group();
  add(g, slab(mirror([[13, -30], [25, -20], [28, 8], [20, 27], [10, 31]]), 13, 2.5), 'rust', 0, 0, 0);
  add(g, slab(mirror([[10, -25], [18, -16], [20, 6], [14, 17]]), 4, 1.5), 'char', 0, 14.5, 0);
  for (const s of [-1, 1]) {
    for (const z of [-19, 19]) add(g, cyl(8.5, 9.5, 12), 'iron', s * 25, 5, z), add(g, cyl(5, 5, 3), 'char', s * 25, 12, z);
    add(g, box(3, 3, 20, 1), 'bone', s * 23.5, 15.5, -1);
  }
  add(g, box(25, 5, 11, 1.2), 'char', 0, 15.5, 25);
  for (let i = -2; i <= 2; i++) add(g, box(3, 3, 8, .6), 'hot', i * 4.6, 17.5, 25);
  return g;
}
function turret() {
  const g = new THREE.Group();
  add(g, cyl(16, 18, 8, 8), 'iron', 0, 0, 0, 0, Math.PI / 8);
  add(g, slab(mirror([[6, -17], [12, -8], [12, 7], [7, 14]]), 7, 1.6), 'rust', 0, 5, 0);
  for (const s of [-1, 1]) {
    add(g, box(6, 6, 20, 1.2), 'char', s * 14.5, 6, -6);
    add(g, cyl(2.3, 2.3, 24), 'iron', s * 14.5, 6, -26, Math.PI / 2); add(g, cyl(3.3, 3.3, 6), 'char', s * 14.5, 6, -36, Math.PI / 2);
  }
  add(g, box(12, 3, 4, 1), 'red', 0, 13.2, -10); add(g, cyl(1, 1, 5), 'bone', 7, 14, 8);
  return g;
}
const thigh = () => { const g = new THREE.Group(); add(g, box(13, 9, 38, 3), 'iron'); add(g, box(8, 4, 22, 1.5), 'rust', 0, 4.5, 0); return g; };
const shin = () => { const g = new THREE.Group(); add(g, slab([[-7, 18], [7, 18], [4.5, -18], [-4.5, -18]], 7, 1.2), 'char'); add(g, cyl(7.5, 7.5, 9), 'iron', 0, 4, 18); add(g, box(3, 2, 22, .8), 'bone', 0, 8.5, 0); return g; };
const foot = () => { const g = new THREE.Group(); add(g, cyl(10, 13, 6, 6), 'iron'); add(g, cyl(6, 6, 4), 'rust', 0, 4, 0); for (let i = 0; i < 3; i++) { const a = i * 2.094; add(g, box(6, 4, 9, 1), 'char', Math.sin(a) * 12, -1, Math.cos(a) * 12, 0, a, 0); } return g; };
function wreck() {
  const g = hull(); g.traverse(o => { if (o.isMesh) o.material = M(o.material.emissiveIntensity > 1 ? 0x111111 : 0x2c2928, { roughness: .95 }); });
  const t = thigh(); t.position.set(34, 0, 20); t.rotation.y = 1.1; const f = foot(); f.position.set(-38, 0, -12);
  for (const o of [t, f]) { o.traverse(m => { if (m.isMesh) m.material = M(0x3a3533, { roughness: .95 }); }); g.add(o); }
  return g;
}
function repair() {
  const g = new THREE.Group(); add(g, box(24, 12, 24, 3), 'shell'); add(g, box(26, 4, 26, 2), 'teal', 0, -2, 0);
  add(g, box(15, 2, 5, .8), 'green', 0, 6.5, 0); add(g, box(5, 2, 15, .8), 'green', 0, 6.5, 0); return g;
}
function walker() {   // the whole robot, for the title page
  const g = new THREE.Group(), h = hull(); h.position.y = 46; g.add(h);
  const t = turret(); t.position.y = 66; t.rotation.y = -.25; g.add(t);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
    const hip = new THREE.Vector3(sx * 25, 50, sz * 19), knee = new THREE.Vector3(sx * 56, 58, sz * 36), toe = new THREE.Vector3(sx * 66, 4, sz * 46);
    const limb = (m, a, b) => { m.position.copy(a).add(b).multiplyScalar(.5); m.lookAt(b); m.scale.z = a.distanceTo(b) / 36; g.add(m); };
    limb(thigh(), hip, knee); limb(shin(), toe, knee); const f = foot(); f.position.copy(toe); g.add(f);
  }
  return g;
}
const MODELS = { kestrel, stinger, hull, turret, thigh, shin, foot, wreck, repair };
const SIZE = { kestrel: 72, stinger: 64, hull: 84, turret: 92, thigh: 48, shin: 56, foot: 44, wreck: 124, repair: 36 };

function stage(w, h, bright = 1.25) {
  const r = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
  r.setSize(w, h); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap; r.toneMapping = THREE.ACESFilmicToneMapping; r.toneMappingExposure = bright;
  const s = new THREE.Scene(); s.add(new THREE.HemisphereLight(0xdfefff, 0x8a7460, 2.1));
  const sun = new THREE.DirectionalLight(0xfff2dd, 3.2); sun.position.set(-45, 120, -60); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .3;
  Object.assign(sun.shadow.camera, { left: -130, right: 130, top: 130, bottom: -130, far: 400 }); s.add(sun);
  return { r, s, sun };
}
// Pictures are 3 times their size in the game. They are drawn at double that and shrunk, for clean edges.
window.above = (name) => {
  const n = SIZE[name], { r, s } = stage(n * 6, n * 6, .72), cam = new THREE.OrthographicCamera(-n / 2, n / 2, n / 2, -n / 2, 1, 500);
  cam.position.set(0, 250, 0); cam.up.set(0, 0, -1); cam.lookAt(0, 0, 0); s.add(MODELS[name]()); r.render(s, cam); return shrink(r, n * 3, n * 3);
};
const shrink = (r, w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(r.domElement, 0, 0, w, h); r.dispose(); r.forceContextLoss(); return c.toDataURL('image/png').split(',')[1]; };
window.hero = () => {   // the title picture, see-through
  const w = 1080, h = 1300, { r, s, sun } = stage(w * 1.5, h * 1.5), cam = new THREE.PerspectiveCamera(34, w / h, 1, 2000);
  cam.position.set(-40, 62, -250); cam.lookAt(0, 48, 0); sun.position.set(-90, 150, -110);
  const rim = new THREE.DirectionalLight(0x35c8ff, 2.5); rim.position.set(120, 60, 120); s.add(rim);
  const k = kestrel(true); k.scale.setScalar(1.3); k.position.set(-4, 94, -40); k.rotation.set(-.62, .42, .16); s.add(k);
  const e = walker(); e.scale.setScalar(.74); e.position.set(10, -26, 60); e.rotation.y = .3; s.add(e);
  const d = stinger(true); d.scale.setScalar(.75); d.position.set(-46, 56, 10); d.rotation.set(-.6, -.5, -.2); s.add(d);
  r.render(s, cam); return shrink(r, w, h);
};
window.icon = () => { const n = 432, { r, s } = stage(n * 2, n * 2), cam = new THREE.PerspectiveCamera(30, 1, 1, 1000); cam.position.set(-34, 92, -88); cam.lookAt(0, 0, 0); const k = kestrel(true); k.scale.setScalar(.6); s.add(k); r.render(s, cam); return shrink(r, n, n); };
window.names = Object.keys(MODELS); window.ready = true;
