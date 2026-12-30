// Redraws every picture and sound. Only needed when you change the files in this folder.
//   npm install three playwright && npx playwright install chromium && node render.mjs
// Add  models, ground, arenas, levels, comics  or  sounds  to redraw only those, or the name of one picture or level, such
// as  gnat,  2-3  or  harbor. A panel of a story page is  comic-  and its page and letter, such as  comic-1a.
// Set THREE_DIR to three's folder if it is installed somewhere else.
import { createRequire } from 'module'; import { createServer } from 'http'; import { mkdirSync, readFileSync, readdirSync, writeFileSync } from 'fs'; import { join, dirname } from 'path'; import { fileURLToPath } from 'url';
const here = dirname(fileURLToPath(import.meta.url)), root = join(here, '../..'), three = process.env.THREE_DIR || join(here, 'node_modules/three');
const { chromium } = createRequire(import.meta.url)('playwright');
const page_ = `<script type="importmap">{"imports":{"three":"/three/build/three.module.js","three/addons/":"/three/examples/jsm/"}}</script><script src="/ground.js"></script><script src="/arenas.js"></script><script src="/sounds.js"></script><script type="module" src="/models.js"></script><script type="module" src="/comics.js"></script>`;
const srv = createServer((q, a) => { try { if (q.url === '/') { a.setHeader('content-type', 'text/html'); return a.end(page_); } a.setHeader('content-type', 'text/javascript'); a.end(readFileSync(q.url.startsWith('/three/') ? join(three, q.url.slice(7)) : join(here, q.url))); } catch { a.statusCode = 404; a.end(); } }).listen(0);
const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await b.newPage(); p.on('pageerror', e => console.error(e)); p.on('console', m => m.type() === 'error' && console.error(m.text()));
await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction(() => window.ready && window.panels, null, { timeout: 8000 });
const save = (f, d) => writeFileSync(join(root, f), Buffer.from(d, 'base64')), only = process.argv[2], one = (await p.evaluate(() => names)).includes(only);
if (one) save(`art/sprites/${only}.png`, await p.evaluate(n => window.above(n), only));
if (!only || only === 'models') {
  for (const n of await p.evaluate(() => names)) save(`art/sprites/${n}.png`, await p.evaluate(n => window.above(n), n));
  save('art/hero.png', await p.evaluate(() => hero())); 
  const fg = await p.evaluate(() => icon()); save('art/icon/foreground.png', fg);
  const comp = (n, shape) => p.evaluate(async ([d, n, shape]) => { const i = new Image(); i.src = 'data:image/png;base64,' + d; await i.decode(); const c = document.createElement('canvas'); c.width = c.height = n; const x = c.getContext('2d'); if (shape === 'round') { x.beginPath(); x.roundRect(0, 0, n, n, n * .2); x.clip(); } const g = x.createRadialGradient(n / 2, n * .45, 0, n / 2, n / 2, n * .75); g.addColorStop(0, '#ffa13d'); g.addColorStop(1, '#b92f1c'); x.fillStyle = g; x.fillRect(0, 0, n, n); x.strokeStyle = 'rgba(255,240,210,.35)'; x.lineWidth = n * .018; for (const r of [.26, .38]) { x.beginPath(); x.arc(n / 2, n / 2, n * r, 0, 7); x.stroke(); } if (shape !== 'bg') { const k = shape === 'round' ? 1.35 : 1; x.drawImage(i, n * (1 - k) / 2, n * (1 - k) / 2, n * k, n * k); } return c.toDataURL('image/png').split(',')[1]; }, [fg, n, shape]);
  // Android's one-color icon: a white shape, see-through where the drone is dark
  save('art/icon/monochrome.png', await p.evaluate(async d => { const i = new Image(); i.src = 'data:image/png;base64,' + d; await i.decode(); const c = document.createElement('canvas'); c.width = c.height = 432; const x = c.getContext('2d'); x.drawImage(i, 0, 0); const q = x.getImageData(0, 0, 432, 432); for (let k = 0; k < q.data.length; k += 4) { const l = Math.max(q.data[k], q.data[k + 1], q.data[k + 2]) / 255; q.data[k + 3] *= Math.min(1, .25 + l); q.data[k] = q.data[k + 1] = q.data[k + 2] = 255; } x.putImageData(q, 0, 0); return c.toDataURL('image/png').split(',')[1]; }, fg));
  save('art/icon/background.png', await comp(432, 'bg')); save('art/icon/launcher.png', await comp(192, 'round')); save('art/icon/icon.png', await comp(256, 'round'));
}
if (!only || only === 'ground') { const m = JSON.parse(readFileSync(join(root, 'maps/proving_ground.json'))); (await p.evaluate(m => ground(m.size, 1.6, m), m)).forEach((d, i) => save(`art/ground/${String(i).padStart(2, '0')}.webp`, d)); }
for (const id of ['urban', 'forest', 'desert', 'suburb', 'maze', 'scrap', 'harbor', 'snow', 'foundry', 'citadel']) if (!only || only === 'arenas' || only === id) save(`art/arenas/${id}.webp`, await p.evaluate(m => arena(m, 1.6), JSON.parse(readFileSync(join(root, `maps/arenas/${id}.json`)))));
const levels = readdirSync(join(root, 'maps/levels')).map(f => f.replace('.json', '')); mkdirSync(join(root, 'art/levels'), { recursive: true });
for (const id of levels) if (!only || only === 'levels' || only === id) save(`art/levels/${id}.webp`, await p.evaluate(m => arena(m, 1.25), JSON.parse(readFileSync(join(root, `maps/levels/${id}.json`)))));
mkdirSync(join(root, 'art/comics'), { recursive: true });
for (const id of await p.evaluate(() => panels)) if (!only || only === 'comics' || only === 'comic-' + id || only === 'comic-' + id[0]) save(`art/comics/${id}.webp`, await p.evaluate(id => comic(id), id));
if (!only || only === 'sounds') for (const n of await p.evaluate(() => SOUNDS.names)) save(`audio/${n}.wav`, await p.evaluate(n => SOUNDS.render(n), n));
await b.close(); srv.close();
