// npm test [-- name ...]
// Robots try out the engine and play the sample game, without a window and much faster than life.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { importAll, pool, root, run } from './godot.mjs';

const T = (name, scene, ...args) => ({ name, go: () => run(['--fixed-fps', '60', `res://tests/${scene}.tscn`, ...(args.length ? ['--', ...args] : [])], { limit: 100, stop: /Failed to load script/ }) });
const jobs = [
  T('engine 1', 'all', 'start', 'menus', 'walk', 'things', 'pause', 'words'),
  T('engine 2', 'all', 'saving', 'levels', 'touch', 'text_map', 'flat_game', 'window', 'front_layers', 'sounds', 'names'),
  T('engine 3', 'all', 'colors'),
  ...['shortest_way', 'everything', 'beasts', 'above', 'monkey'].map((n) => T('sample ' + n.replace('_', ' '), 'sample', n)),
  { name: 'new game', go: freshGame },
];

/** Make a new game with the tool the editor uses, then start what came out. */
async function freshGame() {
  const dir = path.join(fs.mkdtempSync(path.join(os.tmpdir(), '640k-')), 'game');
  const a = await run(['res://tests/all.tscn', '--', 'new_game'], { env: { K640_NEW_GAME: dir } });
  if (a.code) return a;
  const b = await run(['--import'], { game: dir, limit: 240 });
  const c = await run(['--quit-after', '300'], { game: dir }), d = await run(['--quit-after', '120', 'res://levels/first.tscn'], { game: dir });
  fs.rmSync(path.dirname(dir), { recursive: true, force: true });
  const lines = [...b.lines, ...c.lines, ...d.lines];
  return { code: b.code || c.code || d.code, secs: a.secs + b.secs + c.secs + d.secs, lines: [...lines, 'RESULT PASS'] };
}

const want = process.argv.slice(2), todo = want.length ? jobs.filter((j) => want.some((w) => j.name.startsWith(w))) : jobs;
if (!todo.length) { console.error('No such test. There are: ' + jobs.map((j) => j.name).join(', ')); process.exit(2); }

const wrong = await importAll();
if (wrong.length) { console.log(wrong.slice(0, 12).join('\n')); process.exit(1); }
let bad = 0; const t0 = Date.now();
await pool(todo, Math.max(1, Math.min(6, os.cpus().length)), async (job) => {
  const { lines, secs, code } = await job.go();
  const fails = lines.filter((l) => /FAIL|SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR/.test(l)), ok = code === 0 && !fails.length && lines.some((l) => /RESULT PASS/.test(l));
  if (!ok) bad++;
  console.log((ok ? 'ok' : 'FAILED').padEnd(8), job.name.padEnd(16), `${secs.toFixed(0)} s`.padEnd(6), (lines.join(' ').match(/RESULT \w+: (.*? checks)/) || ['', ''])[1]);
  for (const l of lines) if (/^  \S/.test(l) && !/^  at/.test(l)) console.log('        ' + l.trim());
  if (!ok) console.log((fails.length ? fails : lines.slice(-6)).slice(0, 12).map((l) => '      ' + l).join('\n'));
});
console.log(bad ? `${bad} of ${todo.length} FAILED` : `all ${todo.length} fine`, `in ${((Date.now() - t0) / 1000).toFixed(0)} s`);
process.exit(bad ? 1 : 0);
