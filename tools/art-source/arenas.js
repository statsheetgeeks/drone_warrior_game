// Paints the ground of each head-to-head arena as one picture. The blocks and covers of an arena are written
// for one half only; the other half is the same one turned around, here and in world.gd. The levels of the story
// use the same paint, but they are written whole. "area" says which arena a level belongs to.
window.arena = (map, S) => {
  const [W, H] = map.size;
  const whole = !!map.area, kind = map.area || map.id;
  let seed = 7 + (whole ? 900 + map.id.charCodeAt(0) * 37 + map.id.charCodeAt(2) * 311 : map.id.length * 31); const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const c = document.createElement('canvas'); c.width = W * S; c.height = H * S; const x = c.getContext('2d'); x.scale(S, S);
  const both = whole ? map.blocks : map.blocks.flatMap(b => { const [a, t, w, h] = b.at, o = [W - a - w, H - t - h, w, h]; return o[0] === a && o[1] === t ? [b] : [b, { ...b, at: o }]; });
  const of = (...looks) => both.filter(b => looks.includes(b.look)).map(b => b.at);
  const covers = whole ? map.covers.map(v => [...v.at, v.r]) : map.covers.flatMap(v => [[...v.at, v.r], [W - v.at[0], H - v.at[1], v.r]]);
  const rect = (r, f) => { x.fillStyle = f; x.fillRect(...r); };
  const grown = ([a, t, w, h], m) => [a - m, t - m, w + m * 2, h + m * 2];
  const blot = (px, py, r, col) => { const g = x.createRadialGradient(px, py, 0, px, py, r); g.addColorStop(0, col); g.addColorStop(1, col.replace(/[\d.]+\)$/, '0)')); x.fillStyle = g; x.fillRect(px - r, py - r, r * 2, r * 2); };
  const blots = (n, lo, hi, cols) => { for (let i = 0; i < n; i++) blot(rnd() * W, rnd() * H, lo + rnd() * (hi - lo), cols[i % cols.length]); };
  const specks = (n, r, cols) => { for (let i = 0; i < n; i++) { x.fillStyle = cols[i % cols.length]; x.beginPath(); x.arc(rnd() * W, rnd() * H, r * (.4 + rnd() * .8), 0, 7); x.fill(); } };
  const soft = (r, f, shade, blur = 14) => { x.save(); x.shadowColor = shade; x.shadowBlur = blur * S; rect(r, f); x.restore(); };
  const cracks = (n, col) => { for (let i = 0; i < n; i++) { let px = rnd() * W, py = rnd() * H; x.strokeStyle = col; x.lineWidth = .9; x.beginPath(); x.moveTo(px, py); for (let k = 0; k < 6; k++) x.lineTo(px += (rnd() - .5) * 40, py += (rnd() - .5) * 40); x.stroke(); } };
  const tufts = (n, cols) => { for (let i = 0; i < n; i++) { const px = rnd() * W, py = rnd() * H; for (let k = 0; k < 6; k++) { x.strokeStyle = cols[(i + k) % cols.length]; x.lineWidth = 1.2; x.beginPath(); x.moveTo(px, py); x.lineTo(px + (rnd() - .5) * 11, py - 3 - rnd() * 7); x.stroke(); } } };
  const dashes = (r, col) => { const flat = r[2] > r[3]; x.fillStyle = col; for (let v = 10; v < (flat ? r[2] : r[3]); v += 44) flat ? x.fillRect(r[0] + v, r[1] + r[3] / 2 - 2, 24, 4) : x.fillRect(r[0] + r[2] / 2 - 2, r[1] + v, 4, 24); };
  const paint = {
    urban() {
      rect([0, 0, W, H], '#8b9095'); blots(200, 40, 140, ['rgba(60,66,74,.14)', 'rgba(190,196,200,.13)']);
      x.strokeStyle = 'rgba(60,64,70,.28)'; x.lineWidth = 1; for (let v = 0; v < W; v += 30) { x.beginPath(); x.moveTo(v, 0); x.lineTo(v, H); x.stroke(); } for (let v = 0; v < H; v += 30) { x.beginPath(); x.moveTo(0, v); x.lineTo(W, v); x.stroke(); }
      for (const r of map.roads) rect(grown(r, 5), '#c2c5c6'); for (const r of map.roads) rect(r, '#454a52');
      x.save(); x.beginPath(); map.roads.forEach(r => x.rect(...r)); x.clip(); blots(260, 20, 80, ['rgba(20,22,28,.18)', 'rgba(130,136,146,.12)']); cracks(120, 'rgba(20,22,26,.5)'); x.restore();
      for (const r of map.roads) dashes(r, 'rgba(245,205,95,.75)');
      const flat = map.roads.filter(r => r[2] > r[3]), tall = map.roads.filter(r => r[2] <= r[3]);
      for (const a of flat) for (const b of tall) { rect([b[0], a[1], b[2], a[3]], '#454a52'); x.fillStyle = 'rgba(236,238,240,.75)'; for (let k = 6; k < b[2] - 8; k += 15) for (const y of [a[1] - 20, a[1] + a[3] + 6]) x.fillRect(b[0] + k, y, 8, 14); for (let k = 6; k < a[3] - 8; k += 15) for (const z of [b[0] - 20, b[0] + b[2] + 6]) x.fillRect(z, a[1] + k, 14, 8); }
      for (const r of of('tower')) soft(grown(r, 12), '#a7abad', 'rgba(15,18,24,.6)');
      for (const [px, py] of covers) { x.fillStyle = '#22262c'; x.fillRect(px - 26, py - 26, 52, 52); x.fillStyle = '#6d747c'; for (let k = -22; k < 24; k += 8) x.fillRect(px + k, py - 23, 4, 46); }
    },
    forest() {
      rect([0, 0, W, H], '#53683a'); blots(420, 40, 150, ['rgba(40,60,28,.28)', 'rgba(126,142,74,.2)', 'rgba(96,74,44,.2)', 'rgba(70,96,46,.25)']);
      x.lineCap = 'round'; x.lineJoin = 'round';
      const bend = whole ? [rnd() * .9, .05 + rnd() * .9, rnd() * .9, .05 + rnd() * .9, (rnd() - .5) * 300] : [.1, .95, .05, .9, 90];
      const trail = (col, wide) => { x.strokeStyle = col; x.lineWidth = wide; x.beginPath(); x.moveTo(W / 2, H); x.bezierCurveTo(W * bend[0], H * .8, W * bend[1], H * .62, W / 2 + bend[4], H / 2); x.bezierCurveTo(W * bend[2], H * .38, W * bend[3], H * .2, W / 2, 0); x.stroke(); };
      trail('rgba(60,46,28,.35)', 74); trail('#8a7350', 58); trail('rgba(170,146,104,.4)', 30);
      for (const [, sy, , sh] of map.roads) for (const [col, wide] of [['rgba(38,52,30,.6)', sh + 22], ['#3f7f93', sh], ['rgba(140,205,215,.35)', sh * .35]]) { x.strokeStyle = col; x.lineWidth = wide; x.beginPath(); x.moveTo(-20, sy + sh / 2 + 24); x.bezierCurveTo(W * .3, sy - 24, W * .7, sy + sh + 24, W + 20, sy + sh / 2 - 24); x.stroke(); }
      tufts(1500, ['#6d8a45', '#40582c', '#86a052']); specks(900, 2, ['#a5793c', '#7c5a30', '#c7a052']); specks(260, 3.2, ['#8c8f82', '#6c7066']);
      for (const [px, py, r] of covers) { blot(px, py, r * 1.25, 'rgba(18,30,12,.75)'); x.fillStyle = '#4b3722'; x.beginPath(); x.arc(px, py, 11, 0, 7); x.fill(); x.strokeStyle = '#7b5f3d'; x.lineWidth = 2; for (const q of [4, 8]) { x.beginPath(); x.arc(px, py, q, 0, 7); x.stroke(); } }
      for (const r of of('boulder', 'log')) { const [a, t, w, h] = grown(r, 8); blot(a + w / 2, t + h / 2, Math.max(w, h) * .75, 'rgba(20,28,14,.5)'); }
    },
    desert() {
      rect([0, 0, W, H], '#d59a5e'); blots(380, 60, 190, ['rgba(176,104,58,.22)', 'rgba(244,196,130,.24)', 'rgba(196,122,70,.18)']);
      for (let i = 0; i < 95; i++) { const y0 = i * H / 90, amp = 9 + rnd() * 9, ph = rnd() * 7; for (const [col, dy] of [['rgba(150,86,46,.2)', 0], ['rgba(255,220,160,.2)', 3]]) { x.strokeStyle = col; x.lineWidth = 2.4; x.beginPath(); for (let v = 0; v <= W; v += 16) x.lineTo(v, y0 + dy + Math.sin(v / 74 + ph) * amp + Math.sin(v / 31) * 3); x.stroke(); } }
      cracks(50, 'rgba(120,64,34,.4)'); specks(1100, 2.6, ['#a7663a', '#e8bf86', '#8a5230']);
      for (let i = 0; i < 90; i++) { const px = rnd() * W, py = rnd() * H; for (let k = 0; k < 9; k++) { const a = rnd() * 7, d = rnd() * 7; x.fillStyle = ['#7d8048', '#969455', '#5f6638'][k % 3]; x.beginPath(); x.arc(px + Math.cos(a) * d, py + Math.sin(a) * d, 1.4 + rnd() * 2.6, 0, 7); x.fill(); } }
      for (const r of of('mesa')) { const [a, t, w, h] = r; blot(a + w / 2, t + h / 2, Math.max(w, h) * .95, 'rgba(120,58,32,.55)'); for (let k = 0; k < 22; k++) { const q = rnd() * 7, d = .62 + rnd() * .25; x.fillStyle = k % 2 ? '#a75a36' : '#c47a4c'; x.beginPath(); x.arc(a + w / 2 + Math.cos(q) * w * d, t + h / 2 + Math.sin(q) * h * d, 2 + rnd() * 5, 0, 7); x.fill(); } }
    },
    suburb() {
      rect([0, 0, W, H], '#6fa04a'); for (let v = 0; v < W; v += 36) if (v / 36 % 2) rect([v, 0, 36, H], 'rgba(150,196,96,.18)'); blots(240, 40, 130, ['rgba(60,104,40,.2)', 'rgba(176,204,108,.16)']); tufts(900, ['#86b659', '#54853a']);
      const houses = of('house'), flat = r => r[2] > r[3], near = (r, t, h) => { const y = r[1] + r[3] / 2; return Math.abs(t + h / 2 - y) < 260 && [t + h / 2 > y, y]; };
      for (const r of map.roads) rect(grown(r, 20), '#c9c6bd');
      x.strokeStyle = 'rgba(110,106,98,.4)'; x.lineWidth = 1;
      for (const r of map.roads) for (let v = 0; v < (flat(r) ? r[2] : r[3]); v += 30) for (const side of [-20, flat(r) ? r[3] : r[2]]) { x.beginPath(); if (flat(r)) { x.moveTo(r[0] + v, r[1] + side); x.lineTo(r[0] + v, r[1] + side + 20); } else { x.moveTo(r[0] + side, r[1] + v); x.lineTo(r[0] + side + 20, r[1] + v); } x.stroke(); }
      for (const r of map.roads.filter(flat)) for (const [a, t, w, h] of houses) { const at = near(r, t, h); if (!at) continue; const y0 = at[0] ? r[1] + r[3] : t + h; rect([a + w * .16, y0, 52, at[0] ? t - y0 : r[1] - y0], '#b9b5ab'); }
      for (const r of map.roads) rect(r, '#565a60');
      for (const r of map.roads) { x.save(); x.beginPath(); x.rect(...r); x.clip(); blots(160, 20, 70, ['rgba(20,22,28,.16)', 'rgba(150,152,158,.12)']); cracks(50, 'rgba(24,24,28,.45)'); x.restore(); dashes(r, 'rgba(240,238,230,.75)'); }
      for (const r of houses) soft(grown(r, 10), '#b7ab94', 'rgba(30,48,20,.55)');
      const pool = (px, py) => { x.save(); x.shadowColor = 'rgba(20,40,20,.5)'; x.shadowBlur = 14; x.fillStyle = '#e6e1d4'; x.beginPath(); x.roundRect(px - 42, py - 27, 84, 54, 22); x.fill(); x.restore(); x.fillStyle = '#3fb7d6'; x.beginPath(); x.roundRect(px - 34, py - 19, 68, 38, 16); x.fill(); x.strokeStyle = 'rgba(255,255,255,.55)'; x.lineWidth = 1.6; for (let k = 0; k < 3; k++) { x.beginPath(); x.arc(px - 14 + k * 14, py - 6 + k * 5, 8, .3, 2); x.stroke(); } };
      if (whole) for (const at of map.pools || []) pool(...at); else for (const [px, py] of [[230, 375], [885, 105]]) { pool(px, py); pool(W - px, H - py); }
      for (const [a, t, w, h] of houses) for (let k = 0; k < 16; k++) { const px = a + rnd() * w, py = rnd() < .5 ? t - 15 : t + h + 15; x.fillStyle = ['#e86a7a', '#f4d35e', '#f7f3ea', '#b07ad6'][k % 4]; x.beginPath(); x.arc(px, py, 2.6, 0, 7); x.fill(); }
      for (const [px, py, r] of covers) { blot(px, py, r * 1.2, 'rgba(24,44,16,.6)'); x.fillStyle = '#5a4128'; x.beginPath(); x.arc(px, py, 8, 0, 7); x.fill(); }
    },
    maze() {
      rect([0, 0, W, H], '#1b2430'); const n = 40;
      for (let i = 0; i * n < W; i++) for (let j = 0; j * n < H; j++) { const l = rnd(); x.fillStyle = `rgba(${60 + l * 50},${84 + l * 50},${110 + l * 50},.22)`; x.fillRect(i * n + 1.5, j * n + 1.5, n - 3, n - 3); if (l > .93) { x.fillStyle = 'rgba(10,14,20,.6)'; for (let k = 8; k < 34; k += 6) x.fillRect(i * n + 7, j * n + k, 26, 2.6); } }
      const glow = (map.neon || '35d3d6').match(/../g).map(v => parseInt(v, 16)).join(','); x.strokeStyle = `rgba(${glow},.16)`; x.lineWidth = 2; for (let v = 80; v < W; v += 160) { x.beginPath(); x.moveTo(v, 0); x.lineTo(v, H); x.stroke(); } for (let v = 80; v < H; v += 160) { x.beginPath(); x.moveTo(0, v); x.lineTo(W, v); x.stroke(); }
      for (const [a, t, w, h] of of('neon')) for (let v = 0; v <= Math.max(w, h); v += 26) blot(a + (w > h ? v : w / 2), t + (w > h ? h / 2 : v), 60, `rgba(${glow},.1)`);
      for (const r of of('gate')) { const g = grown(r, 9); rect(g, '#10151c'); x.save(); x.beginPath(); x.rect(...g); x.clip(); x.strokeStyle = 'rgba(255,180,40,.6)'; x.lineWidth = 7; for (let v = -40; v < g[2] + g[3] + 40; v += 22) { x.beginPath(); x.moveTo(g[0] + v, g[1] - 4); x.lineTo(g[0] + v - g[3] - 8, g[1] + g[3] + 4); x.stroke(); } x.restore(); rect(r, '#151b24'); }
      specks(260, 1.6, ['rgba(140,170,190,.3)', 'rgba(8,10,14,.6)']);
    },
  };
  paint[kind]();
  // a landing pad at each end, or only yours in a level
  for (const [hx, hy, col] of [[...map.start, '#35d3d6'], [W - map.start[0], H - map.start[1], '#ff5a3c']].slice(0, whole ? 1 : 2)) { x.fillStyle = 'rgba(52,64,73,.92)'; x.beginPath(); x.arc(hx, hy, 44, 0, 7); x.fill(); x.strokeStyle = col; x.lineWidth = 4; x.beginPath(); x.arc(hx, hy, 37, 0, 7); x.stroke(); }
  return c.toDataURL('image/webp', whole ? .8 : .86).split(',')[1];
};
