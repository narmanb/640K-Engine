// Finds Godot and runs it, for the scripts next to this one.
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
export const game = path.join(root, 'game');

/** The engine: $GODOT if it is set, otherwise whatever "godot" or "godot4" is on the path. */
export const godot = (() => {
  for (const g of [process.env.GODOT, 'godot', 'godot4'].filter(Boolean)) {
    const r = spawnSync(g, ['--version'], { encoding: 'utf8' });
    if (r.status === 0 && /^4\./.test(r.stdout.trim())) return g;
  }
  console.error('Godot 4 was not found. Put it on the path as "godot", or set GODOT to the program file.');
  process.exit(2);
})();

const DULL = /^Godot Engine|^OpenGL API|^\s*$|V-Sync|gl_manager|ObjectDB instances leaked|resources still in use|at: (cleanup|clear) \(core/;

/** An error that comes back every frame is only worth reading once. */
const calm = (lines) => { const seen = new Map(); return lines.filter((l) => { const n = (seen.get(l) ?? 0) + 1; seen.set(l, n); return n < 3; }); };

/** Run Godot on the project. Resolves to { code, lines, secs }. */
export function run(args, { screen = false, size = '640x480', limit = 120, cwd = root, env = {}, game: dir = game, stop = null } = {}) {
  const all = ['--path', dir, ...(screen ? ['--audio-driver', 'Dummy', '--resolution', size] : ['--headless']), ...args];
  let cmd = godot, argv = all;
  if (screen && process.platform === 'linux' && !process.env.DISPLAY && !process.env.WAYLAND_DISPLAY) { // a machine with no screen
    cmd = 'xvfb-run'; argv = ['-a', '-s', '-screen 0 1280x960x24', godot, '--rendering-driver', 'opengl3', ...all];
  }
  return new Promise((done) => {
    const t0 = Date.now(), p = spawn(cmd, argv, { cwd, env: { ...process.env, ...env } }); let out = '';
    p.stdout.on('data', (d) => { out += d; }); p.stderr.on('data', (d) => { out += d; if (stop?.test(d)) p.kill('SIGKILL'); });
    const kill = setTimeout(() => { out += `\nFAIL took longer than ${limit} s\n`; p.kill('SIGKILL'); }, limit * 1000);
    p.on('error', (e) => { clearTimeout(kill); done({ code: 1, lines: ['FAIL ' + e.message], secs: 0 }); });
    p.on('close', (code) => { clearTimeout(kill); done({ code, lines: calm(out.split(/\r?\n/).filter((l) => !DULL.test(l))), secs: (Date.now() - t0) / 1000 }); });
  });
}

/** Run jobs a few at a time. */
export async function pool(jobs, width, work) {
  const left = [...jobs]; await Promise.all(Array.from({ length: Math.min(width, left.length) }, async () => { while (left.length) await work(left.shift()); }));
}

/** Let the editor import what is new; returns any complaints. */
export async function importAll() {
  const { lines } = await run(['--import'], { limit: 240 });
  return lines.filter((l) => /SCRIPT ERROR|Parse Error|SHADER ERROR|^ERROR/.test(l));
}
export const exists = (f) => fs.existsSync(path.join(root, f));
