// Reading music written as text. Notes a-g with + or -, then a length (4 =
// quarter) and dots. o4 octave, > up, < down, l8 default length, r rest, ^ tie,
// v0-15 volume, q1-8 gate, & slide into the next note, {c e g}4 chord,
// [..]2 repeat, ' after a note = short. | must fall on a bar line.
import { SR, hz, voice, drums } from './synth.js';

export const Q = 48; // ticks in a quarter note
const SEMI = { c: 0, d: 2, e: 4, f: 5, g: 7, a: 9, b: 11 };

export function parse(src, { bar = Q * 4, name = '' } = {}) {
  // unroll repeats, innermost first
  let s = src; while (/\[[^[\]]*\]\d+/.test(s)) s = s.replace(/\[([^[\]]*)\](\d+)/g, (_, a, n) => (a + ' ').repeat(+n));
  const ev = []; let i = 0, t = 0, oct = 4, len = Q / 2, vol = 12, gate = 7, slide = false, bars = 0;
  const num = () => { let v = ''; while (/\d/.test(s[i])) v += s[i++]; return v === '' ? null : +v; };
  const dur = () => { const n = num(); let d = n ? Q * 4 / n : len, add = d / 2; while (s[i] === '.') { d += add; add /= 2; i++; } return d; };
  const pitch = () => { let n = 12 * (oct + 1) + SEMI[s[i++]]; while (s[i] === '+' || s[i] === '-') n += s[i++] === '+' ? 1 : -1; return n; };
  while (i < s.length) {
    const c = s[i];
    if (c in SEMI) { const n = pitch(), d = dur(); let sh = false; if (s[i] === "'") { sh = true; i++; } ev.push({ t, d, n: [n], v: vol / 15, g: sh ? 0.35 : gate / 8, slide }); slide = false; t += d; }
    else if (c === '{') { i++; const ns = []; const keep = oct; while (s[i] !== '}') { if (s[i] in SEMI) ns.push(pitch()); else { if (s[i] === '>') oct++; if (s[i] === '<') oct--; i++; } } i++; oct = keep; const d = dur(); let sh = false; if (s[i] === "'") { sh = true; i++; } ev.push({ t, d, n: ns, v: vol / 15, g: sh ? 0.35 : gate / 8, slide: false }); t += d; }
    else if (c === 'r') { i++; t += dur(); }
    else if (c === '^') { i++; const d = dur(); ev[ev.length - 1].d += d; t += d; }
    else if (c === 'o') { i++; oct = num(); } else if (c === '>') { oct++; i++; } else if (c === '<') { oct--; i++; }
    else if (c === 'l') { i++; len = dur(); } else if (c === 'v') { i++; vol = num(); } else if (c === 'q') { i++; gate = num(); }
    else if (c === '&') { slide = true; i++; }
    else if (c === '|') { i++; bars++; if (Math.abs(t / bar - Math.round(t / bar)) > 1e-6) throw new Error(`${name}: bar line ${bars} is off by ${(t % bar) / Q} beats`); }
    else if (/\s/.test(c)) i++;
    else throw new Error(`${name}: what is "${c}" at ${i}: ${s.slice(Math.max(0, i - 12), i + 8)}`);
  }
  return { ev, len: t };
}

const QUAL = { '': [0, 4, 7], m: [0, 3, 7], 7: [0, 4, 7, 10], m7: [0, 3, 7, 10], maj7: [0, 4, 7, 11], m7b5: [0, 3, 6, 10], '7b9': [0, 4, 7, 10, 13], 6: [0, 4, 7, 9], m6: [0, 3, 7, 9], dim: [0, 3, 6, 9], sus: [0, 5, 7], 9: [0, 4, 7, 10, 14], m9: [0, 3, 7, 10, 14] };
/** "Dm7", "Bb7", "G/D": root and tones as pitch classes. */
export function chord(name) {
  const m = /^([A-G])([#b]?)([^/]*)(?:\/([A-G])([#b]?))?$/.exec(name); if (!m || !(m[3] in QUAL)) throw new Error('chord ' + name);
  const pc = (l, a) => (SEMI[l.toLowerCase()] + (a === '#' ? 1 : a === 'b' ? 11 : 0)) % 12;
  const root = pc(m[1], m[2]); return { name, root, bass: m[4] ? pc(m[4], m[5]) : root, tones: QUAL[m[3]].map((k) => (root + k) % 12), ivs: QUAL[m[3]] };
}
/** "Dm | Bb7 A7 | .." → list of { t, d, ...chord }. */
export function changes(src, bar = Q * 4) {
  const out = []; src.split('|').map((b) => b.trim()).filter(Boolean).forEach((b, i) => { const c = b.split(/\s+/); c.forEach((n, k) => out.push({ t: i * bar + k * bar / c.length, d: bar / c.length, ...chord(n) })); });
  return out;
}
/** The chord tones nearest above a note, for spreading a chord about a register. */
export const voicing = (c, low, n = c.tones.length) => { const o = []; let k = low; while (o.length < n) { if (c.tones.includes(((k % 12) + 12) % 12)) o.push(k); k++; } return o; };
export const lowest = (pc, low) => { let k = low; while (((k % 12) + 12) % 12 !== pc) k++; return k; };

export class Song {
  constructor(bpm, bars, { swing = 0.5, bar = Q * 4 } = {}) { this.bpm = bpm; this.swing = swing; this.bar = bar; this.bars = bars; this.ticks = bars * bar; this.spt = 60 / bpm / Q; this.parts = []; this.melodies = []; }
  get seconds() { return this.ticks * this.spt; }
  /** Ticks to seconds, with the off-beats pushed late. */
  at(t) { const b = Math.floor(t / Q), f = (t - b * Q) / Q, s = this.swing; return (b + (f < 0.5 ? f * 2 * s : s + (f - 0.5) * 2 * (1 - s))) * Q * this.spt; }
  play(tape, inst, src, bar0 = 0, { vol = 1, pan, lead = false, up = 0, name = '' } = {}) {
    const p = typeof src === 'string' ? parse(src, { bar: this.bar, name: name || src.slice(0, 24) }) : src, t0 = bar0 * this.bar; let last = 0;
    if (lead) this.melodies.push({ name, t0, ev: p.ev });
    for (const e of p.ev) {
      const a = this.at(t0 + e.t), b = this.at(t0 + e.t + e.d * e.g);
      for (const n of e.n) voice(tape, inst, hz(n + up), a, Math.max(0.03, b - a), e.v * vol, { pan, from: e.slide && last ? hz(last + up) : 0 });
      last = e.n[0];
    }
    return p.len / this.bar;
  }
  /** Drum pattern: one string per bar, sixteen steps: x hit, X loud, o soft. */
  beat(tape, kit, pattern, bar0, bars, { vol = 1, pan = 0, wob = 0.05 } = {}) {
    const rows = Array.isArray(pattern) ? pattern : [pattern]; let r = 7;
    for (let b = 0; b < bars; b++) { const row = rows[b % rows.length].replace(/\s/g, ''); for (let k = 0; k < row.length; k++) { const c = row[k]; if (c === '.') continue; r = (r * 16807) % 2147483647; const v = (c === 'X' ? 1.2 : c === 'o' ? 0.45 : 0.85) * (1 + (r / 2147483647 - 0.5) * wob * 2); tape.add(kit, this.at((bar0 + b) * this.bar + k * this.bar / row.length), v * vol, pan); } }
  }
}
/** Point out melody notes that fight the chord under them on the beat. */
export function lint(song, chords) {
  const out = []; for (const m of song.melodies) for (const e of m.ev) {
    const t = m.t0 + e.t; if (t % Q || e.d < Q / 2) continue; const c = chords.find((q) => t >= q.t && t < q.t + q.d); if (!c) continue;
    const pc = e.n[0] % 12, clash = c.tones.some((k) => (pc - k + 12) % 12 === 1) && !c.tones.includes(pc) && e.d >= Q;
    if (clash) out.push(`${m.name} bar ${Math.floor(t / song.bar) + 1} beat ${(t % song.bar) / Q + 1}: ${'C C# D D# E F F# G G# A A# B'.split(' ')[pc]} over ${c.name}`);
  } return out;
}
export { drums, SR };
