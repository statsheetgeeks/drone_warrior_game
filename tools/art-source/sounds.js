// Makes every sound in the game. render.mjs saves them as WAV files in /audio.
window.SOUNDS = (() => {
  const R = 44100; let ac, out, noise;
  const tone = (f, t, len, vol, type, to) => { const o = ac.createOscillator(), g = ac.createGain(); o.type = type; o.frequency.setValueAtTime(f, t); if (to) o.frequency.exponentialRampToValueAtTime(to, t + len); g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(.001, t + len); o.connect(g).connect(out); o.start(t); o.stop(t + len); };
  const hiss = (t, len, vol, freq, type = 'lowpass') => { const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain(); s.buffer = noise; f.type = type; f.frequency.value = freq; g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(.001, t + len); s.connect(f).connect(g).connect(out); s.start(t, Math.random() * .3, len); };
  const rotor = () => { for (const [f, v] of [[96, .05], [192, .035], [384, .022], [484, .008]]) { const o = ac.createOscillator(), g = ac.createGain(), l = ac.createOscillator(), d = ac.createGain(); o.type = 'sawtooth'; o.frequency.value = f; g.gain.value = v; l.frequency.value = 12; d.gain.value = v * .3; l.connect(d).connect(g.gain); const p = ac.createBiquadFilter(); p.frequency.value = 900; o.connect(p).connect(g).connect(out); o.start(); l.start(); } };
  const S = {   // [seconds, seconds skipped at the start, recipe]
    rotor: [2, 1, rotor],
    gun: [.07, 0, () => { hiss(0, .06, .14, 1900, 'bandpass'); tone(700, 0, .05, .04, 'square', 180); }],
    hit: [.05, 0, () => tone(1100, 0, .04, .05, 'square', 500)],
    weak: [.12, 0, () => { tone(1500, 0, .1, .09, 'triangle', 700); hiss(0, .06, .1, 3000, 'highpass'); }],
    cannon: [.35, 0, () => { hiss(0, .3, .5, 1200); tone(210, 0, .25, .4, 'sine', 50); }],
    step: [.4, 0, () => { tone(85, 0, .3, .6, 'sine', 34); hiss(0, .16, .28, 500); hiss(.02, .2, .04, 2400, 'bandpass'); }],
    boom: [.45, 0, () => { hiss(0, .4, .55, 900); tone(160, 0, .25, .5, 'sine', 35); }],
    bigboom: [1.4, 0, () => { hiss(0, 1.3, 1, 480); tone(110, 0, .8, .5, 'sine', 30); hiss(.25, .7, .4, 900); }],
    hurt: [.4, 0, () => { hiss(0, .3, .7, 2500); tone(320, 0, .35, .3, 'sawtooth', 70); }],
    good: [.5, 0, () => [64, 71, 76, 83].forEach((n, i) => tone(440 * 2 ** ((n - 69) / 12), i * .07, .22, .15, 'triangle'))],
    warn: [.7, 0, () => { tone(420, 0, .65, .1, 'sawtooth', 1250); }],
  };
  const render = async name => {
    const [secs, skip, make] = S[name]; ac = new OfflineAudioContext(1, Math.round(secs * R), R); out = ac.destination;
    noise = ac.createBuffer(1, R * 2, R); const d = noise.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; make();
    const s = (await ac.startRendering()).getChannelData(0).subarray(skip * R), b = new DataView(new ArrayBuffer(44 + s.length * 2)), str = (o, t) => [...t].forEach((c, i) => b.setUint8(o + i, c.charCodeAt(0)));
    str(0, 'RIFF'); b.setUint32(4, 36 + s.length * 2, true); str(8, 'WAVEfmt '); b.setUint32(16, 16, true); b.setUint16(20, 1, true); b.setUint16(22, 1, true); b.setUint32(24, R, true); b.setUint32(28, R * 2, true); b.setUint16(32, 2, true); b.setUint16(34, 16, true); str(36, 'data'); b.setUint32(40, s.length * 2, true);
    s.forEach((v, i) => b.setInt16(44 + i * 2, Math.max(-1, Math.min(1, v)) * 32767, true)); let t = ''; new Uint8Array(b.buffer).forEach(v => t += String.fromCharCode(v)); return btoa(t);
  };
  return { render, names: Object.keys(S) };
})();
