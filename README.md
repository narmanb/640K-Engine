# 640K Engine

A kit for making DOS-style games in [Godot 4](https://godotengine.org): the look, the menus, the saving, the sound and the controls are done, so what is left to make is the game.

- **The look.** A 320x200 picture at 4:3, drawn in the colours of a VGA, EGA or CGA card (F2 switches while playing), with dithering and black outlines. Ordinary Godot scenes, materials and lights go in; DOS comes out. 3D, 2D or both.
- **The rest of a game.** A pretend start-up screen, title, options, how to play, credits, pause, game over, saved games, music and sound effects.
- **Controls** for keyboard and mouse, gamepads and touch screens. The buttons on a phone come from one short list.
- **Parts for levels.** A first-person player, doors and keys, things to pick up, signs, exits, and levels that are typed as text.
- **Windows, Linux and Android** builds.

**[GUIDE.md](GUIDE.md) explains how to make a game with it**, step by step.

## The sample game

*The Grimble Cellars* is a treasure hunt of the kind that used to be drawn in letters and seen from above, except that you walk through it yourself. Press M to see the same cellar the old way, and play on like that if you want.

To try it: install Godot 4.8 or newer, choose Import in its project list, pick `game/project.godot`, and press F5.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Walk | W A S D or arrows | left stick |
| Look | mouse | right stick |
| Whip | Space or left button | X or RT |
| Open, read, pull | E or Enter | A |
| Seen from above | M or Tab | Y |
| Read a scroll | R or right button | B |
| Pause | Esc | Start |

## What is where

| | |
|---|---|
| `game/addons/640k` | the engine; everything outside it is the sample game |
| `game/game.tres` | the name, story, controls and settings of the game |
| `game/levels`, `things`, `models`, `sounds`, `music`, `pictures` | the sample |
| `game/tests` | robots that try out the engine and play the sample |
| `tools` | optional helpers, see below |

The tools need [Node.js](https://nodejs.org) 20 or newer. Nobody has to use them to make a game.

```
npm install          once, for art and sound
npm test             lets the robots loose on everything
npm run shoot -- "title; wait 2; shot title"      pictures of the running game, in .shots
npm run export -- windows linux android           builds, in build
npm run art          makes the pictures, letters and models that are drawn in code
npm run sound        makes the sounds and tunes that are played in code
```
