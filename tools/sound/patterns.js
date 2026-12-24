// Ways of playing chords, for songs.js.
import { voicing, lowest, lint, Q } from './score.js';
import { voice, hz } from './synth.js';

/** Broken chords: pattern is a string of steps per bar, digits pick chord tones. */
export function broken(s, tape, inst, chords, pattern, low, { from = 0, to = 1e9, vol = 0.7, div = 8, gate = 0.8, pan } = {}) {
  const rows = Array.isArray(pattern) ? pattern : [pattern];
  for (let b = from; b < Math.min(to, s.bars); b++) {
    const row = rows[(b - from) % rows.length].replace(/\s/g, ''), st = s.bar / row.length;
    for (let k = 0; k < row.length; k++) {
      if (row[k] === '.') continue; const t = b * s.bar + k * st, c = chords.find((q) => t >= q.t && t < q.t + q.d); if (!c) continue;
      const v = voicing(c, low, 6), n = v[+row[k]], a = s.at(t), e = s.at(t + st * gate);
      voice(tape, inst, hz(n), a, e - a, vol * (k % (row.length / 4) ? 0.85 : 1), { pan });
    }
  }
}
/** Whole chords on a rhythm: x short, X loud and short, = held until the next mark. */
export function comp(s, tape, inst, chords, rhythm, low, { from = 0, to = 1e9, vol = 0.6, n = 3, gate = 0.5, pan } = {}) {
  const rows = Array.isArray(rhythm) ? rhythm : [rhythm];
  for (let b = from; b < Math.min(to, s.bars); b++) {
    const row = rows[(b - from) % rows.length].replace(/\s/g, ''), st = s.bar / row.length;
    for (let k = 0; k < row.length; k++) {
      if (!'xX='.includes(row[k])) continue; const t = b * s.bar + k * st, c = chords.find((q) => t >= q.t && t < q.t + q.d); if (!c) continue;
      let hold = gate; if (row[k] === '=') { let j = k + 1; while (j < row.length && row[j] === '-') j++; hold = j - k - 0.1; }
      const a = s.at(t), e = s.at(t + st * hold);
      const tones = c.tones.length > n ? { ...c, tones: c.tones.filter((_, i) => i !== 0 || c.tones.length <= n).slice(0, n) } : c;
      voicing(tones, low, n).forEach((m, i) => voice(tape, inst, hz(m), a + i * 0.004, e - a, vol * (row[k] === 'X' ? 1.25 : 1), { pan }));
    }
  }
}
/** Root and fifth in turn, the country way. */
export function oompah(s, tape, inst, chords, low, { from = 0, to = 1e9, vol = 0.9, skip = [] } = {}) {
  for (const c of chords) {
    const b = Math.floor(c.t / s.bar); if (b < from || b >= to || skip.includes(b)) continue;
    const r = lowest(c.bass, low), f = lowest((c.root + c.ivs[2]) % 12, low - 5);
    for (let k = 0; k * Q * 2 < c.d; k++) { const t = c.t + k * Q * 2, a = s.at(t); voice(tape, inst, hz(k % 2 ? f : r), a, s.at(t + Q * 0.8) - a, vol); }
  }
}
/** Say so when the tune fights its chords. */
export const check = (name, s, ch) => { const l = lint(s, ch); if (l.length) console.log(`  ${name}: ${l.join('; ')}`); };

