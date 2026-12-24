// Writes 3D models as .glb files. Plain colours all come from one small picture,
// models/colors.png, so a whole model is usually drawn in one go; textured parts
// use the PNG files in game/addons/640k/pictures.
import fs from 'node:fs';
import { RAMP_COUNT } from './palette.js';

/** nodes: [{ name, geo?, pos?, rot? (quaternion), scale?, children? }] */
export function writeGlb(file, nodes) {
  const bin = [], views = [], accessors = [], meshes = [], outNodes = [], mats = [], images = [], textures = [];
  let off = 0;
  const texture = (uri) => { let i = images.findIndex((m) => m.uri === uri); if (i < 0) { images.push({ uri, name: uri.replace(/.*\/|\.png/g, '') }); textures.push({ source: images.length - 1, sampler: 0 }); i = images.length - 1; } return { index: i }; };
  const material = (name) => {
    let i = mats.findIndex((m) => m.name === name); if (i >= 0) return i;
    const m = { name, pbrMetallicRoughness: { metallicFactor: 0, roughnessFactor: 1 } };
    if (name === 'glow') { m.pbrMetallicRoughness.baseColorFactor = [0, 0, 0, 1]; m.emissiveFactor = [1, 1, 1]; m.emissiveTexture = texture('colors.png'); }
    else m.pbrMetallicRoughness.baseColorTexture = texture(name === 'paint' ? 'colors.png' : `../addons/640k/pictures/${name}.png`);
    if (name === 'web') { m.alphaMode = 'MASK'; m.alphaCutoff = 0.5; m.doubleSided = true; }
    mats.push(m); return mats.length - 1;
  };
  const put = (typed, target) => {
    const b = Buffer.from(typed.buffer, typed.byteOffset, typed.byteLength);
    views.push({ buffer: 0, byteOffset: off, byteLength: b.length, target }); bin.push(b); off += b.length;
    const pad = (4 - (off % 4)) % 4; if (pad) { bin.push(Buffer.alloc(pad)); off += pad; }
    return views.length - 1;
  };
  const acc = (typed, type, comp, count, extra = {}, target = 34962) => { accessors.push({ bufferView: put(typed, target), componentType: comp, count, type, ...extra }); return accessors.length - 1; };
  const kind = (geo, v) => geo.a[v * 4] ?? (geo.a[v * 4 + 3] > 0.5 ? 'glow' : 'paint');
  const addMesh = (name, geo) => {
    const parts = new Map();
    for (let i = 0; i < geo.idx.length; i += 3) { const k = kind(geo, geo.idx[i]); if (!parts.has(k)) parts.set(k, []); parts.get(k).push(geo.idx[i], geo.idx[i + 1], geo.idx[i + 2]); }
    const primitives = [];
    for (const [k, tris] of parts) {
      const at = new Map(), pos = [], nrm = [], uv = [], idx = tris.map((v) => {
        if (!at.has(v)) {
          at.set(v, at.size);
          for (let j = 0; j < 3; j++) { pos.push(geo.pos[v * 3 + j]); nrm.push(geo.nrm[v * 3 + j]); }
          if (k === 'paint' || k === 'glow') uv.push((Math.min(1, Math.max(0, geo.a[v * 4 + 2])) * 63 + 0.5) / 64, (geo.a[v * 4 + 1] + 0.5) / RAMP_COUNT);
          else uv.push(geo.uv[v * 2], 1 - geo.uv[v * 2 + 1]);
        }
        return at.get(v);
      });
      const n = at.size, min = [1e9, 1e9, 1e9], max = [-1e9, -1e9, -1e9];
      pos.forEach((v, i) => { v = Math.fround(v); min[i % 3] = Math.min(min[i % 3], v); max[i % 3] = Math.max(max[i % 3], v); });
      const attributes = { POSITION: acc(new Float32Array(pos), 'VEC3', 5126, n, { min, max }), NORMAL: acc(new Float32Array(nrm), 'VEC3', 5126, n), TEXCOORD_0: acc(new Float32Array(uv), 'VEC2', 5126, n) };
      const big = n > 65535;
      primitives.push({ attributes, indices: acc(big ? new Uint32Array(idx) : new Uint16Array(idx), 'SCALAR', big ? 5125 : 5123, idx.length, {}, 34963), material: material(k) });
    }
    meshes.push({ name, primitives }); return meshes.length - 1;
  };
  const addNode = (n) => {
    const o = { name: n.name }; if (n.geo && !n.geo.empty) o.mesh = addMesh(n.name, n.geo);
    if (n.pos) o.translation = n.pos; if (n.rot) o.rotation = n.rot; if (n.scale) o.scale = n.scale;
    outNodes.push(o); const i = outNodes.length - 1; if (n.children?.length) o.children = n.children.map(addNode); return i;
  };
  const roots = nodes.map(addNode);
  const json = { asset: { version: '2.0', generator: '640K Engine' }, scene: 0, scenes: [{ nodes: roots }], nodes: outNodes, meshes, accessors, bufferViews: views, buffers: [{ byteLength: off }], materials: mats, images, textures, samplers: [{ magFilter: 9728, minFilter: 9984 }] };
  let j = Buffer.from(JSON.stringify(json)); if (j.length % 4) j = Buffer.concat([j, Buffer.alloc(4 - (j.length % 4), 0x20)]);
  const body = Buffer.concat(bin), head = Buffer.alloc(12), h1 = Buffer.alloc(8), h2 = Buffer.alloc(8);
  head.write('glTF'); head.writeUInt32LE(2, 4); head.writeUInt32LE(28 + j.length + body.length, 8);
  h1.writeUInt32LE(j.length); h1.write('JSON', 4); h2.writeUInt32LE(body.length); h2.write('BIN\0', 4);
  fs.writeFileSync(file, Buffer.concat([head, h1, j, h2, body]));
  return accessors.filter((a) => a.type === 'SCALAR').reduce((a, b) => a + b.count / 3, 0);
}
