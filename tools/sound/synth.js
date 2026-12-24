// A small synthesizer in the manner of an early-90s FM sound card: two-operator
// voices with coarse wave tables, played twice slightly out of tune for stereo.
export const SR = 44100;
const N = 1024, MASK = N - 1;
export const TAU = Math.PI * 2;
/** Sine, half sine, rectified sine, quarter sine: the four shapes the chips had. */
const WAVES = [0, 1, 2, 3].map((k) => Float32Array.from({ length: N }, (_, i) => {
  const s = Math.sin(((i + 0.5) / N) * TAU);
  return k === 0 ? s : k === 1 ? Math.max(0, s) : k === 2 ? Math.abs(s) : (i % (N / 2) < N / 4 ? Math.abs(s) : 0);
}));
export const hz = (midi) => 440 * 2 ** ((midi - 69) / 12);
export const db = (d) => 10 ** (d / 20);

/** A stereo tape. When `loop` is set, anything past the end wraps to the start. */
export class Tape {
  constructor(seconds, loop = false) { this.n = Math.round(seconds * SR); this.L = new Float32Array(this.n); this.R = new Float32Array(this.n); this.loop = loop; }
  add(buf, t, gain = 1, pan = 0) {
    const s = Math.round(t * SR), gl = gain * Math.cos((pan + 1) * Math.PI / 4) * 1.2, gr = gain * Math.sin((pan + 1) * Math.PI / 4) * 1.2;
    for (let i = 0; i < buf.length; i++) { let j = s + i; if (j >= this.n) { if (!this.loop) break; j %= this.n; } if (j < 0) continue; this.L[j] += buf[i] * gl; this.R[j] += buf[i] * gr; }
  }
  mix(o, g = 1) { for (let i = 0; i < this.n; i++) { this.L[i] += o.L[i] * g; this.R[i] += o.R[i] * g; } return this; }
  /** Bouncing echo, already running when a loop starts. */
  echo(time, back = 0.35, wet = 0.3, tone = 0.45) {
    const d = Math.round(time * SR), a = new Float32Array(d), b = new Float32Array(d); let p = 0, la = 0, lb = 0;
    for (let pass = this.loop ? 0 : 1; pass < 2; pass++) for (let i = 0; i < this.n; i++) {
      const x = a[p], y = b[p]; la += (x - la) * tone; lb += (y - lb) * tone;
      const l = this.L[i], r = this.R[i];
      a[p] = (l + r) * 0.5 + lb * back; b[p] = la * back; p = (p + 1) % d;
      if (pass) { this.L[i] = l + x * wet; this.R[i] = r + y * wet; }
    }
    return this;
  }
  peak() { let m = 0; for (let i = 0; i < this.n; i++) m = Math.max(m, Math.abs(this.L[i]), Math.abs(this.R[i])); return m; }
  rms() { let s = 0; for (let i = 0; i < this.n; i++) s += this.L[i] ** 2 + this.R[i] ** 2; return Math.sqrt(s / this.n / 2); }
}

/**
 * One FM note as a mono buffer.
 * inst: { m: op, c: op, fb, add, vib: [cents, hz, delay], trem: [depth, hz], bend: [semitones, seconds] }
 * op:   { x: multiple, l: level, a, d, s, r, w: wave, k: brightness lost per octave up }
 * Sustain s is a level; for plucked sounds use s = 0 and let d ring.
 */
export function fm(inst, freq, dur, vel = 1, { cents = 0, from = 0, glide = 0.06 } = {}) {
  const { m, c } = inst, f = freq * 2 ** ((cents + (inst.tune ?? 0)) / 1200);
  const total = Math.min(8, dur + (c.r ?? 0.05) * 3), n = Math.ceil(total * SR), out = new Float32Array(n), gate = Math.round(dur * SR);
  const mk = (o) => ({ up: 1 / Math.max(1, (o.a ?? 0.002) * SR), dk: Math.exp(-4.6 / Math.max(1, (o.d ?? 0.3) * SR)), rk: Math.exp(-4.6 / Math.max(1, (o.r ?? 0.05) * 3 * SR)), s: o.s ?? 0, e: 0, st: 0 });
  const em = mk(m), ec = mk(c), wm = WAVES[m.w ?? 0], wc = WAVES[c.w ?? 0];
  const oct = Math.log2(f / 262), lm = m.l * (0.55 + 0.45 * vel) * 2 ** (-(m.k ?? 0.35) * oct) * N, lc = (c.l ?? 1) * vel * (oct > 0 ? 2 ** (-0.18 * oct) : 1);
  const [vc, vh, vd] = inst.vib ?? [0, 5.5, 0], [td, th] = inst.trem ?? [0, 5], [bs, bt] = inst.bend ?? [0, 0.05], fb = (inst.fb ?? 0) * N;
  let pm = 0, pc = 0, y1 = 0, y2 = 0, rate = 1;
  const step = (e, i) => {
    if (i >= gate) e.e *= e.rk;
    else if (e.st === 0) { e.e += e.up; if (e.e >= 1) { e.e = 1; e.st = 1; } } else e.e = e.s + (e.e - e.s) * e.dk;
    return e.e;
  };
  for (let i = 0; i < n; i++) {
    if ((i & 31) === 0) {
      const t = i / SR; let cts = 0;
      if (vc && t > vd) cts += vc * Math.sin(TAU * vh * (t - vd)) * Math.min(1, (t - vd) * 5);
      if (bs) cts += bs * 100 * Math.exp(-t / bt * 3);
      if (from) cts += 1200 * Math.log2(from / freq) * Math.max(0, 1 - t / glide);
      rate = (f * 2 ** (cts / 1200) * N) / SR;
    }
    const a = step(em, i), b = step(ec, i);
    const ym = wm[(pm + (y1 + y2) * 0.5 * fb) & MASK] * a; y2 = y1; y1 = ym;
    let y = wc[(inst.add ? pc : pc + ym * lm) & MASK] * b;
    if (inst.add) y += ym * (m.l ?? 1);
    if (td) y *= 1 - td * (0.5 + 0.5 * Math.sin(TAU * th * i / SR));
    out[i] = y * lc;
    pm = (pm + rate * (m.x ?? 1)) % N; pc = (pc + rate * (c.x ?? 1)) % N;
  }
  return out;
}
/** An FM note, left and right a touch out of tune with each other. */
export function voice(tape, inst, freq, t, dur, vel = 1, opt = {}) {
  const w = inst.wide ?? 4, g = (inst.vol ?? 1), p = opt.pan ?? inst.pan ?? 0;
  if (w === 0) return tape.add(fm(inst, freq, dur, vel, opt), t, g, p);
  tape.add(fm(inst, freq, dur, vel, { ...opt, cents: -w }), t, g * 0.62, Math.max(-1, p - 0.55));
  tape.add(fm(inst, freq, dur, vel, { ...opt, cents: w }), t, g * 0.62, Math.min(1, p + 0.55));
}

// ---- noise and drums -------------------------------------------------------------
export function rand(seed = 1) { let s = seed * 2654435761 >>> 0 || 1; return () => { s ^= s << 13; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; }
/** Fill a buffer from a function of time. */
export const wave = (seconds, fn, sr = SR) => { const n = Math.ceil(seconds * sr), o = new Float32Array(n); for (let i = 0; i < n; i++) o[i] = fn(i / sr, i); return o; };
export function lowpass(buf, cut, sr = SR) { let y = 0; for (let i = 0; i < buf.length; i++) { const f = typeof cut === 'function' ? cut(i / sr) : cut, k = 1 - Math.exp(-TAU * f / sr); y += (buf[i] - y) * k; buf[i] = y; } return buf; }
export function highpass(buf, cut, sr = SR) { let y = 0; for (let i = 0; i < buf.length; i++) { const f = typeof cut === 'function' ? cut(i / sr) : cut, k = 1 - Math.exp(-TAU * f / sr); y += (buf[i] - y) * k; buf[i] -= y; } return buf; }
/** Resonant band, for whooshes and voices. */
export function band(buf, freq, q = 4, sr = SR) {
  let lo = 0, bd = 0; for (let i = 0; i < buf.length; i++) { const f = 2 * Math.sin(Math.PI * Math.min(0.24, (typeof freq === 'function' ? freq(i / sr) : freq) / sr)); lo += f * bd; const hi = buf[i] - lo - bd / q; bd += f * hi; buf[i] = bd; } return buf;
}
export const noise = (seconds, seed = 7, sr = SR) => { const r = rand(seed); return wave(seconds, () => r() * 2 - 1, sr); };
const cache = new Map();
const memo = (k, f) => { if (!cache.has(k)) cache.set(k, f()); return cache.get(k); };
const fall = (t, d) => Math.exp(-t * 4.6 / d);
export const drums = {
  kick: () => memo('kick', () => { let p = 0; return wave(0.3, (t) => { p += (48 + 130 * Math.exp(-t * 34)) / SR; return Math.tanh(1.5 * (Math.sin(TAU * p) * fall(t, 0.28) + (t < 0.004 ? 0.4 : 0))) * 0.95; }); }),
  snare: () => memo('snare', () => { const n = highpass(noise(0.24, 3), 900); let p = 0; return n.map((v, i) => { const t = i / SR; p += (185 + 90 * Math.exp(-t * 50)) / SR; return v * 0.62 * fall(t, 0.2) + Math.sin(TAU * p) * 0.55 * fall(t, 0.1); }); }),
  brush: () => memo('brush', () => { const n = band(noise(0.2, 5), 3300, 1.2); return n.map((v, i) => { const t = i / SR; return v * 0.8 * Math.min(1, t * 90) * fall(t, 0.17); }); }),
  hat: () => memo('hat', () => { const n = highpass(noise(0.07, 9), 6500); return n.map((v, i) => { const t = i / SR; return (v * 0.7 + Math.sign(Math.sin(TAU * 5400 * t) * Math.sin(TAU * 8130 * t)) * 0.16) * fall(t, 0.05); }); }),
  open: () => memo('open', () => { const n = highpass(noise(0.4, 11), 6000); return n.map((v, i) => { const t = i / SR; return (v * 0.6 + Math.sign(Math.sin(TAU * 5400 * t) * Math.sin(TAU * 8130 * t)) * 0.16) * fall(t, 0.3); }); }),
  ride: () => memo('ride', () => { const n = highpass(noise(0.5, 13), 5000); return n.map((v, i) => { const t = i / SR; return (v * 0.18 + Math.sin(TAU * 3170 * t + 3 * Math.sin(TAU * 4790 * t)) * 0.4) * fall(t, 0.45); }); }),
  rim: () => memo('rim', () => wave(0.06, (t) => (Math.sin(TAU * 1720 * t) * 0.6 + Math.sin(TAU * 520 * t) * 0.6) * fall(t, 0.035))),
  block: () => memo('block', () => wave(0.12, (t) => Math.sin(TAU * 860 * t + 1.2 * Math.sin(TAU * 1290 * t) * fall(t, 0.03)) * fall(t, 0.09))),
  blockl: () => memo('blockl', () => wave(0.14, (t) => Math.sin(TAU * 610 * t + 1.2 * Math.sin(TAU * 915 * t) * fall(t, 0.03)) * fall(t, 0.1))),
  shaker: () => memo('shaker', () => { const n = band(noise(0.09, 17), 6200, 1.4); return n.map((v, i) => { const t = i / SR; return v * 0.9 * Math.sin(Math.min(1, t / 0.03) * Math.PI / 2) * fall(Math.max(0, t - 0.02), 0.06); }); }),
  tamb: () => memo('tamb', () => { const n = highpass(noise(0.2, 19), 7000); return n.map((v, i) => { const t = i / SR; return (v * 0.4 + Math.sin(TAU * 7900 * t) * 0.2 + Math.sin(TAU * 9300 * t) * 0.16) * fall(t, 0.14) * (0.7 + 0.3 * Math.sin(TAU * 38 * t)); }); }),
  tom: (f = 130) => memo('tom' + f, () => { let p = 0; return wave(0.32, (t) => { p += f * (1 + 0.7 * Math.exp(-t * 26)) / SR; return Math.sin(TAU * p + 0.7 * Math.sin(TAU * p * 1.5) * fall(t, 0.06)) * fall(t, 0.28); }); }),
  timp: (f = 73.4) => memo('timp' + f, () => { let p = 0; return wave(1.1, (t) => { p += f * (1 + 0.05 * Math.exp(-t * 20)) / SR; return (Math.sin(TAU * p) + 0.4 * Math.sin(TAU * p * 1.504) * fall(t, 0.5) + 0.25 * Math.sin(TAU * p * 1.98) * fall(t, 0.4)) * 0.7 * fall(t, 1.0); }); }),
  crash: () => memo('crash', () => { const n = highpass(noise(1.5, 23), 3500); return n.map((v, i) => { const t = i / SR; return (v * 0.55 + Math.sin(TAU * 3410 * t + 4 * Math.sin(TAU * 5230 * t)) * 0.14) * fall(t, 1.3); }); }),
  drip: (f = 1300) => memo('drip' + f, () => { let p = 0; return wave(0.16, (t) => { p += f * (1 + 0.9 * t / 0.16) / SR; return Math.sin(TAU * p) * fall(t, 0.13) * Math.min(1, t * 400); }); }),
  gong: () => memo('gong', () => wave(2.4, (t) => Math.sin(TAU * 98 * t + 2.2 * Math.sin(TAU * 137 * t) * fall(t, 2)) * 0.8 * fall(t, 2.2) * Math.min(1, t * 60))),
};

/** 16-bit WAV file. */
export function wav(ch, sr = SR) {
  const n = ch[0].length, b = Buffer.alloc(44 + n * ch.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + n * ch.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(ch.length, 22);
  b.writeUInt32LE(sr, 24); b.writeUInt32LE(sr * ch.length * 2, 28); b.writeUInt16LE(ch.length * 2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * ch.length * 2, 40);
  let o = 44; for (let i = 0; i < n; i++) for (const c of ch) { b.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(c[i] * 32767))), o); o += 2; }
  return b;
}
