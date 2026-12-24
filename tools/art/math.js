// Small maths toolbox shared by everything. No rendering code in here, so the
// simulation can run in Node for the automated tests.

export const TAU = Math.PI * 2;
export const clamp = (v, a = 0, b = 1) => (v < a ? a : v > b ? b : v);
export const lerp = (a, b, t) => a + (b - a) * t;
export const invLerp = (a, b, v) => clamp((v - a) / (b - a));
export const smooth = (t) => t * t * (3 - 2 * t);
export const smoothstep = (a, b, v) => smooth(clamp((v - a) / (b - a)));
export const mod = (a, n) => ((a % n) + n) % n;
export const sign = (v) => (v < 0 ? -1 : 1);

/** Move `v` toward `target` by at most `step`. */
export function approach(v, target, step) {
  return v < target ? Math.min(v + step, target) : Math.max(v - step, target);
}
/** Frame-rate independent exponential smoothing. */
export const damp = (a, b, rate, dt) => lerp(a, b, 1 - Math.exp(-rate * dt));

export function wrapAngle(a) {
  a = mod(a + Math.PI, TAU);
  return a - Math.PI;
}
export const angleDiff = (from, to) => wrapAngle(to - from);
export const angleLerp = (a, b, t) => a + angleDiff(a, b) * t;
export const angleDamp = (a, b, rate, dt) => a + angleDiff(a, b) * (1 - Math.exp(-rate * dt));
export function angleApproach(a, b, step) {
  const d = angleDiff(a, b);
  return Math.abs(d) <= step ? b : a + Math.sign(d) * step;
}

// ---- easing -------------------------------------------------------------
export const easeOut = (t) => 1 - (1 - t) * (1 - t);
export const easeIn = (t) => t * t;
export const easeOutBack = (t) => 1 + 2.7 * (t - 1) ** 3 + 1.7 * (t - 1) ** 2;
export const easeOutElastic = (t) =>
  t <= 0 ? 0 : t >= 1 ? 1 : 2 ** (-10 * t) * Math.sin(((t * 10 - 0.75) * TAU) / 3) + 1;

// ---- random -------------------------------------------------------------
export function makeRng(seed = 1) {
  let s = seed >>> 0;
  const r = () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  r.range = (a, b) => a + (b - a) * r();
  r.int = (a, b) => Math.floor(a + (b - a + 1) * r());
  r.pick = (arr) => arr[Math.floor(r() * arr.length)];
  r.chance = (p) => r() < p;
  return r;
}

export function hash2(x, y, seed = 0) {
  let h = Math.imul(x | 0, 374761393) ^ Math.imul(y | 0, 668265263) ^ Math.imul(seed | 0, 1274126177);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}

/** Value noise. Pass `period` for noise that tiles. */
export function noise2(x, y, seed = 0, period = 0) {
  const xi = Math.floor(x), yi = Math.floor(y);
  const xf = smooth(x - xi), yf = smooth(y - yi);
  const w = period ? (v) => mod(v, period) : (v) => v;
  const a = hash2(w(xi), w(yi), seed), b = hash2(w(xi + 1), w(yi), seed);
  const c = hash2(w(xi), w(yi + 1), seed), d = hash2(w(xi + 1), w(yi + 1), seed);
  return lerp(lerp(a, b, xf), lerp(c, d, xf), yf);
}
export function fbm2(x, y, seed = 0, oct = 3, period = 0) {
  let v = 0, a = 0.5, f = 1, t = 0;
  for (let i = 0; i < oct; i++) {
    v += a * noise2(x * f, y * f, seed + i * 17, period ? period * f : 0);
    t += a; a *= 0.5; f *= 2;
  }
  return v / t;
}

/**
 * Tiling Voronoi. Returns distance to the nearest cell centre, distance to the
 * nearest border, the offset from the centre, and a stable random id.
 */
export function voronoi(x, y, period, seed = 0, jitter = 0.8) {
  const xi = Math.floor(x), yi = Math.floor(y);
  let f1 = 9, f2 = 9, id = 0, ox = 0, oy = 0;
  for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) {
    const cx = xi + i, cy = yi + j;
    const wx = mod(cx, period), wy = mod(cy, period);
    const px = cx + 0.5 + (hash2(wx, wy, seed) - 0.5) * jitter;
    const py = cy + 0.5 + (hash2(wx, wy, seed + 7) - 0.5) * jitter;
    const d = Math.hypot(px - x, py - y);
    if (d < f1) { f2 = f1; f1 = d; id = hash2(wx, wy, seed + 13); ox = x - px; oy = y - py; }
    else if (d < f2) f2 = d;
  }
  return { f1, f2, edge: f2 - f1, id, ox, oy };
}

// ---- curves -------------------------------------------------------------
/** Catmull-Rom through an array of number arrays. t runs 0..n-1. */
export function catmull(pts, t) {
  const n = pts.length;
  const i = clamp(Math.floor(t), 0, n - 2);
  const f = clamp(t - i);
  const p0 = pts[Math.max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[Math.min(n - 1, i + 2)];
  const out = new Array(p1.length);
  for (let k = 0; k < p1.length; k++) {
    const a = p0[k], b = p1[k], c = p2[k], d = p3[k];
    out[k] = 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f * f * f);
  }
  return out;
}
/** Sample a Catmull-Rom curve into roughly evenly spaced points. */
export function sampleCurve(pts, spacing = 1) {
  const fine = [];
  const n = pts.length;
  for (let i = 0; i < n - 1; i++) for (let k = 0; k < 16; k++) fine.push(catmull(pts, i + k / 16));
  fine.push(pts[n - 1].slice());
  const out = [fine[0]];
  let acc = 0;
  for (let i = 1; i < fine.length; i++) {
    const a = fine[i - 1], b = fine[i];
    let d = 0;
    for (let k = 0; k < Math.min(3, a.length); k++) d += (b[k] - a[k]) ** 2;
    acc += Math.sqrt(d);
    if (acc >= spacing) { out.push(b); acc = 0; }
  }
  if (out[out.length - 1] !== fine[fine.length - 1]) out.push(fine[fine.length - 1]);
  return out;
}
