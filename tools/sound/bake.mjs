// npm run sound [-- name ...]
// Makes the sounds and the music. Without names it makes all of them; "engine",
// "game" and "music" stand for whole groups.
import fs from 'node:fs';
import path from 'node:path';
import { createOggEncoder } from 'wasm-media-encoders';
import * as songs from './songs.js';
import { ENGINE, GAME, finish, SFX_RATE } from './sounds.js';
import { wav, SR } from './synth.js';

const game = path.resolve(import.meta.dirname, '../../game'), want = process.argv.slice(2);
const wanted = (group, name) => !want.length || want.includes(group) || want.includes(name);
let made = 0, bad = 0;
for (const [group, list, dir] of [['engine', ENGINE, 'addons/640k/sounds'], ['game', GAME, 'sounds']]) {
  fs.mkdirSync(path.join(game, dir), { recursive: true });
  for (const [name, build] of Object.entries(list)) {
    if (!wanted(group, name)) continue;
    const o = finish(build()), loud = o.reduce((a, v) => Math.max(a, Math.abs(v)), 0); made++;
    if (!(loud > 0.1) || o.some((v) => !Number.isFinite(v))) { bad++; console.log(`${name}: ${loud > 0.1 ? 'broken numbers' : 'nearly silent'}`); }
    fs.writeFileSync(path.join(game, dir, name + '.wav'), wav([o], SFX_RATE));
  }
}
if (made) console.log(`${made} sounds`);
fs.mkdirSync(path.join(game, 'music'), { recursive: true });
for (const [name, build] of Object.entries(songs)) {
  if (!wanted('music', name)) continue;
  const t = build(), gain = 0.155 / t.rms(), soft = (v) => { const a = Math.abs(v * gain); return Math.sign(v) * (a < 0.6 ? a : 0.6 + 0.38 * Math.tanh((a - 0.6) / 0.38)); };
  const L = t.L.map(soft), R = t.R.map(soft), enc = await createOggEncoder(), out = []; made++;
  enc.configure({ channels: 2, sampleRate: SR, vbrQuality: 3 });
  for (let i = 0; i < t.n; i += 65536) out.push(Buffer.from(enc.encode([L.subarray(i, i + 65536), R.subarray(i, i + 65536)])));
  out.push(Buffer.from(enc.finalize()));
  const b = Buffer.concat(out); fs.writeFileSync(path.join(game, 'music', name + '.ogg'), b);
  console.log(`${name}: ${(t.n / SR).toFixed(1)} s, ${(b.length / 1024) | 0} KB`);
}
if (!made) { console.log('Nothing by that name.'); process.exit(2); }
process.exit(bad ? 1 : 0);
