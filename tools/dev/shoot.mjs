// Pictures of the running game, saved in .shots/ (not kept in git).
//
//   npm run shoot -- [--size 1280x960] "title; wait 2; shot title; press enter; shot menu"
//
// Orders, with a semicolon between them:
//   boot | title | play res://levels/x.tscn [place]   where to begin
//   wait 1.5         press enter         hold w 0.8         tap 300 200
//   place 1 0 -4 90  give key 2          set video 2        shot name
import { importAll, run } from './godot.mjs';

const a = process.argv.slice(2), opt = (k, d) => { const i = a.indexOf('--' + k); return i < 0 ? d : a.splice(i, 2)[1]; };
const size = opt('size', '640x480'), limit = Number(opt('limit', 100)), fresh = a.includes('--import');
if (!a.length) { console.log('See the top of tools/dev/shoot.mjs for what to type.'); process.exit(2); }
if (fresh) { a.splice(a.indexOf('--import'), 1); console.log((await importAll()).slice(0, 20).join('\n')); }
const { lines, code } = await run(['res://tests/drive.tscn', '--', `size ${size.replace('x', ' ')};`, ...a], { screen: true, size, limit });
console.log(lines.map((l) => l.slice(0, 200)).join('\n'));
process.exit(code ?? 1);
