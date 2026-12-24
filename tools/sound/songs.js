// The sample game's music. Each function here returns one finished tune, which
// "npm run sound" writes to game/music/<name of the function>.ogg.
//
// A Song has a speed and a number of bars. Everything is played onto a Tape,
// which loops. How notes are written is explained at the top of score.js, the
// instruments are in instruments.js.
import { Song, changes } from './score.js';
import { Tape, drums as D } from './synth.js';
import { I } from './instruments.js';
import { broken, comp, check } from './patterns.js';

/** Down in the cellars: something is always about to come round the corner. */
export function cellars() {
  const s = new Song(96, 32), tape = () => new Tape(s.seconds, true);
  const A = 'Em | Em | C7 | B7 | Em | Em/D | C7 B7 | Em |', B = 'Am | Am | Em | Em | F#m7b5 | B7 | C7 | B7 |';
  const ch = changes('Em | Em | Em | Em |' + A + B + A + 'Am | Em | C7 | B7 |');
  const low = tape(), soft = tape(), tune = tape(), kit = tape();
  const walk = 'o2 l8 [e4 r e g4 e r]1 | [e4 r e b-4 a r]1 |', b1 = `o2 l8 e4 r e g4 e r | e4 r e b-4 a r | c4 r c g4 e r | <b4 r b >d+4 <b r | > e4 r e g4 e r | d4 r d g4 e r | c4 g4 <b4 >f+4 | e4 r <b >e4 r4 |`;
  s.play(low, I.pickb, walk + walk, 0);
  s.play(low, I.pickb, b1, 4);
  s.play(low, I.pickb, `o2 l8 a4 r a >c4 <a r | a4 r a >e4 c <r | e4 r e g4 e r | e4 r e b4 g r | f+4 r f+ a4 f+ r | <b4 r b >f+4 d+ r | c4 r c g4 e r | <b4 >d+4 f+4 a4 |`, 12);
  s.play(low, I.pickb, b1, 20);
  s.play(low, I.pickb, `o2 l8 a4 r a >c4 <a r | e4 r e g4 e r | c4 r c g4 e r | <b4 >d+4 <b4 a4 |`, 28);
  comp(s, soft, I.pad, ch, '=---------------', 52, { vol: 0.8 });
  broken(s, soft, I.celesta, ch, ['..2...1.', '....3...'], 64, { from: 0, to: 12, vol: 0.45, gate: 2 });
  broken(s, soft, I.vibes, ch, ['0.2.1.3.', '.2.1.3.2'], 60, { from: 12, to: 20, vol: 0.45, gate: 1.6 });
  broken(s, soft, I.celesta, ch, ['..2.3.1.'], 64, { from: 20, vol: 0.45, gate: 2 });
  const a = `l8 o4 e4. f+ g4 b4 | b-4. a g4 e4 | g4. e c4 e4 | d+2. r4 | e4. f+ g4 b4 | >d4. c <b4 g4 | e4 g4 f+4 d+4 | e2. r4 |`;
  s.play(tune, I.bassoon, a, 4, { lead: true, name: 'A', vol: 1 });
  s.play(tune, I.clarinet, `l8 o4 a4. b >c4 e4 | e4. d+ e4 c4 | <b4. a g4 b4 | g2. r4 | a4. >c <a4 f+4 | b4. a f+4 d+4 | e4. g b-4 g4 | f+2 b2 |`, 12, { lead: true, name: 'B', vol: 1 });
  s.play(tune, I.clarinet, a, 20, { lead: true, name: 'A2', vol: 0.95 });
  s.play(tune, I.bassoon, a, 20, { vol: 0.6, up: -12 });
  s.play(tune, I.bell, `l4 o5 r1 | r2 r4 b | r1 | r2 r4 f+ |`, 28, { vol: 0.6 });
  s.beat(kit, D.kick(), ['x.......x.......', 'x.....x.x.......'], 4, 28, { vol: 0.5 });
  s.beat(kit, D.rim(), ['....x.......x...', '....x.......x..o'], 4, 28, { vol: 0.35, pan: 0.3 });
  s.beat(kit, D.shaker(), 'o.o.x.o.o.o.x.o.', 12, 20, { vol: 0.25, pan: -0.4 });
  s.beat(kit, D.drip(1240), ['..........x.....', '................', '...x............', '................'], 0, 32, { vol: 0.16, pan: 0.6 });
  s.beat(kit, D.timp(82.4), ['................', '............x.x.'], 0, 4, { vol: 0.5 });
  check('cellars', s, ch);
  tune.echo(60 / 96 * 0.75, 0.3, 0.24); soft.echo(60 / 96 * 0.75, 0.4, 0.3);
  return low.mix(soft).mix(tune).mix(kit);
}

/** The title: the same place, seen from a safe distance. */
export function title() {
  const s = new Song(126, 16), tape = () => new Tape(s.seconds, true);
  const ch = changes('Em | D | C | B7 | Em | D | C B7 | Em | G | D | Am | Em | C | G | F#m7b5 | B7 |');
  const low = tape(), mid = tape(), tune = tape(), kit = tape();
  comp(s, low, I.slap, ch, ['x..x..x.x..x..x.'], 28, { n: 1, vol: 0.95, gate: 1.6 });
  comp(s, mid, I.organ, ch, ['....X.......X...'], 55, { vol: 0.5, gate: 1.4, pan: 0.2 });
  broken(s, mid, I.clav, ch, ['0121323121013231'], 57, { vol: 0.35, gate: 0.8, pan: -0.3 });
  const a = `l8 o5 e4 <b >e g4. f+ | f+4 d <a >d4. e | e4 c <g >c4 d e | d+4. <b b2 |`;
  s.play(tune, I.lead, a + `>e4 <b >e g4. a | a4 f+ d f+4. g | g4 e4 f+4 d+4 | e2. r4 | b4. a g4 d4 | a4. g f+4 d4 | e4. g >c4 <a4 | b2. r4 | >c4 <g e g4 >c4 | <b4 g d g4 b4 | a4 f+4 >c4 <a4 | b4. a f+4 d+4 |`, 0, { lead: true, name: 'title', vol: 1 });
  s.beat(kit, D.kick(), ['x.....x.x.......', 'x.....x.x..x....'], 0, 16, { vol: 0.62 });
  s.beat(kit, D.snare(), ['....x.......x...', '....x.......x..x'], 0, 16, { vol: 0.42 });
  s.beat(kit, D.hat(), 'x.o.x.o.x.o.x.oo', 0, 16, { vol: 0.24, pan: 0.3 });
  check('title', s, ch);
  tune.echo(60 / 126 * 0.75, 0.32, 0.25);
  return low.mix(mid).mix(tune).mix(kit);
}
