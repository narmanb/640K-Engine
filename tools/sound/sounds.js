// Sound effects: square-wave blips stepped 140 times a second, the way a PC
// speaker driver did it, mixed with noise and FM where a sound card would help.
// Each entry builds one sound; copy a line, change the numbers, listen.
import { fm, noise, wave, lowpass, highpass, band, rand, TAU } from './synth.js';
const SR = 22050, STEP = 1 / 140;
const fall = (t, d) => (t < 0 ? 0 : Math.exp(-t * 4.6 / d)), sin = Math.sin, exp = Math.exp, pow = Math.pow;
const lerp = (a, b, t) => a + (b - a) * Math.max(0, Math.min(1, t));

class Mix {
  constructor(sec) { this.b = new Float32Array(Math.ceil(sec * SR)); }
  add(buf, t = 0, g = 1) { const s = Math.round(t * SR); for (let i = 0; i < buf.length && s + i < this.b.length; i++) if (s + i >= 0) this.b[s + i] += buf[i] * g; return this; }
  /** Square wave: f(t) in Hz is held for each 1/140 s step unless smooth. */
  sq(t0, dur, f, { g = 0.32, duty = 0.5, env = null, smooth = false } = {}) {
    let p = 0; return this.add(wave(dur, (t) => { const q = smooth ? t : Math.floor(t / STEP) * STEP; p = (p + f(q) / SR) % 1; return (p < duty ? 1 : -1) * (env ? env(t) : Math.min(1, (dur - t) * 200)); }, SR), t0, g);
  }
  sin(t0, dur, f, { g = 0.6, env = null, mod = 0, ratio = 1.5 } = {}) { let p = 0; return this.add(wave(dur, (t) => { p += f(t) / SR; return sin(TAU * p + mod * sin(TAU * p * ratio) * fall(t, dur * 0.6)) * (env ? env(t) : fall(t, dur)); }, SR), t0, g); }
  hiss(t0, dur, { lo = 0, hi = 0, bp = 0, q = 2, g = 0.5, env = null, seed = 5 } = {}) { let n = noise(dur, seed, SR); if (bp) n = band(n, bp, q, SR); if (lo) n = lowpass(n, lo, SR); if (hi) n = highpass(n, hi, SR); return this.add(n.map((v, i) => v * (env ? env(i / SR) : fall(i / SR, dur))), t0, g); }
  /** FM note, brought down from the synth's own rate. */
  fm(t0, inst, f, dur, g = 0.5, opt = {}) { const b = lowpass(fm(inst, f, dur, 1, opt), 9000), o = new Float32Array(b.length >> 1); for (let i = 0; i < o.length; i++) o[i] = (b[i * 2] + b[i * 2 + 1]) * 0.5; return this.add(o, t0, g); }
  /** A run of notes on the square wave. */
  run(t0, notes, each, o = {}) { notes.forEach((n, i) => { if (n) this.sq(t0 + i * each, each * (o.hold ?? 1), () => 440 * 2 ** ((n - 69) / 12), { duty: 0.5, ...o }); }); return this; }
}
const ping = { m: { x: 3.5, l: 0.3, a: 0.0005, d: 0.12, s: 0, r: 0.05 }, c: { x: 1, l: 1, a: 0.0005, d: 0.4, s: 0, r: 0.2 }, fb: 0 };
const chime = { m: { x: 2, l: 0.16, a: 0.001, d: 0.3, s: 0, r: 0.1 }, c: { x: 1, l: 1, a: 0.001, d: 0.7, s: 0, r: 0.3 }, fb: 0 };
const metal = { m: { x: 2.76, l: 0.7, a: 0.0005, d: 0.3, s: 0.1, r: 0.1, k: 0.1 }, c: { x: 1, l: 1, a: 0.0005, d: 0.5, s: 0, r: 0.2 }, fb: 0.05 };
const wood = { m: { x: 1.5, l: 0.3, a: 0.0005, d: 0.03, s: 0, r: 0.02 }, c: { x: 1, l: 1, a: 0.0005, d: 0.1, s: 0, r: 0.05 }, fb: 0 };
const toot = { m: { x: 1, l: 0.35, a: 0.01, d: 0.2, s: 0.6, r: 0.04 }, c: { x: 1, l: 1, a: 0.008, d: 0.3, s: 0.8, r: 0.05 }, fb: 0.12 };
const N = (n) => 440 * 2 ** ((n - 69) / 12);
/** A cartoon voice: a buzz through two moving formants. */
const voiceBuf = (dur, f0, f1, f2, env, buzz = 0.18) => { let p = 0; const src = wave(dur, (t) => { p = (p + f0(t) / SR) % 1; return p < buzz ? 1 : -buzz / (1 - buzz); }, SR); const a = band(src.slice(), f1, 6, SR), b = band(src.slice(), f2, 8, SR); return a.map((v, i) => (v * 0.7 + b[i] * 0.5) * env(i / SR)); };
const hump = (d, a = 0.03) => (t) => Math.min(1, t / a) * Math.min(1, Math.max(0, d - t) / 0.06);

/** The sounds that come with the engine: game/addons/640k/sounds. */
export const ENGINE = {
  // the machine and the menus
  menu_move: () => new Mix(0.05).sq(0, 0.035, () => N(76), { g: 0.18 }),
  menu_ok: () => new Mix(0.16).run(0, [76, 83], 0.05, { g: 0.22 }).fm(0.05, ping, N(83), 0.06, 0.2),
  menu_back: () => new Mix(0.14).run(0, [74, 67], 0.05, { g: 0.2 }),
  tick: () => new Mix(0.04).sq(0, 0.022, () => N(86), { g: 0.16 }),
  post: () => new Mix(0.24).sq(0, 0.2, () => 896, { g: 0.3 }),
  key_click: () => new Mix(0.03).hiss(0, 0.018, { bp: 2700, q: 1.5, g: 0.55 }).fm(0, wood, 900, 0.01, 0.15),
  disk: () => { const m = new Mix(0.75); [0, 0.06, 0.12, 0.3, 0.36, 0.42, 0.48, 0.62].forEach((t, i) => m.sq(t, 0.03, () => 92 + (i % 3) * 14, { g: 0.12, duty: 0.2 }).hiss(t, 0.02, { bp: 1200, g: 0.3 })); return m; },
  page: () => new Mix(0.13).hiss(0, 0.11, { bp: (t) => 2200 + t * 16000, q: 1.2, g: 0.55, env: hump(0.11, 0.03) }),
  nope: () => new Mix(0.4).fm(0, toot, N(55), 0.13, 0.5).fm(0.16, toot, N(51), 0.18, 0.5),
  // getting about
  step: () => new Mix(0.06).hiss(0, 0.03, { bp: 2400, q: 1.5, g: 0.6 }).fm(0, wood, 520, 0.03, 0.22),
  step_soft: () => new Mix(0.06).hiss(0, 0.05, { lo: 1500, g: 0.8 }).sin(0, 0.04, (t) => 130 - t * 900, { g: 0.35 }),
  step_wood: () => new Mix(0.09).fm(0, wood, 300, 0.05, 0.55).hiss(0, 0.02, { hi: 2000, g: 0.12 }),
  step_wet: () => new Mix(0.11).hiss(0, 0.08, { bp: (t) => 900 + t * 9000, q: 1.6, g: 0.5 }).sin(0.02, 0.06, (t) => 420 + t * 5200, { g: 0.2 }),
  jump: () => new Mix(0.2).sq(0, 0.17, (t) => 190 * pow(2, t * 9.2), { g: 0.3, env: (t) => 1 - t * 4 }).sin(0, 0.14, (t) => 190 * pow(2, t * 9), { g: 0.25 }),
  land: () => new Mix(0.14).sin(0, 0.12, (t) => 60 + 110 * exp(-t * 40), { g: 0.85 }).hiss(0, 0.05, { lo: 1300, g: 0.5 }),
  splash: () => { const m = new Mix(0.5).hiss(0, 0.42, { bp: (t) => 2600 * exp(-t * 4) + 500, q: 1, g: 0.8 }); [0.08, 0.15, 0.21, 0.3].forEach((t, i) => m.sin(t, 0.07, (q) => 500 + i * 160 + q * 6000, { g: 0.22 })); return m; },
  bounce: () => new Mix(0.62).sin(0, 0.6, (t) => (130 + 640 * (1 - exp(-t * 7))) * (1 + 0.2 * sin(TAU * 15 * t) * fall(t, 0.7)), { g: 0.7, mod: 2.4, ratio: 1, env: (t) => fall(t, 0.62) }).hiss(0, 0.06, { lo: 900, g: 0.7 }),
  // finding things
  pickup: () => new Mix(0.2).sq(0, 0.028, () => N(88), { g: 0.16 }).fm(0.026, ping, N(93), 0.12, 0.42),
  gem: () => new Mix(0.2).fm(0, ping, 1900, 0.12, 0.5).hiss(0, 0.008, { hi: 3000, g: 0.5 }),
  key: () => { const m = new Mix(1.1); [76, 80, 83, 88, 87, 92].forEach((n, i) => m.fm(i * 0.075, chime, N(n), 0.3, 0.34).sq(i * 0.075, 0.03, () => N(n), { g: 0.09 })); return m; },
  power: () => { const m = new Mix(0.5); for (let i = 0; i < 10; i++) m.sq(i * 0.032, 0.03, (t) => N(57 + i * 2) * (1 + (Math.floor(t / STEP) % 2) * 0.5), { g: 0.2, duty: 0.3 }); return m.fm(0.33, ping, N(88), 0.12, 0.35); },
  heal: () => new Mix(0.6).hiss(0, 0.09, { bp: (t) => 2000 + t * 22000, q: 1.6, g: 0.4 }).fm(0.09, chime, N(72), 0.12, 0.32).fm(0.18, chime, N(76), 0.12, 0.32).fm(0.27, chime, N(79), 0.25, 0.36),
  secret: () => { const m = new Mix(1.7); [68, 72, 70, 74, 78, 84].forEach((n, i) => m.fm(i * 0.12, chime, N(n), 0.5, 0.32).fm(i * 0.12 + 0.03, chime, N(n + 7.05), 0.4, 0.14)); return m.hiss(0.6, 0.8, { bp: (t) => 4000 + 2500 * sin(t * 30), q: 6, g: 0.18 }); },
  checkpoint: () => { const m = new Mix(1.0); [[69, 0], [73, 0.07], [76, 0.14], [74, 0.3], [78, 0.37], [81, 0.44]].forEach(([n, t]) => m.fm(t, chime, N(n), 0.34, 0.34).sq(t, 0.05, () => N(n), { g: 0.12 })); return m; },
  life: () => { const m = new Mix(1.25); [67, 71, 74, 79, 78, 79, 83, 86].forEach((n, i) => m.sq(i * 0.085, 0.075, () => N(n), { g: 0.2 }).fm(i * 0.085, chime, N(n), 0.25, 0.3)); return m; },
  // doors and machinery
  door: () => new Mix(0.95).sq(0, 0.62, (t) => 95 + 60 * sin(t * 12) + t * 80, { g: 0.13, duty: 0.12, smooth: true, env: (t) => hump(0.62, 0.05)(t) * (0.6 + 0.4 * sin(t * 61)) }).fm(0.7, wood, 110, 0.1, 0.9).sin(0.7, 0.15, (t) => 80 - t * 150, { g: 0.6 }),
  gate: () => { const m = new Mix(1.5); for (let i = 0; i < 16; i++) m.fm(i * 0.075, metal, 330 + (i % 3) * 70, 0.03, 0.22).hiss(i * 0.075, 0.03, { bp: 2000, g: 0.35, seed: i + 1 }); return m.hiss(0, 1.25, { lo: 240, g: 1.4, env: hump(1.25, 0.1) }).fm(1.24, metal, 120, 0.2, 0.7); },
  locked: () => new Mix(0.26).sq(0, 0.09, () => 118, { g: 0.32 }).sq(0.12, 0.11, () => 104, { g: 0.32 }).fm(0, metal, 300, 0.03, 0.25),
  switch: () => new Mix(0.32).fm(0, metal, 190, 0.16, 0.65).sin(0, 0.12, (t) => 90 - t * 200, { g: 0.6 }).hiss(0, 0.03, { bp: 1500, g: 0.7 }),
  ratchet: () => { const m = new Mix(0.42); for (let i = 0; i < 7; i++) m.fm(i * 0.05, metal, 760 + i * 50, 0.02, 0.32).hiss(i * 0.05, 0.012, { hi: 2500, g: 0.5, seed: i + 2 }); return m; },
  knock: () => new Mix(0.26).fm(0, wood, 240, 0.05, 0.8).fm(0.12, wood, 215, 0.05, 0.7),
  creak: () => new Mix(0.95).sq(0, 0.9, (t) => 130 + 70 * sin(t * 7) + 18 * sin(t * 53), { g: 0.12, duty: 0.1, smooth: true, env: hump(0.9, 0.15) }),
  hum: () => new Mix(0.8).sin(0, 0.78, (t) => 110 + 3 * sin(t * 40), { g: 0.4, mod: 2.5, ratio: 2, env: hump(0.78, 0.2) }).sin(0, 0.78, (t) => 660 + 22 * sin(t * 34), { g: 0.1, env: hump(0.78, 0.25) }),
  warp: () => new Mix(1.0).sq(0, 0.8, (t) => 220 * pow(2, (Math.floor(t * 18) % 4) * 0.33 + t * 2.2), { g: 0.16, env: (t) => 1 - t * 1.1 }).hiss(0, 0.9, { bp: (t) => 400 + t * 3400, q: 2, g: 0.45, env: hump(0.9, 0.4) }),
  // trouble
  swing: () => new Mix(0.16).hiss(0, 0.15, { bp: (t) => 700 + 3200 * sin(Math.min(1, t / 0.13) * Math.PI), q: 2.4, g: 1.0, env: (t) => sin(Math.min(1, t / 0.15) * Math.PI) }),
  hit: () => new Mix(0.16).sq(0, 0.1, (t) => 240 - t * 1500, { g: 0.3 }).fm(0, wood, 190, 0.08, 0.7),
  clang: () => new Mix(0.55).fm(0, metal, 420, 0.4, 0.6).fm(0, metal, 1130, 0.2, 0.3).hiss(0, 0.02, { hi: 2000, g: 0.6 }),
  zap: () => new Mix(0.3).sq(0, 0.2, (t) => 1500 * exp(-t * 11) + 120 + (Math.floor(t / STEP) % 2) * 170, { g: 0.26, duty: 0.35 }).sin(0, 0.26, (t) => 1300 * exp(-t * 13) + 90, { g: 0.5, mod: 3, ratio: 1.41 }).hiss(0, 0.05, { hi: 1500, g: 0.3 }),
  empty: () => new Mix(0.14).fm(0, metal, 900, 0.02, 0.22).hiss(0, 0.012, { hi: 3000, g: 0.5 }).fm(0.07, metal, 700, 0.02, 0.22).hiss(0.07, 0.012, { hi: 3000, g: 0.4 }),
  hurt: () => new Mix(0.36).sq(0, 0.3, (t) => 520 - t * 1250 + (Math.floor(t / STEP) % 3) * 90, { g: 0.32, env: (t) => 1 - t * 2.6 }).hiss(0, 0.1, { bp: 1300, g: 0.5 }).add(voiceBuf(0.26, (t) => 330 - t * 420, (t) => 900 - t * 1200, 1900, hump(0.26)), 0.02, 0.35),
  ouch: () => new Mix(0.32).add(voiceBuf(0.28, (t) => 260 + 120 * exp(-t * 18) - t * 260, (t) => 850 - t * 1500, (t) => 1500 - t * 1500, hump(0.28, 0.012)), 0, 1.0),
  lose: () => { const m = new Mix(1.5); [[71, 0], [70, 0.14], [69, 0.28], [68, 0.42], [64, 0.58], [59, 0.74]].forEach(([n, t], i) => m.sq(t, i === 5 ? 0.62 : 0.13, (q) => N(n) * (i === 5 ? 1 + 0.05 * sin(TAU * 7 * q) - q * 0.25 : 1), { g: 0.26, env: (q) => (i === 5 ? 1 - q * 1.5 : 1) }).fm(t, toot, N(n - 12), i === 5 ? 0.55 : 0.12, 0.4)); return m; },
  crack: () => { const m = new Mix(0.4), r = rand(9); for (let i = 0; i < 7; i++) m.hiss(r() * 0.16, 0.04, { bp: 700 + r() * 2200, q: 1.5, g: 0.8, seed: i + 3 }); return m.sin(0, 0.14, (t) => 105 - t * 400, { g: 0.7 }); },
  smash: () => { const m = new Mix(0.5), r = rand(3); m.hiss(0, 0.16, { bp: 1100, q: 1, g: 1.0 }); for (let i = 0; i < 9; i++) m.fm(i * 0.024 + r() * 0.02, wood, 170 + r() * 420, 0.05, 0.5 * (1 - i * 0.07)); return m.sin(0, 0.12, (t) => 130 - t * 600, { g: 0.6 }); },
  splat: () => new Mix(0.26).hiss(0, 0.16, { bp: (t) => 1500 * exp(-t * 12) + 260, q: 1.2, g: 1.2 }).sin(0, 0.09, (t) => 190 - t * 1200, { g: 0.6 }),
  grunt: () => new Mix(0.34).add(voiceBuf(0.3, (t) => 92 - t * 60, (t) => 520 - t * 500, 1000, hump(0.3, 0.02), 0.14), 0, 1.1),
  mumble: () => new Mix(0.42).add(voiceBuf(0.36, (t) => 128 + 22 * sin(t * 31) - t * 40, (t) => 470 + 210 * sin(t * 27), (t) => 1150 + 260 * sin(t * 19 + 1), (t) => hump(0.36, 0.03)(t) * (0.55 + 0.45 * Math.abs(sin(t * 26)))), 0, 0.9),
  roar: () => new Mix(1.15).add(voiceBuf(1.05, (t) => 78 + 30 * sin(t * 3) + 8 * sin(t * 160), (t) => 420 + 380 * sin(Math.min(1, t) * Math.PI), (t) => 1000 + 500 * sin(t * 3), hump(1.05, 0.08), 0.1), 0, 1.2).hiss(0, 1.0, { bp: 700, q: 1.5, g: 0.5, env: (t) => hump(1.0, 0.08)(t) * (0.5 + 0.5 * sin(TAU * 38 * t)) }),
  stomp: () => new Mix(0.34).sin(0, 0.3, (t) => 44 + 90 * exp(-t * 24), { g: 1.0 }).hiss(0, 0.08, { lo: 700, g: 0.8 }),
  slam: () => { const m = new Mix(0.85).sin(0, 0.6, (t) => 38 + 120 * exp(-t * 16), { g: 1.1 }).hiss(0, 0.4, { lo: 900, g: 1.0 }); [0.16, 0.24, 0.33, 0.45].forEach((t, i) => m.hiss(t, 0.05, { bp: 900 + i * 500, g: 0.35, seed: i + 5 })); return m; },
  thunder: () => new Mix(1.6).hiss(0, 0.06, { hi: 1200, g: 0.9 }).hiss(0.03, 1.5, { lo: (t) => 900 * exp(-t * 2.4) + 90, g: 2.2, env: (t) => fall(t, 1.6) * (0.7 + 0.3 * sin(t * 23)) }),
};
/** The sounds of the sample game: game/sounds. Put yours here. */
export const GAME = {
  whip: () => new Mix(0.3).hiss(0, 0.16, { bp: (t) => 900 + 5200 * (t / 0.16) ** 2, q: 2.2, g: 0.8, env: (t) => t / 0.16 }).hiss(0.16, 0.05, { hi: 1800, g: 1.2 }).sq(0.16, 0.05, (t) => 1900 - t * 24000, { g: 0.2 }),
  crumble: () => { const m = new Mix(0.7), r = rand(21); for (let i = 0; i < 12; i++) m.hiss(i * 0.04 + r() * 0.03, 0.07, { bp: 300 + r() * 1100, q: 1.3, g: 0.9 * (1 - i * 0.06), seed: i + 2 }); return m.sin(0, 0.3, (t) => 80 - t * 120, { g: 0.9 }); },
  squeal: () => new Mix(0.34).add(voiceBuf(0.3, (t) => 420 + 260 * sin(t * 24) - t * 700, (t) => 1100 - t * 900, 2100, hump(0.3, 0.02)), 0, 0.9).hiss(0, 0.06, { bp: 1400, g: 0.4 }),
  shuffle: () => new Mix(0.16).hiss(0, 0.14, { bp: (t) => 500 + t * 2600, q: 1.8, g: 0.7, env: hump(0.14, 0.05) }),
  stairs: () => { const m = new Mix(1.3); for (let i = 0; i < 6; i++) m.fm(i * 0.17, wood, 330 - i * 26, 0.04, 0.6).sq(i * 0.17, 0.1, () => N(67 - i * 3), { g: 0.16 }); return m; },
};
/** Finish a sound: a gentle roll-off, even loudness, and eight bits' worth of grit. */
export function finish(m, loud = 0.8) {
  const b = lowpass(m.b, 9000, SR); let p = 0; for (const v of b) p = Math.max(p, Math.abs(v)); const g = p > loud ? loud / p : Math.min(1.35, loud / Math.max(p, 0.05));
  const r = rand(77), n = b.length, out = new Float32Array(n); for (let i = 0; i < n; i++) { const v = Math.tanh(b[i] * g * 1.1) * Math.min(1, (n - i) / 90); out[i] = v === 0 ? 0 : Math.round(v * 127 + (r() - 0.5) * 0.7) / 127; }
  return out;
}
export const SFX_RATE = SR;
