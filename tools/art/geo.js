// Builds 3D shapes in code: boxes, turned and bent things, limbs. models.js uses
// it, glb.js writes the result as a file that Godot, Blender and the rest read.
//
//   g.color(R.red, 0.6)        plain colour: a ramp from palette.js and a shade
//   g.color(R.red, 0.6, 1)     ...that glows in the dark
//   g.tex('crate')             a picture from game/addons/640k/pictures instead
//   g.push().move(0, 1, 0).rotY(0.5).box(1, 1, 1).pop()
import * as THREE from 'three';
import { R } from './palette.js';
import { TAU, clamp } from './math.js';

const _v = new THREE.Vector3(), _n = new THREE.Vector3(), _m3 = new THREE.Matrix3();

export class Geo {
  constructor() {
    this.pos = []; this.nrm = []; this.uv = []; this.a = []; this.idx = [];
    this.m = new THREE.Matrix4(); this.stack = [];
    this.st = { layer: null, ramp: R.gray, shade: 0.6, glow: 0 };
    this.stStack = [];
  }
  // ---- style and transform state ----
  style(s) { Object.assign(this.st, s); return this; }
  /** Plain colour: drops any texture. */
  color(ramp, shade = 0.6, glow = 0) { return this.style({ layer: null, ramp, shade, glow }); }
  tex(layer) { return this.style({ layer, glow: 0 }); }
  push() { this.stack.push(this.m.clone()); this.stStack.push({ ...this.st }); return this; }
  pop() { this.m = this.stack.pop(); this.st = this.stStack.pop(); return this; }
  move(x, y, z) { this.m.multiply(new THREE.Matrix4().makeTranslation(x, y, z)); return this; }
  rotX(a) { this.m.multiply(new THREE.Matrix4().makeRotationX(a)); return this; }
  rotY(a) { this.m.multiply(new THREE.Matrix4().makeRotationY(a)); return this; }
  rotZ(a) { this.m.multiply(new THREE.Matrix4().makeRotationZ(a)); return this; }
  scale(x, y = x, z = x) { this.m.multiply(new THREE.Matrix4().makeScale(x, y, z)); return this; }
  /** Aim local +Y along a direction. */
  aimY(dx, dy, dz) {
    const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), new THREE.Vector3(dx, dy, dz).normalize());
    this.m.multiply(new THREE.Matrix4().makeRotationFromQuaternion(q)); return this;
  }

  vert(x, y, z, nx, ny, nz, u, v, shadeMul = 1, over = null) {
    _v.set(x, y, z).applyMatrix4(this.m);
    _n.set(nx, ny, nz).applyMatrix3(_m3.getNormalMatrix(this.m)).normalize();
    this.pos.push(_v.x, _v.y, _v.z); this.nrm.push(_n.x, _n.y, _n.z); this.uv.push(u, v);
    const s = this.st;
    this.a.push(over?.layer ?? s.layer, over?.ramp ?? s.ramp, clamp((over?.shade ?? s.shade) * shadeMul, 0, 2), over?.glow ?? s.glow);
    return this.pos.length / 3 - 1;
  }
  tri(a, b, c) { this.idx.push(a, b, c); }

  /** Flat polygon from 3D points, counter-clockwise from outside. */
  poly(pts, uvs = null, shadeMul = 1) {
    const [a, b, c] = pts;
    const ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2], vx = c[0] - a[0], vy = c[1] - a[1], vz = c[2] - a[2];
    let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
    const l = Math.hypot(nx, ny, nz) || 1; nx /= l; ny /= l; nz /= l;
    const base = pts.map((p, i) => {
      const t = uvs ? uvs[i] : Math.abs(ny) > 0.6 ? [p[0] / 4, p[2] / 4] : Math.abs(nx) > Math.abs(nz) ? [p[2] / 4, p[1] / 4] : [p[0] / 4, p[1] / 4];
      return this.vert(p[0], p[1], p[2], nx, ny, nz, t[0], t[1], Array.isArray(shadeMul) ? shadeMul[i] : shadeMul);
    });
    for (let i = 1; i < base.length - 1; i++) this.tri(base[0], base[i], base[i + 1]);
    return this;
  }

  /** Box centred on the origin. `fit` maps each face 0..1. */
  box(w, h, d, { fit = false, faces = 'xXyYzZ', shades = null } = {}) {
    const x = w / 2, y = h / 2, z = d / 2;
    const F = {
      X: [[x, -y, z], [x, -y, -z], [x, y, -z], [x, y, z]], x: [[-x, -y, -z], [-x, -y, z], [-x, y, z], [-x, y, -z]],
      Y: [[-x, y, z], [x, y, z], [x, y, -z], [-x, y, -z]], y: [[-x, -y, -z], [x, -y, -z], [x, -y, z], [-x, -y, z]],
      Z: [[-x, -y, z], [x, -y, z], [x, y, z], [-x, y, z]], z: [[x, -y, -z], [-x, -y, -z], [-x, y, -z], [x, y, -z]],
    };
    const S = { X: [d, h], x: [d, h], Y: [w, d], y: [w, d], Z: [w, h], z: [w, h] };
    for (const f of faces) {
      const [a, b] = fit ? [1, 1] : [S[f][0] / 4, S[f][1] / 4];
      this.poly(F[f], [[0, 0], [a, 0], [a, b], [0, b]], shades?.[f] ?? 1);
    }
    return this;
  }

  /**
   * Curved surface from fn(u, v) -> {p:[x,y,z], uv:[u,v], s?:shade, over?}.
   * u and v run 0..1. Normals come from neighbouring points; `flat` facets it.
   */
  grid(nu, nv, fn, { closeU = false, flat = false, flip = false, skip = null } = {}) {
    const P = [];
    for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) P.push(fn(i / nu, j / nv, i, j));
    const at = (i, j) => {
      if (closeU) i = ((i % nu) + nu) % nu; else i = clamp(i, 0, nu);
      return P[clamp(j, 0, nv) * (nu + 1) + i].p;
    };
    const fl = flip ? -1 : 1;
    if (flat) {
      for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) {
        if (skip?.(i, j)) continue;
        const q = [P[j * (nu + 1) + i], P[j * (nu + 1) + i + 1], P[(j + 1) * (nu + 1) + i + 1], P[(j + 1) * (nu + 1) + i]];
        const o = flip ? [q[3], q[2], q[1], q[0]] : q;
        this.poly(o.map((k) => k.p), o.map((k) => k.uv), o.map((k) => k.s ?? 1));
      }
      return this;
    }
    const ids = [];
    for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) {
      const c = P[j * (nu + 1) + i];
      const a = at(i - 1, j), b = at(i + 1, j), d = at(i, j - 1), e = at(i, j + 1);
      const ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2], vx = e[0] - d[0], vy = e[1] - d[1], vz = e[2] - d[2];
      let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
      let l = Math.hypot(nx, ny, nz);
      if (l < 1e-7) { // pole of a dome: use the neighbouring ring's direction
        const f = c.n ?? [0, j === 0 ? -1 : 1, 0]; nx = f[0] * fl; ny = f[1] * fl; nz = f[2] * fl; l = Math.hypot(nx, ny, nz) || 1;
      }
      ids.push(this.vert(c.p[0], c.p[1], c.p[2], nx / l * fl, ny / l * fl, nz / l * fl, c.uv[0], c.uv[1], c.s ?? 1, c.over));
    }
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) {
      if (skip?.(i, j)) continue;
      const a = ids[j * (nu + 1) + i], b = a + 1, c = a + nu + 1, d = c + 1;
      if (flip) { this.tri(a, c, d); this.tri(a, d, b); } else { this.tri(a, b, d); this.tri(a, d, c); }
    }
    return this;
  }

  /**
   * Spin a profile [[radius, y, shade?], ...] around the Y axis, listed bottom to
   * top for an outward surface. warp(angle, v, r, y) -> [r, y] roughens it.
   */
  lathe(profile, segs = 12, { uv = 'cyl', uScale = null, vScale = 0.25, a0 = 0, a1 = TAU, warp = null, flat = false, flip = false, skip = null, uvRadius = 1 } = {}) {
    const len = [0];
    for (let i = 1; i < profile.length; i++) len.push(len[i - 1] + Math.hypot(profile[i][0] - profile[i - 1][0], profile[i][1] - profile[i - 1][1]));
    const maxR = Math.max(...profile.map((p) => p[0]));
    const us = uScale ?? Math.max(1, Math.round((TAU * maxR) / 4)) * ((a1 - a0) / TAU);
    const full = Math.abs(a1 - a0 - TAU) < 1e-6;
    return this.grid(segs, profile.length - 1, (u, v, i, j) => {
      const a = a0 + (a1 - a0) * u;
      let [r, y, s] = profile[j];
      if (warp) [r, y] = warp(full && i === segs ? a0 : a, v, r, y);
      // Going round clockwise seen from above keeps faces pointing outward.
      const x = Math.sin(a) * r, z = Math.cos(a) * r;
      const t = uv === 'planar' ? [x / 4 + 0.13, z / 4 + 0.37] : uv === 'fit' ? [x / (2 * uvRadius) + 0.5, z / (2 * uvRadius) + 0.5] : [u * us, len[j] * vScale];
      return { p: [x, y, z], uv: t, s: s ?? 1 };
    }, { closeU: full, flat, flip, skip });
  }

  ellipsoid(rx, ry = rx, rz = rx, segs = 10, rings = 6, { v0 = 0, v1 = 1, flat = false, warp = null } = {}) {
    return this.grid(segs, rings, (u, v) => {
      const a = u * TAU, b = (v0 + (v1 - v0) * v) * Math.PI - Math.PI / 2;
      let x = Math.sin(a) * Math.cos(b), y = Math.sin(b), z = Math.cos(a) * Math.cos(b);
      if (warp) [x, y, z] = warp(x, y, z);
      return { p: [x * rx, y * ry, z * rz], uv: [u * 2, v] };
    }, { closeU: true, flat });
  }

  /** Tapered limb between two points with round ends. */
  limb(a, b, r0, r1, segs = 8) {
    const d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], len = Math.hypot(...d);
    this.push().move(...a).aimY(...d);
    const pr = [[0, -r0], [r0 * 0.7, -r0 * 0.7], [r0, 0], [r1, len], [r1 * 0.7, len + r1 * 0.7], [0, len + r1]];
    this.lathe(pr, segs, { uScale: 1 });
    return this.pop();
  }

  /** Tube along a path of [x,y,z,r]. */
  tube(path, segs = 8, { uScale = 1, vScale = 0.25, flat = false, caps = true, warp = null } = {}) {
    const n = path.length;
    let up = new THREE.Vector3(0, 1, 0);
    const frames = [], len = [0];
    for (let i = 0; i < n; i++) {
      const a = path[Math.max(0, i - 1)], b = path[Math.min(n - 1, i + 1)];
      const t = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]).normalize();
      if (i === 0 && Math.abs(t.y) > 0.9) up.set(0, 0, 1);
      const s = new THREE.Vector3().crossVectors(up, t).normalize();
      up = new THREE.Vector3().crossVectors(t, s).normalize();
      frames.push([s, up.clone()]);
      if (i) len.push(len[i - 1] + Math.hypot(path[i][0] - path[i - 1][0], path[i][1] - path[i - 1][1], path[i][2] - path[i - 1][2]));
    }
    this.grid(segs, n - 1, (u, v, i, j) => {
      const a = u * TAU, [s, q] = frames[j], p = path[j];
      const r = warp ? warp(a, j, p[3]) : p[3];
      const c = Math.cos(a) * r, d = Math.sin(a) * r;
      return { p: [p[0] + s.x * c + q.x * d, p[1] + s.y * c + q.y * d, p[2] + s.z * c + q.z * d], uv: [u * uScale, len[j] * vScale] };
    }, { closeU: true, flat });
    if (caps) for (const e of [0, n - 1]) {
      const [s, q] = frames[e], p = path[e];
      if (p[3] < 0.02) continue;
      const pts = [];
      for (let i = 0; i < segs; i++) { const a = (e ? i : -i) / segs * TAU; const c = Math.cos(a) * p[3], d = Math.sin(a) * p[3]; pts.push([p[0] + s.x * c + q.x * d, p[1] + s.y * c + q.y * d, p[2] + s.z * c + q.z * d]); }
      this.poly(pts);
    }
    return this;
  }

  /** Upright prism from a 2D outline [[x,z],...] with optional overhanging lip. */
  prism(outline, y0, y1, { top = null, side = null, bottom = false } = {}) {
    const shape = outline.map(([x, z]) => new THREE.Vector2(x, z));
    if (THREE.ShapeUtils.isClockWise(shape)) shape.reverse();
    const tris = THREE.ShapeUtils.triangulateShape(shape, []);
    this.push(); if (top) this.style(top);
    const t = shape.map((p) => this.vert(p.x, y1, p.y, 0, 1, 0, p.x / 4, p.y / 4));
    for (const [a, b, c] of tris) this.tri(t[c], t[b], t[a]);
    this.pop();
    if (bottom) { const t2 = shape.map((p) => this.vert(p.x, y0, p.y, 0, -1, 0, p.x / 4, p.y / 4)); for (const [a, b, c] of tris) this.tri(t2[a], t2[b], t2[c]); }
    this.push(); if (side) this.style(side);
    let run = 0;
    for (let i = 0; i < shape.length; i++) {
      const p = shape[i], q = shape[(i + 1) % shape.length], l = p.distanceTo(q);
      this.poly([[q.x, y0, q.y], [p.x, y0, p.y], [p.x, y1, p.y], [q.x, y1, q.y]], [[(run + l) / 4, y0 / 4], [run / 4, y0 / 4], [run / 4, y1 / 4], [(run + l) / 4, y1 / 4]]);
      run += l;
    }
    return this.pop();
  }

  /** Upright crossed cards for plants. */
  cards(w, h, n = 2, { u0 = 0, u1 = 1, v0 = 0, v1 = 1 } = {}) {
    for (let k = 0; k < n; k++) {
      const a = (k / n) * Math.PI, c = Math.cos(a) * w / 2, s = Math.sin(a) * w / 2;
      const i = this.vert(-c, 0, -s, 0, 1, 0, u0, v0), j = this.vert(c, 0, s, 0, 1, 0, u1, v0);
      const m = this.vert(c, h, s, 0, 1, 0, u1, v1), l = this.vert(-c, h, -s, 0, 1, 0, u0, v1);
      this.tri(i, j, m); this.tri(i, m, l);
    }
    return this;
  }

  get empty() { return this.idx.length === 0; }
  append(g) {
    const o = this.pos.length / 3;
    const cat = (a, b) => { for (let i = 0; i < b.length; i++) a.push(b[i]); };
    cat(this.pos, g.pos); cat(this.nrm, g.nrm); cat(this.uv, g.uv); cat(this.a, g.a);
    for (let i = 0; i < g.idx.length; i++) this.idx.push(g.idx[i] + o);
    return this;
  }
}

