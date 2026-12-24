// npm run export [-- windows linux android]
// Builds the game with Godot's export presets and packs what a player needs into build/*.zip.
// Needs Godot's export templates (in Godot: Editor, Manage Export Templates). Android also needs a
// JDK and the Android SDK (platform-tools, build-tools;36.1.0, platforms;android-36), set up under Editor Settings, Export, Android.
//
// A phone only installs a new version over an old one if both are signed with the same key. The key
// used is Godot's own test key, made on this computer the first time; to use yours instead, set
// GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import { game, importAll, root, run } from './godot.mjs';

const project = fs.readFileSync(path.join(game, 'project.godot'), 'utf8');
const setting = (k, d) => { const m = project.match(new RegExp(`^config/${k}="(.*)"$`, 'm')); return m ? m[1].replace(/\\(.)/g, '$1') : d; };
const title = setting('name', 'Game'), version = setting('version', '0.1.0');
/** The title as one word, for file names. */
const id = title.normalize('NFD').toLowerCase().replace(/['\u0300-\u036f]/g, '').split(/[^a-z0-9]+/).filter(Boolean).map((w) => w[0].toUpperCase() + w.slice(1)).join('') || 'Game';
const KINDS = {
  windows: { preset: 'Windows', file: `build/windows/${id}.exe`, zip: `build/${id}-${version}-windows.zip`, start: `Unzip everything, then double-click ${id}.exe. Windows may warn about an\nunknown publisher, because the game is not signed: choose "More info", "Run anyway".` },
  linux: { preset: 'Linux', file: `build/linux/${id}.x86_64`, zip: `build/${id}-${version}-linux.zip`, start: `Unzip everything and run ./${id}.x86_64` },
  android: { preset: 'Android', file: `build/${id}-${version}-android.apk` },
};

/** Without a key of one's own, sign with the test key. */
function testKey() {
  if (process.env.GODOT_ANDROID_KEYSTORE_RELEASE_PATH) return;
  const home = os.homedir(), data = { win32: path.join(process.env.APPDATA || home, 'Godot'), darwin: path.join(home, 'Library/Application Support/Godot') }[process.platform] || path.join(process.env.XDG_DATA_HOME || path.join(home, '.local/share'), 'godot');
  Object.assign(process.env, { GODOT_ANDROID_KEYSTORE_RELEASE_PATH: path.join(data, 'keystores/debug.keystore'), GODOT_ANDROID_KEYSTORE_RELEASE_USER: 'androiddebugkey', GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD: 'android' });
}

const readme = (k) => `${title}   ${version}

${k.start}

HOW TO PLAY in the menu shows the controls for the keyboard, a gamepad or a
touch screen, whichever was used last. F11 is full screen, F2 changes the
video card, F12 saves a picture.

Made with the 640K Engine and Godot Engine (godotengine.org), whose licence,
and those of the parts it is made of, are under CREDITS in the menu.
`.replace(/\n/g, '\r\n');

/** A small zip writer: name, contents, and whether it is a program. */
function zip(file, entries) {
  const table = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
  const crc32 = (b) => { let c = 0xffffffff; for (let i = 0; i < b.length; i++) c = table[(c ^ b[i]) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const d = new Date(), time = d.getHours() << 11 | d.getMinutes() << 5 | d.getSeconds() >> 1, date = (d.getFullYear() - 1980) << 9 | (d.getMonth() + 1) << 5 | d.getDate();
  const out = [], index = []; let at = 0;
  for (const { name, data, program } of entries) {
    const n = Buffer.from(name), packed = zlib.deflateRawSync(data, { level: 9 }), crc = crc32(data);
    const h = Buffer.alloc(30); h.writeUInt32LE(0x04034b50, 0); h.writeUInt16LE(20, 4); h.writeUInt16LE(0x800, 6); h.writeUInt16LE(8, 8); h.writeUInt16LE(time, 10); h.writeUInt16LE(date, 12);
    h.writeUInt32LE(crc, 14); h.writeUInt32LE(packed.length, 18); h.writeUInt32LE(data.length, 22); h.writeUInt16LE(n.length, 26);
    const c = Buffer.alloc(46); c.writeUInt32LE(0x02014b50, 0); c.writeUInt16LE(3 << 8 | 20, 4); h.copy(c, 6, 4, 30); c.writeUInt32LE(((0o100000 | (program ? 0o755 : 0o644)) << 16) >>> 0, 38); c.writeUInt32LE(at, 42);
    out.push(h, n, packed); index.push(c, n); at += 30 + n.length + packed.length;
  }
  const size = index.reduce((s, b) => s + b.length, 0), e = Buffer.alloc(22);
  e.writeUInt32LE(0x06054b50, 0); e.writeUInt16LE(entries.length, 8); e.writeUInt16LE(entries.length, 10); e.writeUInt32LE(size, 12); e.writeUInt32LE(at, 16);
  fs.writeFileSync(file, Buffer.concat([...out, ...index, e]));
}

const mb = (f) => (fs.statSync(f).size / 1048576).toFixed(0) + ' MB';
const want = process.argv.slice(2), kinds = want.length ? want : ['windows', 'linux'];
for (const k of kinds) if (!KINDS[k]) { console.error(`There is no "${k}". There are: ${Object.keys(KINDS).join(', ')}.`); process.exit(2); }
const wrong = await importAll();
if (wrong.length) { console.log(wrong.slice(0, 12).join('\n')); process.exit(1); }
let bad = 0;
for (const name of kinds) {
  const k = KINDS[name], file = path.join(root, k.file), t0 = Date.now();
  fs.mkdirSync(path.dirname(file), { recursive: true });
  if (name === 'android') testKey();
  const { lines } = await run(['--export-release', k.preset, file], { limit: 600 });
  const made = fs.existsSync(file) && fs.statSync(file).mtimeMs >= t0 - 1000;
  if (!made) { bad++; console.log(`${name}: FAILED`); console.log(lines.filter((l) => /rror|WARN|equire|issing|nable to|nvalid|not found/.test(l)).slice(0, 8).map((l) => '  ' + l).join('\n')); continue; }
  if (!k.zip) { console.log(`${name}: ${k.file} ${mb(file)}`); continue; }
  const dir = path.dirname(file), parts = fs.readdirSync(dir).filter((f) => f.startsWith(id)); // the program, and its data if that is kept apart
  zip(path.join(root, k.zip), [...parts.map((f) => ({ name: id + '/' + f, data: fs.readFileSync(path.join(dir, f)), program: f === path.basename(file) })), { name: id + '/READ ME.txt', data: Buffer.from(readme(k)) }]);
  console.log(`${name}: ${k.zip} ${mb(path.join(root, k.zip))} (${parts.join(', ')})`);
}
process.exit(bad ? 1 : 0);
