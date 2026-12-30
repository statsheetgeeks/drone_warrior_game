// The 3D models for Drone Warrior. render.mjs photographs them from above for the game,
// and from an angle for the title page and icon. Forward is -Z. One unit is one game unit.
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
const M = (color, o = {}) => new THREE.MeshStandardMaterial({ color, roughness: .5, metalness: .25, ...o });
const glow = (color, k = 1.6) => new THREE.MeshStandardMaterial({ color: 0x000000, emissive: color, emissiveIntensity: k });
const mats = {
  snow: M(0xf4f9ff, { roughness: .95, metalness: 0 }),
  shell: M(0xf1f5f4), teal: M(0x12a5a8), dark: M(0x27313a), steel: M(0x7d8a94, { metalness: .6 }), orange: M(0xff8a1f),
  rust: M(0xb5382c), char: M(0x3a3336), iron: M(0x5b5558, { metalness: .5 }), bone: M(0xd8b9a0),
  cyan: glow(0x35f0ff), red: glow(0xff2a1a, 2), hot: glow(0xff9a1a, 1.8), green: glow(0x55ff88), violet: glow(0xc05cff, 1.8), lime: glow(0xc8ff3a, 1.7), yellow: glow(0xffd23a, 1.8),
  olive: M(0x5f7a2e), moss: M(0x8fb04a), plum: M(0x5a2f7a), slate: M(0x46586b, { metalness: .5 }), navy: M(0x24344f), gold: M(0xe0a52c), black: M(0x1c1f26), hazard: M(0xf2b51e), leafA: M(0x3f7a33, { roughness: .95, metalness: 0 }), leafB: M(0x579443, { roughness: .95, metalness: 0 }), leafC: M(0x2f6330, { roughness: .95, metalness: 0 }), leafD: M(0x76ab4e, { roughness: .95, metalness: 0 }),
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
// The head-to-head opponents. Each one has its own outline and color, so that you know it at a glance.
const rotors = (g, list, arm, guard, withBlades) => { for (const [x, z, r] of list) {
  add(g, box(4, 3, Math.hypot(x, z), 1), arm, x / 2, 0, z / 2, 0, Math.atan2(x, z), 0);
  add(g, ring(r + 1.5, 1.4), guard, x, 1, z); add(g, cyl(2.2, 2.8, 4), 'steel', x, 1, z); if (withBlades) blades(g, x, 3, z, r);
} };
function gnat(withBlades) {   // tiny, with a long stinger
  const g = new THREE.Group(); rotors(g, [[-13, -8, 7], [13, -8, 7], [-9, 13, 6], [9, 13, 6]], 'black', 'gold', withBlades);
  add(g, slab(mirror([[1, -14], [4.5, -7], [5, 3], [2.5, 13]]), 5, 1.2), 'gold', 0, 0, 0);
  for (const z of [-1, 4, 9]) add(g, box(10 - z * .4, 1.6, 2.2, .5), 'black', 0, 6, z);
  for (const s of [-1, 1]) add(g, new THREE.SphereGeometry(2.6, 20, 14), 'yellow', s * 2.8, 5.6, -8);
  add(g, new THREE.ConeGeometry(1.5, 9, 16), 'black', 0, 2, -17, -Math.PI / 2); return g;
}
function bulwark(withBlades) {   // a flying slab of armor with a wide gun
  const g = new THREE.Group(); rotors(g, [[-23, -17, 11], [23, -17, 11], [-23, 17, 11], [23, 17, 11]], 'black', 'slate', withBlades);
  add(g, slab(mirror([[11, -22], [15, -12], [15, 12], [10, 22]]), 9, 2), 'slate', 0, 0, 0);
  add(g, slab(mirror([[8, -14], [10, -6], [10, 8], [7, 15]]), 4, 1.4), 'navy', 0, 10, 0);
  for (const s of [-1, 1]) { add(g, box(4, 5, 24, 1.5), 'hazard', s * 14.5, 8, 0); for (const z of [-7, 0, 7]) add(g, box(4.4, 5.4, 2.6, .4), 'black', s * 14.5, 8.1, z); }
  add(g, box(20, 6, 9, 1.5), 'black', 0, 4, -23); for (let i = -2; i <= 2; i++) add(g, cyl(1.5, 1.5, 4), 'hot', i * 3.8, 5, -28, Math.PI / 2);
  add(g, box(9, 2, 3, .8), 'hot', 0, 15.4, -5); return g;
}
function mantis(withBlades) {   // two folded blades in front
  const g = new THREE.Group(); rotors(g, [[-17, 2, 10], [17, 2, 10], [0, 20, 8]], 'black', 'olive', withBlades);
  add(g, slab(mirror([[2, -15], [6.5, -8], [5, 4], [2.6, 17]]), 5, 1.3), 'moss', 0, 0, 0);
  add(g, slab(mirror([[1, -8], [3, -3], [2.6, 6], [1, 13]]), 2.4, .7), 'olive', 0, 5.8, 0);
  for (const s of [-1, 1]) {
    add(g, slab([[s * 5, -9], [s * 12, -13], [s * 9.5, -27], [s * 7, -15]], 3, .8), 'moss', 0, 2, 0);
    add(g, box(1.4, 1.4, 11, .5), 'lime', s * 9.8, 6, -18, 0, s * .16, 0); add(g, new THREE.SphereGeometry(2.2, 18, 12), 'lime', s * 4, 5.8, -11);
  } return g;
}
function longbow(withBlades) {   // one very long barrel
  const g = new THREE.Group(); rotors(g, [[-20, 4, 10], [20, 4, 10], [0, 20, 8]], 'black', 'plum', withBlades);
  add(g, slab([[-24, -2], [-10, -9], [0, -11], [10, -9], [24, -2], [10, -3], [0, -4], [-10, -3]], 3, .8), 'plum', 0, 1, 0);
  add(g, slab(mirror([[2, -14], [5, -6], [5, 8], [2, 16]]), 6, 1.2), 'plum', 0, 0, 0);
  add(g, cyl(1.7, 1.7, 40), 'black', 0, 8, -16, Math.PI / 2); add(g, cyl(2.8, 2.8, 5), 'steel', 0, 8, -34, Math.PI / 2);
  add(g, box(3.6, 3, 9, 1), 'steel', 0, 10.5, -2); add(g, box(2, 1.4, 14, .5), 'violet', 0, 10.4, -15); add(g, new THREE.SphereGeometry(2, 18, 12), 'violet', 0, 12.4, -6); return g;
}
function viper(withBlades) {   // your own drone's dark twin
  const g = new THREE.Group(); rotors(g, [[-18, -9, 9], [18, -9, 9], [-15, 14, 9], [15, 14, 9]], 'black', 'rust', withBlades);
  add(g, slab(mirror([[1, -25], [5, -14], [10, -1], [4, 9], [8, 20]]), 5.4, 1.3), 'black', 0, 0, 0);
  add(g, slab(mirror([[.8, -17], [3, -8], [4, 2], [1.4, 10]]), 2.4, .7), 'rust', 0, 6.2, 0);
  for (const s of [-1, 1]) { add(g, box(1.6, 1.4, 8, .5), 'red', s * 3.6, 7, -9, 0, s * -.3, 0); add(g, cyl(1.3, 1.3, 14), 'steel', s * 6, 2, -16, Math.PI / 2); }
  add(g, box(3, 1.4, 6, .5), 'red', 0, 9, 2); return g;
}
// The enemies of the story. Each boss has a small copy, in its own colors, and a helper with a shape of its own.
function midge(withBlades) {
  const g = new THREE.Group(); rotors(g, [[-10, 0, 7], [10, 0, 7]], 'black', 'gold', withBlades);
  add(g, slab(mirror([[1, -9], [4, -4], [4, 3], [1.6, 10]]), 4.5, 1), 'gold', 0, 0, 0); for (const z of [1, 5]) add(g, box(7, 1.4, 1.8, .4), 'black', 0, 5.4, z);
  add(g, new THREE.SphereGeometry(2.6, 20, 14), 'yellow', 0, 5, -5); add(g, new THREE.ConeGeometry(1.1, 6, 14), 'black', 0, 2, -11, -Math.PI / 2); return g;
}
function hive(withBlades) {   // six rotors around a honeycomb
  const g = new THREE.Group(); rotors(g, [[0, -22, 9], [19, -11, 9], [19, 11, 9], [0, 22, 9], [-19, 11, 9], [-19, -11, 9]], 'black', 'gold', withBlades);
  add(g, cyl(15, 17, 9, 6), 'black', 0, 3, 0); add(g, cyl(12.5, 14, 4, 6), 'gold', 0, 9, 0);
  for (const [x, z] of [[0, 0], [0, -7], [6, -3.5], [6, 3.5], [0, 7], [-6, 3.5], [-6, -3.5]]) { add(g, cyl(3, 3, 2, 6), 'black', x, 11.2, z); add(g, cyl(1.9, 1.9, 2.4, 6), x || z ? 'hot' : 'yellow', x, 11.4, z); } return g;
}
function buckler(withBlades) {   // a curved shield in front
  const g = new THREE.Group(); rotors(g, [[-17, 3, 9], [17, 3, 9], [0, 19, 8]], 'black', 'slate', withBlades);
  add(g, slab(mirror([[7, -12], [8, 0], [6, 10], [3, 15]]), 6, 1.4), 'slate', 0, 0, 0); add(g, slab(mirror([[4, -6], [5, 0], [3, 8]]), 2.6, .8), 'navy', 0, 6.6, 0);
  for (let i = -3; i <= 3; i++) add(g, box(7.4, 9, 4, 1), i % 2 ? 'hazard' : 'slate', Math.sin(i * .27) * 26, 5, 8 - Math.cos(i * .27) * 26, 0, -i * .27, 0);
  add(g, box(5, 2, 2.4, .6), 'hot', 0, 9.6, -2); return g;
}
function mender(withBlades) {   // white, with a green cross
  const g = new THREE.Group(); rotors(g, [[-14, -9, 8], [14, -9, 8], [-14, 11, 8], [14, 11, 8]], 'steel', 'shell', withBlades);
  add(g, cyl(9.5, 11, 7), 'shell', 0, 2, 0); add(g, ring(9.8, 1.2), 'slate', 0, 5.6, 0); add(g, box(12, 2.4, 4, .7), 'green', 0, 6.8, 0); add(g, box(4, 2.4, 12, .7), 'green', 0, 6.8, 0);
  add(g, cyl(1.2, 1.8, 7), 'steel', 0, 3, -13, Math.PI / 2); add(g, new THREE.SphereGeometry(1.9, 16, 12), 'green', 0, 3, -16.5); return g;
}
function nymph(withBlades) {   // Mantis before its blades grew
  const g = new THREE.Group(); rotors(g, [[-14, 3, 8], [14, 3, 8], [0, 16, 7]], 'black', 'olive', withBlades);
  add(g, slab(mirror([[1.6, -12], [5, -6], [4, 3], [2, 13]]), 4.6, 1.1), 'moss', 0, 0, 0); add(g, slab(mirror([[.8, -5], [2.2, -1], [1, 9]]), 2, .6), 'olive', 0, 5.2, 0);
  for (const s of [-1, 1]) { add(g, slab([[s * 3.6, -8], [s * 8.4, -10], [s * 6, -19]], 2.6, .6), 'moss', 0, 2, 0); add(g, new THREE.SphereGeometry(1.9, 16, 12), 'lime', s * 3, 5.2, -8); } return g;
}
function sower(withBlades) {   // a hopper full of mines
  const g = new THREE.Group(); rotors(g, [[-18, -10, 9], [18, -10, 9], [-13, 16, 8], [13, 16, 8]], 'black', 'olive', withBlades);
  add(g, slab(mirror([[4, -15], [9, -7], [11, 8], [8, 17]]), 7, 1.6), 'olive', 0, 0, 0); add(g, box(13, 3, 17, 1), 'black', 0, 8, 5);
  for (const [x, z] of [[-3.2, 0], [3.2, 0], [-3.2, 6], [3.2, 6], [0, 11.4]]) { add(g, new THREE.SphereGeometry(2.7, 18, 12), 'char', x, 9.8, z); add(g, new THREE.SphereGeometry(1, 12, 8), 'red', x, 12.2, z); }
  add(g, box(6, 2, 2.6, .6), 'lime', 0, 8.6, -9); return g;
}
function dart(withBlades) {   // a thin body behind a long barrel
  const g = new THREE.Group(); rotors(g, [[-16, 4, 8], [16, 4, 8], [0, 16, 7]], 'black', 'plum', withBlades);
  add(g, slab(mirror([[1.4, -13], [3.8, -4], [3.6, 7], [1.4, 13]]), 5, 1), 'plum', 0, 0, 0); add(g, slab([[-15, 1], [0, -8], [15, 1], [0, -3]], 2.4, .6), 'plum', 0, 1, 0);
  add(g, cyl(1.3, 1.3, 28), 'black', 0, 6.6, -13, Math.PI / 2); add(g, cyl(2, 2, 3.4), 'steel', 0, 6.6, -26, Math.PI / 2); add(g, new THREE.SphereGeometry(1.8, 16, 12), 'violet', 0, 8.6, -3); return g;
}
function hound(withBlades) {   // a wedge with a hot nose and two engines
  const g = new THREE.Group(); rotors(g, [[-15, 8, 9], [15, 8, 9]], 'black', 'rust', withBlades);
  add(g, slab(mirror([[1, -21], [8, -4], [9, 6], [4, 14]]), 7, 1.4), 'char', 0, 0, 0); add(g, slab(mirror([[.8, -19], [6, -7], [0.8, -9]]), 3, .6), 'red', 0, 7, 0);
  for (const s of [-1, 1]) { add(g, cyl(2.6, 3.2, 9), 'steel', s * 4.4, 6, 12, Math.PI / 2); add(g, cyl(2, 2, 2), 'hot', s * 4.4, 6, 17, Math.PI / 2); add(g, slab([[s * 6, -6], [s * 13, -12], [s * 9, 1]], 2.4, .5), 'bone', 0, 2, 0); } return g;
}
function adder(withBlades) {   // Viper with a blunt head and one engine
  const g = new THREE.Group(); rotors(g, [[-15, -7, 8], [15, -7, 8], [0, 16, 7]], 'black', 'rust', withBlades);
  add(g, slab(mirror([[2, -19], [6, -12], [7.5, 0], [3, 13]]), 5, 1.2), 'black', 0, 0, 0); add(g, slab(mirror([[.8, -13], [3.4, -5], [1.2, 8]]), 2.2, .6), 'rust', 0, 5.8, 0);
  for (const s of [-1, 1]) { add(g, box(1.5, 1.3, 6, .4), 'red', s * 3, 6.6, -9, 0, s * -.35, 0); add(g, cyl(1.1, 1.1, 10), 'steel', s * 4.5, 2, -14, Math.PI / 2); } return g;
}
function cobra(withBlades) {   // heavy, with a spread hood and a mortar on its back
  const g = new THREE.Group(); rotors(g, [[-22, -8, 10], [22, -8, 10], [-15, 19, 9], [15, 19, 9]], 'black', 'rust', withBlades);
  add(g, slab(mirror([[3, -25], [12, -17], [16, -5], [9, 6], [7, 20]]), 7, 1.8), 'black', 0, 0, 0); add(g, slab(mirror([[2, -20], [9, -14], [11.5, -5], [5, 3]]), 2.6, .8), 'rust', 0, 8, 0);
  for (const s of [-1, 1]) { add(g, ring(3, 1), 'gold', s * 6, 11.4, -8); add(g, box(1.8, 1.4, 5, .5), 'red', s * 2.6, 10.6, -19, 0, s * -.4, 0); }
  add(g, cyl(5.6, 6.4, 9), 'steel', 0, 11, 7); add(g, cyl(4, 4, 1.4), 'char', 0, 15.6, 7); add(g, ring(5.2, .9), 'hot', 0, 15.8, 7); return g;
}
function boa(withBlades) {   // a coil around a glowing eye
  const g = new THREE.Group(); rotors(g, [[-16, -10, 8], [16, -10, 8], [0, 18, 8]], 'black', 'rust', withBlades);
  add(g, ring(11, 3.6), 'black', 0, 3, 0); add(g, ring(6, 2.8), 'rust', 0, 6, 0); for (let i = 0; i < 9; i++) add(g, box(3.2, 1.2, 3.2, .4), i % 2 ? 'gold' : 'rust', Math.sin(i * .698) * 11, 6.6, Math.cos(i * .698) * 11, 0, i * .698, 0);
  add(g, new THREE.SphereGeometry(3.4, 20, 14), 'cyan', 0, 8, 0); add(g, slab(mirror([[1.4, -20], [4, -15], [3, -10]]), 4, 1), 'black', 0, 3, 0); for (const s of [-1, 1]) add(g, new THREE.SphereGeometry(1.1, 12, 8), 'red', s * 2, 8, -15); return g;
}
function mine() {
  const g = new THREE.Group(); add(g, cyl(7, 8, 4), 'char'); add(g, new THREE.SphereGeometry(5, 24, 16), 'iron', 0, 2, 0); add(g, ring(7.2, .9), 'hazard', 0, 2, 0);
  for (let i = 0; i < 6; i++) add(g, cyl(.8, 1.2, 5), 'steel', Math.sin(i * 1.047) * 8.5, 1, Math.cos(i * 1.047) * 8.5, Math.PI / 2, 0, -i * 1.047); add(g, new THREE.SphereGeometry(2, 16, 12), 'red', 0, 7, 0); return g;
}
// A treetop to hide under
function pine() {   // a fir under the snow, from above: rings of branches, each with snow on it
  const g = new THREE.Group(); let n = 17; const rnd = () => (n = (n * 16807) % 2147483647) / 2147483647;
  for (let k = 0; k < 6; k++) {
    const far = 88 - k * 14, many = 13 - k;
    for (let i = 0; i < many; i++) {
      const a = (i + (k % 2) / 2 + (rnd() - .5) * .3) / many * Math.PI * 2, l = far * (.88 + rnd() * .16), w = 19 - k * 1.4;
      for (const [mat, wide, long, up] of [[k % 2 ? 'leafC' : 'leafA', 1, 1, 0], ['snow', .72, .86, 3.5]]) {
        const c = new THREE.ConeGeometry(w * wide, l * long, 7); c.translate(0, l * long / 2, 0); c.rotateX(-Math.PI / 2); add(g, c, mat, 0, k * 9 + up, 0, 0, a, 0).scale.y = .5;
      }
    }
  }
  add(g, new THREE.SphereGeometry(7, 16, 12), 'snow', 0, 56, 0); return g;
}
function tree() {
  const g = new THREE.Group(); let n = 11; const rnd = () => (n = (n * 16807) % 2147483647) / 2147483647;
  const leaf = new THREE.IcosahedronGeometry(1, 1);
  for (let i = 0; i < 420; i++) {
    const a = rnd() * 7, d = Math.sqrt(rnd()), lobe = 78 + 9 * Math.sin(a * 5 + 1) + 6 * Math.sin(a * 9), r = 7 + rnd() * 9;
    const m = add(g, leaf, ['leafA', 'leafB', 'leafC', 'leafB', 'leafD'][i % 5], Math.cos(a) * d * lobe, 48 * Math.sqrt(1 - d * d * .92) + rnd() * 8, Math.sin(a) * d * lobe, rnd() * 3, rnd() * 3, rnd() * 3);
    m.scale.set(r, r * .7, r);
  } return g;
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
// The last boss, in pieces: the head with its guns, the hips below it, and a foot. It is black and gold, so that
// nobody takes it for a common robot. It borrows the war robot's legs.
function overseer() {
  const g = new THREE.Group();
  add(g, slab([[-13, -20], [0, -27], [13, -20], [23, -6], [21, 14], [12, 23], [-12, 23], [-21, 14], [-23, -6]], 13, 2.4), 'black', 0, 2, 0);
  add(g, slab(mirror([[6, -17], [15, -5], [14, 9], [8, 16]]), 4, 1.5), 'rust', 0, 17, 0);
  for (const s of [-1, 1]) {
    add(g, slab([[s * 24, -9], [s * 31, -3], [s * 30, 11], [s * 22, 15]], 9, 1.4), 'gold', 0, 4, 0); add(g, box(2.4, 2, 12, .6), 'black', s * 27, 14.6, 3);
    add(g, box(7, 6, 15, 1.4), 'iron', s * 9, 9, -24); add(g, cyl(2.4, 2.4, 14), 'steel', s * 9, 9, -35, Math.PI / 2); add(g, cyl(3.4, 3.4, 5), 'char', s * 9, 9, -41, Math.PI / 2);
  }
  add(g, box(23, 3, 4, 1.2), 'red', 0, 22, -9); for (const s of [-1, 1]) add(g, box(12, 2.4, 3.2, .8), 'gold', s * 4.4, 23, 5, 0, s * .6, 0);
  add(g, cyl(.9, .9, 8), 'bone', -9, 24, 13); add(g, new THREE.SphereGeometry(1.8, 14, 10), 'red', -9, 28.5, 13); return g;
}
function hips() {
  const g = new THREE.Group();
  add(g, slab(mirror([[12, -14], [17, -5], [17, 13], [12, 31]]), 9, 2), 'iron', 0, -6, 0);
  for (const s of [-1, 1]) add(g, cyl(8, 9, 12), 'char', s * 15, 0, 4), add(g, cyl(4.5, 4.5, 3), 'gold', s * 15, 7, 4);
  add(g, box(22, 5, 9, 1.2), 'char', 0, 5, 30); for (let i = -2; i <= 2; i++) add(g, box(2.8, 3, 7, .6), 'hot', i * 4.2, 7, 30.5); return g;
}
function claw() {   // three toes, and one behind
  const g = new THREE.Group(); add(g, cyl(8, 10, 7, 8), 'iron'); add(g, cyl(5, 5, 4), 'gold', 0, 5, 0);
  for (const a of [-.55, 0, .55]) { add(g, box(6, 5, 17, 1.6), 'char', Math.sin(a) * -13, 0, Math.cos(a) * -13, 0, a, 0); add(g, box(3.4, 3, 5, 1), 'bone', Math.sin(a) * -22, 0, Math.cos(a) * -22, 0, a, 0); }
  add(g, box(6, 5, 11, 1.6), 'char', 0, 0, 10); return g;
}
// The robots from area 11 on. Each place has its own color. The legs are drawn by the game, so these are only
// the bodies, with their vents at the back, and the guns that turn on top of them.
const vents = (g, y, z, n, w, h = 6) => { add(g, box(n * w + 4, 4, h + 3, 1), 'char', 0, y, z); for (let i = 0; i < n; i++) add(g, box(w * .6, 3, h, .5), 'hot', (i - (n - 1) / 2) * w, y + 1.8, z); };
const treads = (g, x, w, l) => { for (const s of [-1, 1]) { add(g, box(w, 8, l, 3), 'black', s * x, -3, 0); for (let z = -l / 2 + 3; z < l / 2; z += 5) add(g, box(w + .6, 1.6, 2, .3), 'steel', s * x, 1.6, z); } };
function tusk() {
  const g = new THREE.Group(); treads(g, 13, 7, 34);
  add(g, slab(mirror([[7, -13], [10, -4], [9, 12], [6, 16]]), 8, 1.4), 'hazard', 0, -2, 0); add(g, slab(mirror([[4, -6], [6, 0], [5, 8]]), 3, .8), 'black', 0, 7, 0);
  add(g, slab(mirror([[0, -29], [5, -20], [15, -15], [15, -11], [4, -13]]), 9, 1), 'iron', 0, -2, 0); add(g, box(8, 2.4, 2.6, .8), 'red', 0, 10, -5); vents(g, 5, 14, 3, 4, 4); return g;
}
function dozer() {
  const g = new THREE.Group(); treads(g, 26, 14, 66);
  add(g, slab(mirror([[15, -24], [21, -12], [20, 22], [14, 30]]), 13, 2.2), 'hazard', 0, -3, 0); add(g, slab(mirror([[9, -14], [13, -4], [12, 12]]), 6, 1.6), 'black', 0, 12, 0);
  add(g, slab([[-40, -31], [-34, -41], [34, -41], [40, -31], [36, -29], [30, -35], [-30, -35], [-36, -29]], 15, 1.6), 'iron', 0, -3, 0);
  for (let i = -3; i <= 3; i++) add(g, box(5, 3, 3.4, .6), i % 2 ? 'hazard' : 'black', i * 9.4, 13.5, -38, 0, .5, 0);
  for (const s of [-1, 1]) add(g, box(5, 5, 22, 1.4), 'steel', s * 17, 9, -22), add(g, cyl(2.6, 3, 9), 'char', s * 13, 14, 12);
  add(g, box(17, 3, 4, 1.2), 'red', 0, 20, -7); add(g, cyl(3, 3, 16), 'char', 0, 14, -22, Math.PI / 2); vents(g, 11, 26, 5, 5.4, 9); return g;
}
function scuttler() {   // a round crab that can walk any way, so nothing on it points to the sides
  const g = new THREE.Group(); add(g, slab(mirror([[5, -13], [12, -9], [15, 0], [12, 9], [5, 13]]), 8, 2), 'teal', 0, -2, 0); add(g, cyl(9.5, 10.5, 4), 'navy', 0, 8, 0);
  for (const s of [-1, 1]) add(g, box(3, 2.4, 9, .8), 'shell', s * 12, 7, 0); vents(g, 5, 12, 3, 4, 4); return g;
}
function scuttler_gun() {   // its head: two eyes and two barrels
  const g = new THREE.Group(); add(g, cyl(8, 9, 6, 8), 'shell', 0, 3, 1, 0, Math.PI / 8); add(g, box(11, 6, 9, 1.6), 'teal', 0, 5, -5);
  for (const s of [-1, 1]) { add(g, cyl(1.8, 1.8, 15), 'steel', s * 3, 5, -15, Math.PI / 2); add(g, cyl(2.6, 2.6, 3), 'black', s * 3, 5, -22, Math.PI / 2); add(g, new THREE.SphereGeometry(1.9, 14, 10), 'red', s * 4.4, 8.4, -6); }
  return g;
}
function broadside() {
  const g = new THREE.Group(); add(g, slab(mirror([[7, -42], [18, -30], [24, -8], [23, 20], [14, 36]]), 13, 2.4), 'navy', 0, -3, 0); add(g, slab(mirror([[5, -30], [13, -20], [16, 0], [14, 20], [8, 27]]), 5, 1.6), 'teal', 0, 11, 0);
  for (const s of [-1, 1]) { for (const z of [-22, 0, 22]) { add(g, box(14, 8, 12, 1.6), 'char', s * 25, 7, z); add(g, cyl(3, 3, 15), 'steel', s * 35, 7, z, 0, 0, Math.PI / 2); add(g, cyl(4, 4, 5), 'black', s * 42, 7, z, 0, 0, Math.PI / 2); } add(g, box(3, 2, 44, .8), 'orange', s * 13, 18, -2); add(g, new THREE.SphereGeometry(3, 16, 12), 'red', s * 5, 13, -32); }
  add(g, cyl(8, 9, 8), 'slate', 0, 18, 2); add(g, box(9, 3, 4, 1), 'cyan', 0, 23, -2); vents(g, 12, 32, 4, 5, 8); return g;
}
function thumper() {
  const g = new THREE.Group(); add(g, slab(mirror([[8, -14], [14, -6], [14, 8], [8, 15]]), 8, 2), 'shell', 0, -2, 0); add(g, cyl(9, 10, 4), 'slate', 0, 8, 0); for (const s of [-1, 1]) add(g, box(3, 3, 14, .8), 'cyan', s * 12, 7, 0); vents(g, 5, 14, 3, 4.4, 4); return g;
}
const mortar = (g, x, z, r, l) => { add(g, cyl(r, r * 1.15, l), 'steel', x, 8, z, -Math.PI / 2 + .5); add(g, cyl(r * 1.3, r * 1.3, 4), 'char', x, 8 + l * .24, z - l * .44, -Math.PI / 2 + .5); add(g, cyl(r * .75, r * .75, 4.6), 'black', x, 8.4 + l * .26, z - l * .47, -Math.PI / 2 + .5); };
function thumper_gun() { const g = new THREE.Group(); add(g, box(15, 7, 13, 2), 'slate', 0, 3, 2); mortar(g, 0, -6, 5, 18); add(g, box(7, 2, 2.4, .6), 'red', 0, 8, 5); return g; }
function hailstorm() {
  const g = new THREE.Group(); add(g, slab(mirror([[14, -34], [30, -20], [32, 14], [20, 33]]), 13, 2.6), 'shell', 0, -3, 0); add(g, slab(mirror([[10, -26], [22, -14], [23, 10], [14, 22]]), 4, 1.4), 'slate', 0, 12, 0);
  for (const s of [-1, 1]) { add(g, box(5, 5, 30, 1.4), 'cyan', s * 28, 9, -2); add(g, cyl(5, 6, 9), 'steel', s * 21, 13, 19); } vents(g, 11, 30, 5, 5, 8); return g;
}
function hailstorm_gun() { const g = new THREE.Group(); add(g, cyl(18, 20, 8, 10), 'slate', 0, 2, 2); add(g, box(34, 9, 18, 2.5), 'shell', 0, 6, 6); for (const x of [-11, 0, 11]) mortar(g, x, -8, 5.4, 26); add(g, box(18, 3, 3.4, 1), 'red', 0, 12, 7); return g; }
function mite() {   // the big orange head with eyes and a gun is the front, and the small dark tail is the back
  const g = new THREE.Group(); add(g, new THREE.SphereGeometry(5, 24, 16), 'iron', 0, -1, 9); add(g, slab(mirror([[4, -9], [8, -4], [7.4, 4], [3.4, 8]]), 7, 1.6), 'orange', 0, -1, 0);
  add(g, cyl(2.2, 2.2, 11), 'steel', 0, 5, -12, Math.PI / 2); add(g, cyl(3.1, 3.1, 3.4), 'black', 0, 5, -17, Math.PI / 2);
  for (const s of [-1, 1]) { add(g, new THREE.SphereGeometry(2, 14, 10), 'red', s * 4.6, 6.4, -5); add(g, new THREE.ConeGeometry(1.4, 7, 8), 'char', s * 5.4, 2, -11, -Math.PI / 2, 0, s * .3); }
  add(g, slab(mirror([[1.2, -1], [3, 3], [1.6, 6]]), 1.4, .5), 'char', 0, 5.6, 0); return g;
}
function assembler() {   // a factory on eight legs, with a furnace in the middle and a door at the back
  const g = new THREE.Group(); add(g, cyl(33, 36, 13, 8), 'iron', 0, -1, 0, 0, Math.PI / 8); add(g, cyl(26, 29, 5, 8), 'char', 0, 8, 0, 0, Math.PI / 8); add(g, ring(23, 2), 'hot', 0, 11, 0);
  for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4 + Math.PI / 8; add(g, box(6, 4, 9, 1), 'orange', Math.sin(a) * 30, 7, Math.cos(a) * 30, 0, a, 0); }
  add(g, box(24, 7, 14, 2), 'char', 0, 4, 32); for (let i = -2; i <= 2; i++) add(g, box(3, 3, 10, .6), 'hot', i * 4.6, 7.6, 32); return g;
}
function assembler_gun() { const g = new THREE.Group(); add(g, cyl(14, 16, 8, 8), 'iron', 0, 3, 0, 0, Math.PI / 8); add(g, cyl(8, 8, 3), 'hot', 0, 8.4, 2); add(g, box(13, 8, 14, 2), 'orange', 0, 4, -13); for (const s of [-1, 1]) add(g, cyl(2.8, 2.8, 20), 'char', s * 4.2, 5, -28, Math.PI / 2); add(g, box(9, 2.6, 3, .8), 'red', 0, 9, -11); return g; }
function lancer() {
  const g = new THREE.Group(); add(g, slab(mirror([[4, -17], [12, -5], [14, 9], [7, 15]]), 8, 1.8), 'gold', 0, -2, 0); add(g, slab(mirror([[3, -11], [9, -3], [10, 8], [5, 11]]), 3, 1), 'plum', 0, 7, 0); vents(g, 5, 14, 3, 4.4, 4); return g;
}
const lens = (g, l, r, y) => { add(g, box(r * 2.6, r * 2, l * .55, 1.4), 'black', 0, y, -l * .2); for (const s of [-1, 1]) add(g, box(1.8, r * 1.4, l * .7, .6), 'gold', s * r * 1.5, y, -l * .55); add(g, cyl(r * .55, r * .55, l * .5), 'red', 0, y, -l * .68, Math.PI / 2); };
function lancer_gun() { const g = new THREE.Group(); add(g, cyl(8, 9, 6, 8), 'plum', 0, 3, 2, 0, Math.PI / 8); lens(g, 26, 3, 7); add(g, cyl(3, 3, 2), 'red', 0, 7.4, 4); return g; }
function warlord() {
  const g = new THREE.Group(); add(g, slab(mirror([[10, -40], [27, -24], [35, 2], [28, 26], [14, 36]]), 14, 2.8), 'black', 0, -4, 0); add(g, slab(mirror([[8, -30], [20, -17], [26, 2], [20, 19], [10, 25]]), 5, 1.6), 'plum', 0, 12, 0);
  for (const s of [-1, 1]) { add(g, slab([[s * 30, -16], [s * 41, -4], [s * 38, 14], [s * 30, 20]], 11, 1.6), 'gold', 0, 0, 0); mortar(g, s * 23, 12, 4.4, 15); add(g, box(3, 3, 9, 1), 'red', s * 9, 17.6, -27, 0, s * .5, 0); }
  add(g, box(28, 6, 13, 2), 'char', 0, 10, 32); for (let i = -2; i <= 2; i++) add(g, box(3.2, 3, 10, .6), 'hot', i * 5.2, 13.2, 32); return g;
}
function warlord_gun() {
  const g = new THREE.Group(); add(g, cyl(17, 19, 9, 8), 'black', 0, 3, 0, 0, Math.PI / 8); add(g, ring(15, 1.4), 'gold', 0, 8, 0); lens(g, 52, 5, 9); for (const s of [-1, 1]) { add(g, box(6, 6, 16, 1.4), 'iron', s * 15, 7, -10); add(g, cyl(2.3, 2.3, 18), 'steel', s * 15, 7, -25, Math.PI / 2); }
  for (let i = -1; i <= 1; i++) add(g, new THREE.ConeGeometry(2.6, 8, 4), 'gold', i * 7, 13, 8 - Math.abs(i) * 2); return g;
}
function gunpost() {   // a round steel seat bolted to the ground
  const g = new THREE.Group(); add(g, cyl(30, 33, 8, 8), 'iron', 0, -3, 0, 0, Math.PI / 8); add(g, cyl(23, 25, 5, 8), 'char', 0, 3, 0, 0, Math.PI / 8); add(g, ring(20, 1.6), 'hazard', 0, 6, 0);
  for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4 + Math.PI / 8; add(g, cyl(2.4, 2.4, 3), 'steel', Math.sin(a) * 28, 3, Math.cos(a) * 28); } return g;
}
function gunpost_gun() {   // a heavy double gun behind a shield
  const g = new THREE.Group(); add(g, cyl(13, 15, 9, 8), 'rust', 0, 3, 3, 0, Math.PI / 8); add(g, slab(mirror([[6, -13], [18, -9], [21, -3], [8, -5]]), 9, 1.4), 'iron', 0, 0, 0);
  for (const s of [-1, 1]) { add(g, cyl(2.8, 2.8, 26), 'steel', s * 9, 6, -22, Math.PI / 2); add(g, cyl(4, 4, 6), 'black', s * 9, 6, -35, Math.PI / 2); } add(g, box(12, 3, 3.6, 1), 'red', 0, 10.4, -2); add(g, box(9, 4, 9, 1), 'char', 0, 8, 9); return g;
}
function worker() {   // a yellow carrier with a crate on its back, two arms in front, and no gun
  const g = new THREE.Group(); add(g, slab(mirror([[7, -13], [11, -6], [11, 11], [7, 14]]), 7, 1.8), 'hazard', 0, -2, 0); add(g, box(15, 9, 13, 1.4), 'teal', 0, 7, 5); add(g, box(15.6, 2, 2.4, .5), 'shell', 0, 11, 5);
  for (const s of [-1, 1]) { add(g, box(3.4, 3.4, 12, 1), 'steel', s * 8, 2, -17); add(g, box(5, 3, 4, 1), 'char', s * 6.6, 2, -23); } add(g, box(9, 2.6, 3, .8), 'cyan', 0, 6.6, -9); return g;
}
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
const MODELS = { kestrel, stinger, gnat, bulwark, mantis, longbow, viper, midge, hive, buckler, mender, nymph, sower, dart, hound, adder, cobra, boa, mine, tree, hull, turret, thigh, shin, foot, wreck, repair, overseer, hips, claw, tusk, dozer, scuttler, broadside, thumper, thumper_gun, hailstorm, hailstorm_gun, mite, assembler, assembler_gun, lancer, lancer_gun, warlord, warlord_gun, pine, scuttler_gun, gunpost, gunpost_gun, worker };
const SIZE = { kestrel: 72, stinger: 64, gnat: 56, bulwark: 84, mantis: 68, longbow: 88, viper: 68, midge: 44, hive: 72, buckler: 66, mender: 54, nymph: 56, sower: 64, dart: 66, hound: 56, adder: 60, cobra: 76, boa: 62, mine: 28, tree: 196, hull: 84, turret: 92, thigh: 48, shin: 56, foot: 44, wreck: 124, repair: 36, overseer: 92, hips: 74, claw: 56, tusk: 64, dozer: 100, scuttler: 64, broadside: 100, thumper: 44, thumper_gun: 48, hailstorm: 88, hailstorm_gun: 72, mite: 44, assembler: 96, assembler_gun: 84, lancer: 44, lancer_gun: 64, warlord: 100, warlord_gun: 110, pine: 196, scuttler_gun: 56, gunpost: 74, gunpost_gun: 82, worker: 56 };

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
window.kit = { THREE, M, glow, mats, add, box, cyl, ring, slab, mirror, MODELS, walker, thigh, shin, foot, claw };   // for comics.js
window.names = Object.keys(MODELS); window.ready = true;
