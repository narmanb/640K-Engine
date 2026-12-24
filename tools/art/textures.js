// Textures painted in code, 64x64. "npm run art" writes them to game/addons/640k/pictures as
// ordinary PNG files, which is all the game ever sees: a picture drawn by hand
// in any paint program does just as well.
//
// A dot is painted as a ramp (see palette.js) and a shade from 0 to 1. The ramp
// BASE stands for the colour the picture is given in the list at the bottom, so
// one recipe can make red bricks and grey ones. y counts upwards.
import { R } from './palette.js';
import { hash2, noise2, fbm2, voronoi, clamp, smoothstep, mod, makeRng, TAU } from './math.js';

export const TS = 64;
const BASE = 255;

export class Tex {
  constructor() {
    this.ramp = new Uint8Array(TS * TS).fill(BASE);
    this.shade = new Float32Array(TS * TS).fill(0.5);
    this.glow = new Float32Array(TS * TS);
    this.cut = new Uint8Array(TS * TS).fill(1);
  }
  i(x, y) { return mod(Math.round(y), TS) * TS + mod(Math.round(x), TS); }
  px(x, y, ramp, shade, glow = 0) {
    const i = this.i(x, y);
    this.ramp[i] = ramp; this.shade[i] = clamp(shade); this.glow[i] = glow; this.cut[i] = 1;
  }
  /** fn(x, y) -> [ramp, shade, glow?] or null to leave the texel alone. */
  each(fn) {
    for (let y = 0; y < TS; y++) for (let x = 0; x < TS; x++) {
      const v = fn(x, y);
      if (v) this.px(x, y, v[0], v[1], v[2] || 0);
    }
    return this;
  }
  add(x, y, d) { const i = this.i(x, y); this.shade[i] = clamp(this.shade[i] + d); }
  clear() { this.cut.fill(0); return this; }
  disc(cx, cy, r, fn) {
    for (let y = -Math.ceil(r); y <= r; y++) for (let x = -Math.ceil(r); x <= r; x++) {
      const d = Math.hypot(x, y) / r;
      if (d <= 1) { const v = fn(d, x / r, y / r); if (v) this.px(cx + x, cy + y, v[0], v[1], v[2] || 0); }
    }
    return this;
  }
  line(x0, y0, x1, y1, w, ramp, shade, glow = 0) {
    const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.5) + 1;
    for (let k = 0; k <= n; k++) {
      const t = k / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t;
      const ww = typeof w === 'function' ? w(t) : w;
      const s = typeof shade === 'function' ? shade(t) : shade;
      const h = Math.max(0, (ww - 1) / 2);
      for (let j = -h; j <= h; j++) for (let i = -h; i <= h; i++) this.px(x + i, y + j, ramp, s, glow);
    }
    return this;
  }
}
const q = (v, n = 10) => Math.round(v * n) / n; // flat pixel clusters, not mush

const PAINT = {
  moss() {
    const t = new Tex();
    t.each((x, y) => {
      const v = voronoi(x / 8, y / 8, 8, 3);
      const n = fbm2(x / 16, y / 16, 5, 2, 4);
      let s = 0.52 + (n - 0.5) * 0.22;
      if (v.id > 0.45) s += (v.oy - v.ox) * 0.09;
      if (v.edge < 0.07) s -= 0.06;
      return [BASE, q(s, 16)];
    });
    const r = makeRng(4);
    for (let i = 0; i < 26; i++) {
      const x = r.int(0, 63), y = r.int(0, 63), s = r.range(0.62, 0.72);
      t.px(x, y, BASE, s); t.px(x - 1, y + 1, BASE, s); t.px(x + 1, y + 1, BASE, s + 0.05); t.px(x, y - 1, BASE, 0.4);
    }
    return t;
  },
  rubble() {
    const t = new Tex();
    return t.each((x, y) => {
      const wob = noise2(x / 8, y / 8, 2, 8) * 0.5;
      const v = voronoi(x / 12.8 + wob * 0.4, y / 9.143 + wob * 0.3, 35, 21, 0.7);
      let s = 0.4 + (v.id - 0.5) * 0.16 + (v.oy * 0.55 - v.ox * 0.32) * 0.5;
      if (v.edge < 0.1) s = 0.13; else if (v.edge < 0.2) s -= 0.07;
      return [BASE, q(s, 14)];
    });
  },
  ground() {
    const t = new Tex();
    t.each((x, y) => {
      const n = fbm2(x / 16, y / 16, 41, 2, 4), v = voronoi(x / 16, y / 16, 4, 43);
      return [BASE, q(0.5 + (n - 0.5) * 0.16 - (v.edge < 0.05 ? 0.09 : 0), 16)];
    });
    const r = makeRng(23);
    for (let i = 0; i < 6; i++) {
      const x = r.int(0, 63), y = r.int(0, 63);
      t.disc(x, y, 1.8, (d, a, b) => [BASE, 0.62 + (b - a) * 0.1]); t.px(x + 1, y - 2, BASE, 0.32); t.px(x, y - 2, BASE, 0.32);
    }
    return t;
  },
  planks() {
    const t = new Tex();
    return t.each((x, y) => {
      const row = Math.floor(y / 16), f = y % 16;
      const off = row * 27, end = mod(x + off, 64);
      let s = 0.52 + (hash2(row, 0, 61) - 0.5) * 0.14;
      s += (noise2(x / 21.33, y / 1.6, 62, 0) - 0.5) * 0.16;
      if (f === 15) s += 0.13;
      if (f === 0 || end === 0) s = 0.1; else if (f === 1) s -= 0.12;
      if ((end === 3 || end === 61) && (f === 4 || f === 11)) return [R.steel, 0.72];
      return [BASE, q(s, 13)];
    });
  },
  crate() {
    const t = new Tex();
    return t.each((x, y) => {
      const b = Math.min(x, y, 63 - x, 63 - y);
      const nail = (x < 8 || x > 55) && (y < 8 || y > 55) && [3, 4, 59, 60].includes(x) && [3, 4, 59, 60].includes(y);
      if (nail) return [R.steel, x % 2 ? 0.8 : 0.5];
      if (b < 1) return [BASE, 0.08];
      if (b < 9) return [BASE, b < 2 ? 0.86 : b > 7 ? 0.3 : q(0.66 + (noise2(x / 9, y / 9, 71) - 0.5) * 0.16, 12)];
      const d = x - y;
      if (Math.abs(d) < 6) return [BASE, Math.abs(d) > 4.4 ? 0.24 : q(0.63 + (noise2((x + y) / 9, d, 72) - 0.5) * 0.14, 12)];
      const f = (x - 9) % 12;
      return [BASE, f === 0 ? 0.12 : q(0.42 + (noise2(x, y / 12, 73) - 0.5) * 0.12, 12)];
    });
  },
  metal() {
    const t = new Tex();
    t.each((x, y) => {
      const u = x % 32, v = y % 32;
      let s = 0.5 + (noise2(x / 21.33, y / 2, 81) - 0.5) * 0.1;
      if (u === 0 || v === 0) s = 0.12; else if (u === 1 || v === 31) s = 0.72; else if (u === 31 || v === 1) s = 0.3;
      return [BASE, q(s, 14)];
    });
    for (let y = 0; y < 2; y++) for (let x = 0; x < 2; x++)
      for (const [a, b] of [[5, 5], [27, 5], [5, 27], [27, 27]]) {
        t.disc(x * 32 + a, y * 32 + b, 2.2, (d, i, j) => [BASE, 0.6 + (j - i) * 0.2]);
        t.px(x * 32 + a + 1, y * 32 + b - 2, BASE, 0.2);
      }
    return t;
  },
  bricks() {
    const t = new Tex();
    return t.each((x, y) => {
      const row = Math.floor(y / 16), xx = mod(x + (row % 2) * 16, 64), col = Math.floor(xx / 32);
      const u = xx % 32, v = y % 16, id = hash2(col, row, 91);
      let s = 0.48 + (id - 0.5) * 0.18 + (noise2(x / 5, y / 5, 92) - 0.5) * 0.1;
      if (u < 1 || v < 1) s = 0.1; else if (v > 13) s += 0.16; else if (u < 3) s += 0.09; else if (u > 29 || v < 3) s -= 0.13;
      if (s > 0.12 && noise2(x / 9, y / 9, 95) > 0.76) return [R.moss, q(s + 0.12, 12)];
      return [BASE, q(s, 14)];
    });
  },
  shingles() {
    const t = new Tex();
    return t.each((x, y) => {
      const row = Math.floor(y / 12.8), v = (y % 12.8) / 12.8, xx = mod(x + (row % 2) * 8, 64);
      const u = (xx % 16) / 16 - 0.5, id = hash2(Math.floor(xx / 16), row, 101);
      const curve = v - (0.32 - Math.sqrt(Math.max(0, 0.25 - u * u)) * 0.62);
      let s = 0.42 + (id - 0.5) * 0.18 + v * 0.22;
      if (curve < 0) s = 0.1; else if (curve < 0.13) s = 0.74;
      if (Math.abs(u) > 0.47) s = 0.12;
      return [BASE, q(s, 13)];
    });
  },
  grass() {
    const t = new Tex();
    t.each((x, y) => {
      const n = fbm2(x / 21.333, y / 21.333, 181, 2, 3);
      const v = voronoi(x / 8, y / 8, 8, 183);
      return [BASE, q(0.55 + (n - 0.5) * 0.18 + (v.id > 0.55 ? (v.oy - v.ox) * 0.05 : 0), 18)];
    });
    const r = makeRng(31);
    for (let i = 0; i < 22; i++) {
      const x = r.int(0, 63), y = r.int(0, 63);
      t.px(x, y, BASE, 0.42); t.px(x - 1, y + 1, BASE, 0.68); t.px(x + 1, y + 1, BASE, 0.7); t.px(x, y + 1, BASE, 0.5);
    }
    return t;
  },
  sand() {
    const t = new Tex();
    return t.each((x, y) => {
      const n = Math.sin((y + noise2(x / 16, y / 16, 211, 4) * 14) / 64 * TAU * 5);
      return [BASE, q(0.68 + n * 0.05 + (hash2(x, y, 212) > 0.975 ? -0.16 : 0), 16)];
    });
  },
  water() {
    const t = new Tex();
    return t.each((x, y) => [BASE, fbm2(x / 16, y / 16, 161, 3, 4) * 1.8 % 1]);
  },
  web() {
    const t = new Tex().clear();
    for (let i = 0; i < 9; i++) { const a = i / 8 * Math.PI / 2; t.line(0, 63, Math.cos(a) * 62, 63 - Math.sin(a) * 62, 1, R.gray, 0.7); }
    for (let k = 1; k < 6; k++) for (let i = 0; i < 8; i++) {
      const a = i / 8 * Math.PI / 2, b = (i + 1) / 8 * Math.PI / 2, d = k * 11;
      t.line(Math.cos(a) * d, 63 - Math.sin(a) * d, Math.cos(b) * d * 0.98, 63 - Math.sin(b) * d * 0.98, 1, R.gray, 0.6);
    }
    return t;
  },
  blocks() {
    const t = new Tex(), cuts = [[0, 22, 44], [10, 34, 52], [4, 26, 47], [14, 36, 58]];
    t.each((x, y) => {
      const row = y >> 4, v = y & 15, c = cuts[row]; let k = c.length - 1; for (let i = 0; i < c.length; i++) if (x >= c[i]) k = i; if (x < c[0]) k = c.length - 1;
      const u = mod(x - c[k], 64), w = mod(c[(k + 1) % c.length] - c[k], 64) || 64, tone = (hash2(row * 7 + k, 3, 95) - 0.5) * 0.14;
      if (v === 0 || u === 0) return [BASE, 0.3];
      let s = 0.56 + tone + (fbm2(x / 8, y / 8, 96, 2, 8) - 0.5) * 0.16;
      if (v === 15 || u === 1) s += 0.13; if (v === 1 || u === w - 1) s -= 0.12;
      return [BASE, q(s, 18)];
    });
    const r = makeRng(97);
    for (let i = 0; i < 9; i++) { const x = r.int(0, 63), y = r.int(0, 63); t.add(x, y, -0.16); t.add(x + 1, y, -0.12); t.add(x + 1, y + 1, 0.08); }
    return t;
  },
  /** Big worn floor slabs. */
  slabs() {
    const t = new Tex();
    return t.each((x, y) => {
      const a = Math.floor(x / 32), b = Math.floor(y / 32), u = x % 32, v = y % 32, id = hash2(a, b, 7);
      let s = 0.46 + (id - 0.5) * 0.14 + (fbm2(x / 16, y / 16, 31, 2, 4) - 0.5) * 0.3;
      if (noise2(x / 3, y / 3, 32) > 0.82) s -= 0.1;
      if (u === 0 || v === 0) s = 0.12; else if (u === 1 || v === 31) s += 0.12; else if (u === 31 || v === 1) s -= 0.1;
      return [BASE, q(s, 14)];
    });
  },
  /** The block wall again, about to give way. */
  crumbling() {
    const t = PAINT.blocks(), r = makeRng(12);
    for (let k = 0; k < 7; k++) {
      let x = 32 + r.range(-6, 6), y = 32 + r.range(-6, 6), a = k / 7 * 6.28 + r.range(-0.3, 0.3);
      for (let i = 0; i < 9; i++) {
        const l = r.range(2, 6), nx = x + Math.cos(a) * l, ny = y + Math.sin(a) * l;
        t.line(x, y - 1, nx, ny - 1, 1, BASE, 0.74); t.line(x, y, nx, ny, i < 4 ? 2 : 1, BASE, 0.05);
        x = nx; y = ny; a += r.range(-0.8, 0.8);
      }
    }
    return t;
  },
  /** A door of upright boards with iron bands and a big keyhole. */
  door() {
    const t = new Tex();
    t.each((x, y) => {
      const u = x % 11, b = Math.floor(x / 11);
      let s = 0.46 + (hash2(b, 3, 5) - 0.5) * 0.12 + (noise2(x / 1.6, y / 16, 6, 0) - 0.5) * 0.2;
      if (u === 0) s = 0.08; else if (u === 1) s += 0.13; else if (u === 10) s -= 0.1;
      if (x < 2 || x > 61 || y > 61) s = 0.1;
      return [BASE, q(s, 13)];
    });
    for (const y0 of [8, 48]) for (let y = 0; y < 8; y++) for (let x = 0; x < TS; x++) {
      const bolt = x % 11 === 6 && (y === 3 || y === 4);
      t.px(x, y0 + y, R.steel, bolt ? 0.85 : y === 7 ? 0.7 : y === 0 ? 0.12 : 0.38);
    }
    for (let y = 22; y < 42; y++) for (let x = 40; x < 54; x++) t.px(x, y, R.steel, y === 41 || x === 40 ? 0.75 : y === 22 || x === 53 ? 0.15 : 0.45);
    t.disc(47, 35, 2.6, () => [R.gray, 0.02]);
    for (let y = 26; y < 34; y++) for (let x = 46; x < 49; x++) t.px(x, y, R.gray, 0.02);
    return t;
  },
  /** Iron bars you can see through. */
  bars() {
    const t = new Tex().clear();
    const bar = (at, up) => { for (let i = 0; i < TS; i++) for (let k = 0; k < 5; k++) t.px(up ? at + k : i, up ? i : at + k, BASE, [0.2, 0.75, 0.6, 0.4, 0.15][up ? k : 4 - k]); };
    bar(6, false); bar(50, false); for (const x of [5, 21, 37, 53]) bar(x, true);
    return t;
  },
  /** A worn carpet with a border, for thrones and altars. */
  carpet() {
    const t = new Tex();
    return t.each((x, y) => {
      const b = Math.min(x, 63 - x), weave = ((x + y) % 2) * 0.05;
      if (b >= 4 && b < 7) return [R.yellow, 0.6 + weave];
      const d = Math.abs((x % 32) - 16) + Math.abs((y % 32) - 16);
      if (b > 9 && d > 7 && d < 10) return [R.yellow, 0.5 + weave];
      return [BASE, q(0.42 + weave + (noise2(x / 9, y / 9, 44) - 0.5) * 0.18, 16)];
    });
  },
};

/** What gets written: file name, recipe, and the ramp that BASE stands for. */
export const PICTURES = {
  wall_bricks: ['bricks', 'rock'], wall_blocks: ['blocks', 'rock'], wall_crumbling: ['crumbling', 'rock'], wall_dark_bricks: ['bricks', 'dusk'],
  wall_rubble: ['rubble', 'bark'], wall_sand_bricks: ['bricks', 'sand'], wall_metal: ['metal', 'steel'], wall_planks: ['planks', 'brown'],
  floor_slabs: ['slabs', 'rock'], floor_dirt: ['ground', 'brown'], floor_moss: ['moss', 'moss'], floor_grass: ['grass', 'leaf'], floor_sand: ['sand', 'sand'], floor_planks: ['planks', 'bark'],
  ceiling_stone: ['ground', 'rock'], roof_shingles: ['shingles', 'red'], carpet: ['carpet', 'red'], water: ['water', 'teal'],
  door_wood: ['door', 'brown'], crate: ['crate', 'brown'], bars: ['bars', 'steel'], web: ['web', 'gray'],
};
export const paint = (name) => PAINT[PICTURES[name][0]]();
