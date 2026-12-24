// Colour is authored as ramps: each runs from shadow to highlight with the hue
// shifted along the way, the way a pixel artist would pick them. Lighting slides
// a surface along its ramp instead of multiplying RGB, which is how the good
// 256-colour games of the time did it with light tables.

//
// This file is for the art tools. The colours the finished picture is allowed to
// have are the small pictures in game/addons/640k/palettes.

const RAMP_DEFS = {
  gray:    ['#08070f', '#1d1b2b', '#3f3c52', '#6f6c84', '#a8a6ba', '#dedee9', '#ffffff'],
  steel:   ['#0a0f20', '#22304c', '#46607f', '#7a97b4', '#b4cbdd', '#f0faff'],
  skin:    ['#2a0f16', '#5c2a24', '#985034', '#cb8050', '#eeb180', '#ffe0ba'],
  orange:  ['#2c0a14', '#6c1c14', '#b43e10', '#ea7014', '#ffaa38', '#ffe698'],
  yellow:  ['#30140c', '#783a0a', '#be780a', '#f0b41c', '#ffe056', '#fffbd2'],
  red:     ['#200514', '#580a20', '#a21624', '#de362e', '#ff785a', '#ffd0ae'],
  brown:   ['#150a14', '#381c1e', '#673824', '#985e34', '#c89156', '#f0cd92'],
  bark:    ['#0c0814', '#251a2c', '#443042', '#694b52', '#926e64', '#c6a286'],
  moss:    ['#04101c', '#0a2a36', '#13504a', '#2a7c56', '#5cb268', '#b6e88c'],
  leaf:    ['#07181a', '#0f3a24', '#206a2a', '#489e30', '#8ccc42', '#e2f48a'],
  teal:    ['#030d1a', '#07303f', '#0c6068', '#179c92', '#54dabe', '#d6fff0'],
  violet:  ['#0b0522', '#25104c', '#4a2382', '#7842ba', '#ab78e4', '#ecd4ff'],
  magenta: ['#170420', '#450c48', '#871d74', '#ca3c98', '#f67cbe', '#ffd8ea'],
  blue:    ['#050622', '#0e1a54', '#1f3f98', '#3b74d6', '#74b2f6', '#d6f2ff'],
  dusk:    ['#05030f', '#130a2e', '#291655', '#4c277a', '#8c408c', '#da728a', '#ffbd8c'],
  rock:    ['#0a0816', '#221c36', '#3f365a', '#63577c', '#9286a2', '#cec5d3'],
  sand:    ['#2e161c', '#6c3e2a', '#ae7a42', '#dbb068', '#f5db9c', '#fff8dc'],
  bog:     ['#031418', '#0a3a26', '#2a7820', '#78c01e', '#cef23a', '#fbffc2'],
  cream:   ['#352030', '#6e4a58', '#ae8480', '#dcba9f', '#f5e2c6', '#fffdf2'],
  sky:     ['#122a6a', '#2350a4', '#3c80d2', '#6cb0ee', '#a6d8fa', '#e8f8ff'],
};
export const RAMP_NAMES = Object.keys(RAMP_DEFS);
/** R.violet etc. gives the index of a ramp. */
export const R = Object.fromEntries(RAMP_NAMES.map((n, i) => [n, i]));
export const RAMP_COUNT = RAMP_NAMES.length;

export const hex = (h) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];

/** Colour of a ramp at position p (0 dark, 1 light), as [r,g,b] 0..255. */
export function rampColor(ramp, p) {
  const stops = RAMP_DEFS[RAMP_NAMES[ramp]];
  const f = Math.min(Math.max(p, 0), 1) * (stops.length - 1);
  const i = Math.min(Math.floor(f), stops.length - 2);
  const a = hex(stops[i]), b = hex(stops[i + 1]), t = f - i;
  return [0, 1, 2].map((k) => Math.round(a[k] + (b[k] - a[k]) * t));
}

