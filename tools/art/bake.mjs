// npm run art [-- pictures models letters icons]
// Makes the art that is written in code. Nothing else is touched, so pictures
// and models you draw yourself can live in the same folders under other names.
import fs from 'node:fs';
import path from 'node:path';
import { writePng } from './png.js';
import { rampColor, RAMP_COUNT, R } from './palette.js';
import { PICTURES, paint, TS } from './textures.js';
import { GLYPHS } from './font.js';
import { ICONS, ICON_SIZE, SMALL, icon, small } from './icons.js';

const game = path.resolve(import.meta.dirname, '../../game'), want = process.argv.slice(2), on = (k) => !want.length || want.includes(k);
const dir = (d) => { const p = path.join(game, d); fs.mkdirSync(p, { recursive: true }); return p; };

if (on('pictures')) {
  const to = dir('addons/640k/pictures');
  for (const [name, [, ramp]] of Object.entries(PICTURES)) {
    const t = paint(name), px = new Uint8Array(TS * TS * 4);
    for (let y = 0; y < TS; y++) for (let x = 0; x < TS; x++) {
      const i = (TS - 1 - y) * TS + x, o = (y * TS + x) * 4;
      if (t.cut[i]) px.set([...rampColor(t.ramp[i] === 255 ? R[ramp] : t.ramp[i], t.shade[i]), 255], o);
    }
    writePng(path.join(to, name + '.png'), TS, TS, px, 4);
  }
  console.log(Object.keys(PICTURES).length + ' pictures');
}
if (on('models')) {
  const to = dir('models'), px = new Uint8Array(64 * RAMP_COUNT * 3), { MODELS } = await import('./models.js');
  for (let r = 0; r < RAMP_COUNT; r++) for (let x = 0; x < 64; x++) px.set(rampColor(r, x / 63), (r * 64 + x) * 3);
  writePng(path.join(to, 'colors.png'), 64, RAMP_COUNT, px);
  const { writeGlb } = await import('./glb.js');
  for (const [name, build] of Object.entries(MODELS)) console.log(name.padEnd(12), writeGlb(path.join(to, name + '.glb'), build()) + ' triangles');
}
if (on('letters')) {
  const to = dir('addons/640k/font'), chars = Object.entries(GLYPHS), W = 128, spots = []; let x = 1, y = 1;
  for (const [ch, g] of chars) { if (x + g.w + 1 > W) { x = 1; y += 10; } spots.push([ch, x, y, g]); x += g.w + 2; }
  const H = y + 10, px = new Uint8Array(W * H * 4);
  for (const [, gx, gy, g] of spots) g.rows.forEach((row, j) => { for (let i = 0; i < row.length; i++) if (row[i] === '#') px.set([255, 255, 255, 255], ((gy + j) * W + gx + i) * 4); });
  writePng(path.join(to, 'dos.png'), W, H, px, 4);
  fs.writeFileSync(path.join(to, 'dos.fnt'), ['info face="DOS" size=8 bold=0 italic=0 unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1', `common lineHeight=10 base=7 scaleW=${W} scaleH=${H} pages=1 packed=0`, 'page id=0 file="dos.png"', `chars count=${chars.length}`,
    ...spots.map(([ch, gx, gy, g]) => `char id=${ch.codePointAt(0)} x=${gx} y=${gy} width=${g.w} height=8 xoffset=0 yoffset=0 xadvance=${g.w + 1} page=0 chnl=15`)].join('\n') + '\n');
  console.log(chars.length + ' letters');
}
if (on('icons')) for (const name of Object.keys(ICONS)) {
  const pic = icon(name), N = 512, k = N / ICON_SIZE, px = new Uint8Array(N * N * 3);
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) px.set(pic[Math.floor(y / k) * ICON_SIZE + Math.floor(x / k)], (y * N + x) * 3);
  dir(path.dirname(name)); writePng(path.join(game, name), N, N, px);
  console.log(name);
}
if (on('icons')) for (const name of Object.keys(SMALL)) {
  const p = small(name), px = new Uint8Array(p.length * p[0].length * 4);
  p.flat().forEach((c, i) => px.set(c, i * 4));
  writePng(path.join(dir('pictures'), name + '.png'), p[0].length, p.length, px, 4);
}
