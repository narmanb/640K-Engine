// The little pictures for the window, the .exe and the phone. Drawn 32x32 and made
// sixteen times bigger. Phones cut the edges off round, so the point is in the middle.
import { GLYPHS } from './font.js';
import { hex } from './palette.js';
const S = 32;

function canvas(fill) {
  const px = Array.from({ length: S * S }, (_, i) => fill(i % S, Math.floor(i / S)));
  return { px, set(x, y, c) { if (x >= 0 && y >= 0 && x < S && y < S) px[y * S + x] = c; } };
}
function letters(c, words, x, y, color, shade) {
  for (const ch of words) {
    const g = GLYPHS[ch];
    for (const [d, k] of [[1, shade], [0, color]]) g.rows.forEach((row, j) => [...row].forEach((p, i) => { if (p === '#') c.set(x + i + d, y + j + d, k); }));
    x += g.w + 1;
  }
}

export const ICONS = {
  /** What a new game begins with. */
  'addons/640k/template/icon.png'() {
    const bars = ['#ff5555', '#ffff55', '#55ff55', '#55ffff', '#5555ff'];
    const c = canvas((x, y) => (y >= 25 && y < 30 ? bars[y - 25] : y < 2 || y > 29 ? '#1a1030' : (x + y) % 2 ? '#14123c' : '#1c1a50'));
    const wide = (w) => [...w].reduce((a, ch) => a + GLYPHS[ch].w + 1, -1);
    letters(c, '64', Math.round((S - wide('64')) / 2), 5, '#ffc850', '#801c18');
    letters(c, '0K', Math.round((S - wide('0K')) / 2), 14, '#ffc850', '#801c18');
    return c.px;
  },
  /** The sample game: a passage, and something shining at the end of it. */
  'icon.png'() {
    const c = canvas((x, y) => {
      const u = x - 15.5, v = y - 15.5, d = Math.max(Math.abs(u), Math.abs(v)), side = Math.abs(u) > Math.abs(v);
      if (d < 6) return '#05030f';
      const ring = Math.floor(22 / d * 4) % 2, k = d > 13 ? 2 : d > 9 ? 1 : 0;
      if (Math.floor(d) === 6) return '#0a0816';
      return side ? [['#1d1b2b', '#3f365a', '#63577c'], ['#130a2e', '#221c36', '#3f365a']][ring][k] : v > 0 ? [['#381c1e', '#673824', '#985e34'], ['#251a2c', '#381c1e', '#673824']][ring][k] : ['#0a0816', '#130a2e', '#1d1b2b'][k];
    });
    for (let y = -7; y <= 7; y++) for (let x = -7; x <= 7; x++) {
      const d = Math.abs(x) + Math.abs(y); if (d > 7) continue;
      c.set(16 + x, 16 + y, d === 7 ? '#030d1a' : d < 2 ? '#ffffff' : x + y < -2 ? '#d6fff0' : x - y > 2 ? '#0c6068' : x + y > 2 ? '#179c92' : '#54dabe');
    }
    return c.px;
  },
};
/** Small pictures for the sample game's score panel, written to game/pictures. */
const T = { '.': null, k: '#000000', w: '#ffffff', c: '#55ffff', t: '#00aaaa', y: '#ffff55', o: '#aa5500', p: '#ff55ff', m: '#aa00aa', r: '#aa0000', g: '#aaaaaa' };
export const SMALL = {
  hud_gem: ['...kkkk...', '..kwwcck..', '.kwwccctk.', 'kwwcccccck', 'kkkkkkkkkk', 'ktwccccttk', '.ktwcctk..', '..ktwtk...', '...ktk....', '....k.....'],
  hud_key: ['..kkk.....', '.kyyyk....', 'kywkoyk...', 'kyk.kykkkk', 'kyk.kyyyyk', 'kyokoyoooy', '.kyyykkyky', '..kkk.kykk', '......kk..', '..........'],
  hud_scroll: ['.kkkkkkkk.', 'kmkwwwwkmk', '.kkwwwwkk.', '..kwggwk..', '..krrrrk..', '..kwwwwk..', '..kwggwk..', '.kkwwwwkk.', 'kmkwwwwkmk', '.kkkkkkkk.'],
};
export const small = (name) => SMALL[name].map((row) => [...row].map((c) => (T[c] ? [...hex(T[c]), 255] : [0, 0, 0, 0])));
export const ICON_SIZE = S;
export const icon = (name) => ICONS[name]().map(hex);
