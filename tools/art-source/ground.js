// Paints the ground of the proving ground map: packed earth, roads, concrete pads, tire tracks and craters.
window.ground = (N, S, map) => {
  let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const c = document.createElement('canvas'); c.width = c.height = N * S; const x = c.getContext('2d'); x.scale(S, S);
  x.fillStyle = '#b39670'; x.fillRect(0, 0, N, N);
  const blot = (px, py, r, col) => { const g = x.createRadialGradient(px, py, 0, px, py, r); g.addColorStop(0, col); g.addColorStop(1, col.replace(/[\d.]+\)$/, '0)')); x.fillStyle = g; x.fillRect(px - r, py - r, r * 2, r * 2); };
  for (let i = 0; i < 520; i++) blot(rnd() * N, rnd() * N, 50 + rnd() * 170, ['rgba(140,108,72,.22)', 'rgba(205,176,132,.22)', 'rgba(112,112,74,.16)', 'rgba(160,96,60,.13)'][i % 4]);
  // dry scrub and pebbles
  for (let i = 0; i < 2600; i++) { const px = rnd() * N, py = rnd() * N, r = 1 + rnd() * 2.4; x.fillStyle = 'rgba(70,50,35,.25)'; x.beginPath(); x.ellipse(px + 1.2, py + 1.8, r, r * .8, 0, 0, 7); x.fill(); x.fillStyle = i % 3 ? '#a58d6d' : '#c9b38d'; x.beginPath(); x.ellipse(px, py, r, r * .8, 0, 0, 7); x.fill(); }
  for (let i = 0; i < 420; i++) { const px = rnd() * N, py = rnd() * N; for (let k = 0; k < 7; k++) { const a = rnd() * 7, d = rnd() * 8; x.fillStyle = ['#7b7c4c', '#8d8a55', '#656a42'][k % 3]; x.beginPath(); x.arc(px + Math.cos(a) * d, py + Math.sin(a) * d, 1.6 + rnd() * 3, 0, 7); x.fill(); } }
  const rect = (r, f) => { x.fillStyle = f; x.fillRect(...r); };
  // roads
  const half = map.road / 2;
  const roads = [...map.across.map(y => [0, y - half, N, map.road]), ...map.down.map(v => [v - half, 0, map.road, N])];
  for (const r of roads) { x.save(); x.shadowColor = 'rgba(70,48,28,.7)'; x.shadowBlur = 26; rect(r, '#76726d'); x.restore(); }
  for (const r of roads) rect(r, '#76726d');
  x.save(); x.beginPath(); roads.forEach(r => x.rect(...r)); x.clip();
  for (let i = 0; i < 700; i++) blot(rnd() * N, rnd() * N, 20 + rnd() * 70, i % 2 ? 'rgba(60,58,58,.16)' : 'rgba(178,156,124,.17)');
  for (let i = 0; i < 260; i++) { let px = rnd() * N, py = rnd() * N; x.strokeStyle = 'rgba(48,45,44,.45)'; x.lineWidth = .9; x.beginPath(); x.moveTo(px, py); for (let k = 0; k < 6; k++) x.lineTo(px += (rnd() - .5) * 44, py += (rnd() - .5) * 44); x.stroke(); }
  x.restore();
  const cross = v => [...map.across, ...map.down].some(q => Math.abs(q - v) < half + 14);
  x.fillStyle = 'rgba(244,214,120,.75)';
  for (let v = 10; v < N; v += 46) if (!cross(v + 11)) { for (const y of map.across) x.fillRect(v, y - 2, 24, 4); for (const d of map.down) x.fillRect(d - 2, v, 4, 24); }
  x.fillStyle = 'rgba(235,230,220,.6)';
  for (const a of map.across) for (const d of map.down) for (let k = -4; k <= 4; k++) for (const s of [-1, 1]) { x.fillRect(d + k * 13 - 4, a + s * (half + 8) - 8, 8, 16); x.fillRect(d + s * (half + 8) - 8, a + k * 13 - 4, 16, 8); }
  // a concrete pad under every building
  for (const [px, py, w, h] of map.walls) {
    const m = 20, r = [px - m, py - m, w + m * 2, h + m * 2]; x.save(); x.shadowColor = 'rgba(70,48,28,.6)'; x.shadowBlur = 12; rect(r, '#a8a297'); x.restore();
    x.strokeStyle = 'rgba(88,82,74,.5)'; x.lineWidth = 1; for (let q = r[0] + 32; q < r[0] + r[2]; q += 32) { x.beginPath(); x.moveTo(q, r[1]); x.lineTo(q, r[1] + r[3]); x.stroke(); } for (let q = r[1] + 32; q < r[1] + r[3]; q += 32) { x.beginPath(); x.moveTo(r[0], q); x.lineTo(r[0] + r[2], q); x.stroke(); }
  }
  // your landing pad
  const [hx, hy] = map.start; x.fillStyle = '#4c5a63'; x.beginPath(); x.arc(hx, hy, 62, 0, 7); x.fill(); x.strokeStyle = '#35d3d6'; x.lineWidth = 5; x.beginPath(); x.arc(hx, hy, 53, 0, 7); x.stroke();
  x.strokeStyle = '#ffffff'; x.lineWidth = 7; x.beginPath(); x.moveTo(hx - 20, hy + 14); x.lineTo(hx, hy - 20); x.lineTo(hx + 20, hy + 14); x.stroke();
  // tracks and craters
  for (let i = 0; i < 26; i++) { let px = rnd() * N, py = rnd() * N, a = rnd() * 7; x.fillStyle = 'rgba(84,60,40,.3)'; const t = (rnd() - .5) * .05; for (let k = 0; k < 70; k++) { a += t; px += Math.cos(a) * 7; py += Math.sin(a) * 7; for (const s of [-9, 9]) { x.save(); x.translate(px, py); x.rotate(a); x.fillRect(-2, s - 3, 4, 6); x.restore(); } } }
  for (let i = 0; i < 46; i++) { const px = rnd() * N, py = rnd() * N, r = 10 + rnd() * 24; blot(px, py, r * 2.1, 'rgba(40,28,20,.5)'); x.strokeStyle = 'rgba(214,186,144,.35)'; x.lineWidth = 3; x.beginPath(); x.arc(px, py, r, 2.2, 5.6); x.stroke(); blot(px + 2, py + 2, r * .8, 'rgba(24,17,14,.6)'); }
  const out = []; const T = N / 4 * S;
  for (let j = 0; j < 4; j++) for (let i = 0; i < 4; i++) { const t = document.createElement('canvas'); t.width = t.height = T; t.getContext('2d').drawImage(c, -i * T, -j * T); out.push(t.toDataURL('image/webp', .86).split(',')[1]); }
  return out;
};
