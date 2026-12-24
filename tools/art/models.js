// The 3D models of the sample game, built in code. "npm run art -- models" writes
// each as game/models/<name>.glb. Models you make in Blender or elsewhere go in the
// same folder; nothing in the engine depends on this file.
//
// Everything is in metres and faces +Z, which is where TextMap wants a thing's front.
// A model is a list of nodes; the names are what scripts use to move the parts.
import { Geo } from './geo.js';
import { R } from './palette.js';
import { TAU, noise2 } from './math.js';

const node = (name, geo, more = {}) => ({ name, geo, ...more });
const G = () => new Geo();
const hoop = (g, y, r, ramp = R.steel, h = 0.07) => g.color(ramp, 0.42).lathe([[r - 0.02, y - h / 2], [r + 0.025, y - h / 2 + 0.01, 1.3], [r + 0.025, y + h / 2 - 0.01, 1.1], [r - 0.02, y + h / 2]], 12, { flat: true });

/** Barrel round Y, standing on y = 0. bulge(t) from 0 bottom to 1 top. */
function barrel(g, r = 0.42, h = 1.05, staves = 12) {
  const ring = (t) => [r * (0.8 + 0.2 * Math.sin(t * Math.PI)), t * h];
  g.color(R.brown, 0.5);
  g.grid(staves, 4, (u, v, i) => { const [q, y] = ring(v), a = u * TAU; return { p: [Math.sin(a) * q, y, Math.cos(a) * q], uv: [u, v], s: 0.86 + 0.28 * noise2(i * 3.7, 2) }; }, { closeU: true, flat: true });
  g.color(R.brown, 0.4).lathe([[r * 0.8, h - 0.005], [r * 0.72, h], [r * 0.72, h - 0.05, 0.7], [0, h - 0.05, 0.9]], 12, { flat: true });
  for (const t of [0.12, 0.36, 0.68, 0.9]) hoop(g, t * h, ring(t)[0]);
  return g;
}

export const MODELS = {
  gem() {
    const g = G(), n = 6, belt = [];
    g.color(R.teal, 0.72, 1);
    const p = (a, r, y) => [Math.sin(a) * r, y, Math.cos(a) * r];
    for (let i = 0; i < n; i++) {
      const a = i / n * TAU, b = (i + 1) / n * TAU, s = [0.75, 1.1, 1.28, 1, 0.62, 0.9][i];
      g.poly([p(a, 0, -0.26), p(b, 0.2, 0.06), p(a, 0.2, 0.06)], null, s * 0.75);
      g.poly([p(a, 0.2, 0.06), p(b, 0.2, 0.06), p(b, 0.11, 0.2), p(a, 0.11, 0.2)], null, s);
      belt.push(p(a, 0.11, 0.2));
    }
    g.poly(belt, null, 1.35);
    return [node('gem', g)];
  },
  key() {
    const g = G().color(R.yellow, 0.62, 0), ring = [];
    for (let i = 0; i <= 10; i++) { const a = i / 10 * TAU; ring.push([Math.cos(a) * 0.12, 0.2 + Math.sin(a) * 0.12, 0, 0.035]); }
    g.tube(ring, 6, { flat: true, caps: false });
    g.push().move(0, -0.09, 0).box(0.06, 0.36, 0.06).pop();
    for (const [y, w] of [[-0.23, 0.15], [-0.13, 0.11]]) g.push().move(0.03 + w / 2, y, 0).box(w, 0.055, 0.05).pop();
    g.color(R.red, 0.6, 1).push().move(0, 0.2, 0).box(0.06, 0.06, 0.05).pop();
    return [node('key', g)];
  },
  scroll() {
    const g = G();
    g.push().rotZ(Math.PI / 2 - 0.3).move(0, -0.24, 0);
    g.color(R.cream, 0.72).lathe([[0, 0], [0.085, 0, 0.8], [0.085, 0.48], [0, 0.48, 0.8]], 8, { flat: true });
    for (const y of [-0.05, 0.48]) g.color(R.violet, 0.5).push().move(0, y, 0).lathe([[0, 0], [0.05, 0], [0.05, 0.05], [0, 0.05]], 6, { flat: true }).pop();
    g.color(R.red, 0.62).push().move(0, 0.2, 0).lathe([[0.092, 0], [0.092, 0.08]], 8, { flat: true }).pop();
    g.color(R.magenta, 0.8, 1).push().move(0, 0.24, 0.09).box(0.07, 0.07, 0.04).pop();
    g.pop();
    return [node('scroll', g)];
  },
  barrel() { return [node('barrel', barrel(G()))]; },
  /** The barrel that is not one. Shut, it looks just like the others. */
  cask() {
    const low = G(), top = G(), r = 0.42;
    const ring = (t) => [r * (0.8 + 0.2 * Math.sin(t * Math.PI)), t * 1.05];
    const part = (g, t0, t1, shift) => g.color(R.brown, 0.5).grid(12, 2, (u, v, i) => { const [q, y] = ring(t0 + (t1 - t0) * v), a = u * TAU; return { p: [Math.sin(a) * q, y - shift, Math.cos(a) * q], uv: [u, v], s: 0.86 + 0.28 * noise2(i * 3.7, 2) }; }, { closeU: true, flat: true });
    part(low, 0, 0.56, 0); for (const t of [0.12, 0.36]) hoop(low, t * 1.05, ring(t)[0]);
    low.color(R.red, 0.22).push().move(0, 0.56, 0).lathe([[0.4, 0], [0, -0.02]], 12, { flat: true }).pop();
    const hinge = [0, 0.588, -0.36];
    top.push().move(0, -hinge[1], -hinge[2]);
    part(top, 0.56, 1, 0); for (const t of [0.68, 0.9]) hoop(top, t * 1.05, ring(t)[0]);
    top.color(R.brown, 0.4).lathe([[r * 0.8, 1.045], [r * 0.72, 1.05], [r * 0.72, 1.0, 0.7], [0, 1.0, 0.9]], 12, { flat: true });
    top.color(R.red, 0.16).push().move(0, 0.595, 0).rotX(Math.PI).lathe([[0.4, 0], [0, 0]], 12, { flat: true }).pop();
    top.pop();
    const teeth = G(), up = G(), eyes = G(), feet = [G(), G()], tongue = G();
    for (let i = 0; i < 9; i++) {
      const a = (i - 4) / 9 * 2.7, x = Math.sin(a) * 0.36, z = Math.cos(a) * 0.36, L = 0.13 + (i % 2) * 0.05;
      teeth.color(R.cream, 0.8).push().move(x, 0.56, z).rotY(a).lathe([[0.045, 0], [0, L]], 4, { flat: true }).pop();
      if (i % 2) up.color(R.cream, 0.7).push().move(x, 0, z + 0.36).rotY(a).rotX(Math.PI).lathe([[0.05, 0], [0, 0.17]], 4, { flat: true }).pop();
    }
    for (const s of [-1, 1]) {
      eyes.color(R.yellow, 0.86, 1).push().move(s * 0.15, 0.26, 0.76).ellipsoid(0.075, 0.095, 0.05, 6, 4, { flat: true }).pop();
      eyes.color(R.gray, 0.02).push().move(s * 0.135, 0.255, 0.81).box(0.035, 0.09, 0.03).pop();
      eyes.color(R.brown, 0.25).push().move(s * 0.16, 0.36, 0.79).rotZ(s * 0.5).box(0.2, 0.05, 0.07).pop();
    }
    feet.forEach((g) => { g.color(R.steel, 0.3).push().move(0, -0.06, 0).box(0.09, 0.14, 0.09).pop(); g.color(R.bark, 0.55).push().move(0, -0.15, 0.06).box(0.2, 0.09, 0.3).pop(); });
    tongue.color(R.magenta, 0.55).tube([[0, 0.56, 0.05, 0.09], [0, 0.6, 0.3, 0.085], [0, 0.52, 0.5, 0.075], [0, 0.36, 0.56, 0.05]], 6, { flat: true });
    return [node('body', G(), { children: [node('low', low.append(teeth)), node('lid', top.append(up), { pos: hinge, children: [node('face', eyes)] }), node('tongue', tongue)] }),
      node('foot_l', feet[0], { pos: [-0.17, 0.2, 0.05] }), node('foot_r', feet[1], { pos: [0.17, 0.2, 0.05] })];
  },
  rat() {
    const b = G(), head = G(), tail = G(), fur = (s = 0.42) => [R.rock, s];
    b.color(...fur()).push().move(0, 0.24, -0.06).ellipsoid(0.17, 0.17, 0.32, 8, 5, { flat: true }).pop();
    b.color(...fur(0.52)).push().move(0, 0.3, -0.2).ellipsoid(0.15, 0.15, 0.18, 7, 4, { flat: true }).pop();
    head.color(...fur(0.48)).push().rotX(Math.PI / 2 + 0.12).lathe([[0, -0.1], [0.13, -0.05], [0.12, 0.08], [0.045, 0.26], [0, 0.28]], 7, { flat: true }).pop();
    head.color(R.magenta, 0.7).push().move(0, -0.03, 0.28).box(0.05, 0.045, 0.04).pop();
    for (const s of [-1, 1]) {
      head.color(R.skin, 0.52).push().move(s * 0.11, 0.13, -0.03).rotY(s * 0.4).rotX(-0.2).lathe([[0, -0.02], [0.075, 0], [0, 0.02]], 7, { flat: true }).pop();
      head.color(...fur(0.6)).push().move(s * 0.1, 0.13, -0.02).box(0.09, 0.13, 0.03).pop();
      head.color(R.red, 0.62, 1).push().move(s * 0.075, 0.055, 0.1).box(0.045, 0.045, 0.05).pop();
      head.color(R.cream, 0.85).push().move(s * 0.018, -0.085, 0.24).box(0.026, 0.07, 0.02).pop();
    }
    tail.color(R.skin, 0.45).tube([[0, 0, 0, 0.035], [0.05, -0.05, -0.18, 0.028], [-0.04, -0.08, -0.36, 0.02], [0.06, -0.04, -0.52, 0.01]], 5, { flat: true });
    const leg = () => G().color(R.skin, 0.42).push().move(0, -0.07, 0.02).box(0.05, 0.15, 0.06).pop().push().move(0, -0.14, 0.05).box(0.07, 0.03, 0.12).pop();
    return [node('body', b, { children: [node('head', head, { pos: [0, 0.27, 0.27] }), node('tail', tail, { pos: [0, 0.25, -0.36] })] }),
      ...[['leg_fl', -0.11, 0.12], ['leg_fr', 0.11, 0.12], ['leg_bl', -0.12, -0.2], ['leg_br', 0.12, -0.2]].map(([n, x, z]) => node(n, leg(), { pos: [x, 0.155, z] }))];
  },
  chest() {
    const b = G(), lid = G(), w = 1.05, d = 0.66;
    b.color(R.brown, 0.42).push().move(0, 0.25, 0).box(w, 0.5, d, { shades: { Z: 1.05, y: 0.5 } }).pop();
    for (const x of [-0.47, 0, 0.47]) b.color(R.yellow, 0.42).push().move(x, 0.25, 0).box(0.09, 0.52, d + 0.05).pop();
    b.color(R.teal, 0.8, 1).push().move(0, 0.505, 0).box(w - 0.16, 0.01, d - 0.12, { faces: 'Y' }).pop();
    lid.push().move(0, 0, d / 2);
    const arc = (ww, r) => { for (let i = 0; i < 5; i++) { const a = -Math.PI / 2 + i / 5 * Math.PI, c = a + Math.PI / 5, p = (t, x) => [x, Math.cos(t) * r * 0.72, Math.sin(t) * r]; lid.poly([p(c, -ww), p(c, ww), p(a, ww), p(a, -ww)], null, 0.8 + 0.12 * i); } for (const s of [-1, 1]) { const pts = []; for (let i = 0; i <= 5; i++) { const a = -Math.PI / 2 + i / 5 * Math.PI; pts.push([s * ww, Math.cos(a) * r * 0.72, Math.sin(a) * r]); } lid.poly(s > 0 ? pts : pts.reverse(), null, 0.8); } };
    lid.color(R.brown, 0.46); arc(w / 2, d / 2);
    for (const x of [-0.47, 0, 0.47]) { lid.push().move(x, 0, 0).color(R.yellow, 0.46); arc(0.045, d / 2 + 0.03); lid.pop(); }
    lid.color(R.yellow, 0.7).push().move(0, 0, d / 2 + 0.03).box(0.17, 0.2, 0.06).pop();
    lid.color(R.gray, 0.05).push().move(0, -0.01, d / 2 + 0.065).box(0.04, 0.09, 0.02).pop();
    lid.pop();
    return [node('box', b), node('lid', lid, { pos: [0, 0.5, -d / 2] })];
  },
  torch() {
    const g = G(), f = G();
    g.color(R.steel, 0.4).push().move(0, 1.5, -1.2).box(0.18, 0.3, 0.08).pop();
    g.push().move(0, 1.42, -1.17).rotX(0.45);
    g.color(R.brown, 0.4).lathe([[0, 0], [0.045, 0], [0.065, 0.42], [0, 0.42]], 6, { flat: true });
    g.color(R.steel, 0.5).push().move(0, 0.38, 0).lathe([[0.05, 0], [0.11, 0.05], [0.12, 0.14], [0.08, 0.13], [0, 0.1]], 6, { flat: true }).pop();
    g.pop();
    f.color(R.orange, 0.8, 1).lathe([[0, -0.03], [0.09, 0.04, 0.85], [0.1, 0.12], [0.05, 0.27, 1.1], [0, 0.42, 0.9]], 6, { flat: true });
    f.color(R.yellow, 0.98, 1).push().move(0, 0, 0.05).lathe([[0, 0], [0.05, 0.05], [0.055, 0.11], [0, 0.24]], 5, { flat: true }).pop();
    return [node('stick', g), node('flame', f, { pos: [0, 1.87, -0.97] })];
  },
  sign() {
    const g = G();
    g.color(R.brown, 0.35).push().move(0, 0.55, -0.05).box(0.12, 1.1, 0.1).pop();
    g.push().move(0, 1.0, 0.02).rotZ(0.04);
    g.color(R.brown, 0.55).box(1.0, 0.56, 0.08);
    g.color(R.brown, 0.4).push().move(0, 0.0, 0.045).box(0.98, 0.03, 0.01).pop();
    for (const [y, a, b] of [[0.17, -0.36, 0.3], [0.08, -0.36, 0.1], [-0.1, -0.36, 0.34], [-0.19, -0.36, -0.02]]) g.color(R.gray, 0.08).push().move((a + b) / 2, y, 0.046).box(b - a, 0.035, 0.012).pop();
    for (const [x, y] of [[-0.44, 0.22], [0.44, 0.22], [-0.44, -0.22], [0.44, -0.22]]) g.color(R.steel, 0.7).push().move(x, y, 0.05).box(0.05, 0.05, 0.03).pop();
    g.pop();
    return [node('sign', g)];
  },
  door() {
    const g = G(), w = 2.5, h = 2.5;
    g.tex('door_wood').box(w - 0.3, h - 0.1, 0.14, { fit: true });
    g.color(R.rock, 0.5);
    for (const s of [-1, 1]) g.push().move(s * (w / 2 - 0.09), h / 2 - h / 2, 0).box(0.18, h, 0.34).pop();
    g.push().move(0, h / 2 - 0.07, 0).box(w, 0.14, 0.34).pop();
    return [node('door', g)];
  },
  gate() {
    const g = G(), h = 2.45;
    for (let i = 0; i < 7; i++) {
      const x = (i - 3) * 0.34;
      g.color(R.steel, i % 2 ? 0.5 : 0.56).push().move(x, 0, 0).box(0.09, h, 0.09).pop();
      g.color(R.steel, 0.7).push().move(x, -h / 2 + 0.02, 0).rotX(Math.PI).lathe([[0.07, 0], [0, 0.12]], 4, { flat: true }).pop();
    }
    for (const y of [-0.75, 0.1, 0.95]) g.color(R.steel, 0.36).push().move(0, y, 0).box(2.4, 0.12, 0.13).pop();
    return [node('gate', g)];
  },
  lever() {
    const g = G(), l = G();
    g.color(R.steel, 0.4).push().move(0, 1.1, -1.2).box(0.46, 0.7, 0.1).pop();
    g.color(R.gray, 0.06).push().move(0, 1.1, -1.14).box(0.1, 0.5, 0.02).pop();
    l.color(R.steel, 0.6).push().move(0, 0.2, 0.05).box(0.07, 0.42, 0.07).pop();
    l.color(R.red, 0.62).push().move(0, 0.44, 0.05).ellipsoid(0.09, 0.09, 0.09, 7, 5, { flat: true }).pop();
    return [node('plate', g), node('arm', l, { pos: [0, 1.1, -1.12] })];
  },
  /** A well with steps going down into it. The lower steps are drawn, not dug. */
  stairs() {
    const g = G(), w = 1.9, y = 0.34;
    for (const [x, z, a, b] of [[0, -w / 2, w + 0.3, 0.3], [-w / 2, 0, 0.3, w], [w / 2, 0, 0.3, w]]) g.tex('wall_blocks').push().move(x, y / 2, z).box(a, y, b).pop();
    for (let i = 0; i < 6; i++) g.color(R.rock, 0.62 - i * 0.1).push().move(0, 0.03 - i * 0.004, w / 2 - 0.14 - i * 0.27).box(w - 0.3 - i * 0.12, 0.05, 0.25, { shades: { Z: 0.35 } }).pop();
    g.color(R.blue, 0.02).push().move(0, 0.006, 0).box(w - 0.2, 0.01, w, { faces: 'Y' }).pop();
    g.color(R.sky, 0.55, 1).push().move(0, 0.04, -w / 2 + 0.24).box(0.9, 0.05, 0.12).pop();
    return [node('stairs', g)];
  },
  pad() {
    const g = G(), ring = G();
    g.color(R.rock, 0.4).lathe([[0.95, 0], [0.9, 0.07, 1.2], [0.72, 0.08], [0.7, 0.04, 0.6], [0, 0.04, 0.5]], 12, { flat: true });
    for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; ring.color(i % 2 ? R.magenta : R.violet, 0.78, 1).push().rotY(a).move(0, 0.055, 0.52).box(0.24, 0.02, 0.1).pop(); }
    ring.color(R.violet, 0.9, 1).push().move(0, 0.055, 0).rotY(0.78).box(0.24, 0.02, 0.24).pop();
    return [node('stone', g), node('ring', ring)];
  },
  web() {
    const g = G();
    g.tex('web').push().move(0, 1.25, 0); // the picture is a quarter of a web, with its middle in the top left corner
    for (const x of [-1, 1]) for (const y of [-1, 1]) {
      const p = [[0, 0], [x * 1.27, 0], [x * 1.27, y * 1.27], [0, y * 1.27]].map(([a, b]) => [a, b, 0.1 - 0.06 * Math.abs(a)]), t = [[0, 1], [1, 1], [1, 0], [0, 0]], o = x * y > 0;
      g.poly(o ? p : [...p].reverse(), o ? t : [...t].reverse());
    }
    g.pop();
    return [node('web', g)];
  },
  /** One tile of wall that has seen better days. */
  rubble() { return [node('rubble', G().tex('wall_crumbling').push().move(0, 1.25, 0).box(2.5, 2.5, 2.5, { fit: true, faces: 'xXzZ' }).pop())]; },
  /** ...and one that gives nothing away. */
  hollow() { return [node('hollow', G().tex('wall_blocks').push().move(0, 1.25, 0).box(2.5, 2.5, 2.5, { fit: true, faces: 'xXzZ' }).pop())]; },
  whip() {
    const g = G();
    g.push().rotX(-0.2);
    g.color(R.brown, 0.42).lathe([[0, -0.16], [0.028, -0.15], [0.022, -0.02], [0.026, 0.1], [0, 0.11]], 7, { flat: true });
    for (const y of [-0.15, 0.09]) g.color(R.yellow, 0.6).push().move(0, y, 0).lathe([[0, -0.02], [0.036, -0.015], [0.036, 0.015], [0, 0.02]], 7, { flat: true }).pop();
    g.pop();
    // the hand: a leather glove
    g.color(R.red, 0.4).push().move(0.005, -0.04, 0.0).box(0.09, 0.11, 0.1).pop();
    for (let i = 0; i < 4; i++) g.color(R.red, 0.48 - i * 0.02).push().move(-0.035, 0.012 - i * 0.028, -0.045).box(0.055, 0.025, 0.05).pop();
    g.color(R.red, 0.52).push().move(0.03, 0.03, -0.035).rotZ(0.5).box(0.03, 0.07, 0.035).pop();
    g.color(R.brown, 0.3).push().move(0.02, -0.07, 0.11).rotX(0.35).box(0.1, 0.1, 0.17).pop();
    g.color(R.sand, 0.5).push().move(0.03, -0.14, 0.25).rotX(0.45).box(0.12, 0.12, 0.2).pop();
    return [node('hand', g)];
  },
};
