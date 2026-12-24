# Making a game with the 640K Engine

You need Godot 4.8 or newer (the plain version, not the .NET one) and this folder. You do not need to know how to program to get a game with rooms, keys, doors and an ending. For things nobody has thought of yet you will write small scripts, and there are examples of those further down.

Words like **Inspector** and **FileSystem** are the names of the panels in the Godot editor: the Scene tree is at the top left, FileSystem below it, and the Inspector on the right.

1. [Start a new game](#1-start-a-new-game)
2. [Make it yours](#2-make-it-yours)
3. [Change the first room](#3-change-the-first-room)
4. [Type a level as text](#4-type-a-level-as-text)
5. [Things to put in a level](#5-things-to-put-in-a-level)
6. [Pictures, models, sounds and music](#6-pictures-models-sounds-and-music)
7. [Controls](#7-controls)
8. [Scripts: what the engine can do for you](#8-scripts-what-the-engine-can-do-for-you)
9. [Score panels](#9-score-panels)
10. [2D games](#10-2d-games)
11. [Colours and video cards](#11-colours-and-video-cards)
12. [Give it to other people](#12-give-it-to-other-people)
13. [When something is wrong](#13-when-something-is-wrong)

## 1. Start a new game

1. Open Godot. In the project list choose **Import** and pick `game/project.godot` from this folder. That is the sample game. Press **F5** to play it, F8 to stop.
2. In the menu at the top choose **Project > Tools > 640K: Start a new game...**
3. Make an empty folder for your game and select it. The engine and one small room are copied there. The sample is not changed.
4. Go back to the project list (**Project > Quit to Project List**), choose **Import** again, and pick `project.godot` in your new folder.
5. Press **F5**. You are standing in a room with a coin and a locked door.

**F5** plays the whole game from the start. **F6** plays only the scene you are working on, straight away, without the title and without saving. You will use F6 most of the time.

## 2. Make it yours

Double-click **game.tres** in the FileSystem panel. Everything about the game that is not a level is in the Inspector now. Rest the mouse on a name to read what it does.

- **Names**: the title, a second line, the version, and **Maker**, the company on the start-up screen and on the touch controls. It says HOBBCO until you change it, and this is the only place to change it.
- **Start**: which scene NEW GAME opens, and the lines of the start-up screen. Switch off **Boot Screen** if you do not want one.
- **Title screen**: a picture of 320x200, or a whole scene, to go behind the menu, and the music.
- **Words**: the story, how to play, and the credits. An empty line in the story starts a new page.
- **Picture**: tall or square pixels, the outlines, and which video cards there are.
- **Controls**: see [chapter 7](#7-controls).

Save with **Ctrl+S**. Saving also gives the window, the Windows program and the phone app the new name.

The icon is `icon.png`: put any square picture of at least 512x512 in its place. Phones cut the corners off.

Choose the title before you hand the game out. Saved games are kept in a folder with the name of the game, so under a new name old ones are not found.

## 3. Change the first room

Double-click **levels/first.tscn**. It is an ordinary Godot scene, and everything you find in Godot's own [3D introduction](https://docs.godotengine.org/en/stable/tutorials/3d/introduction_to_3d.html) works in it.

- Hold the **right mouse button** in the view and use W A S D to fly around.
- Click something to select it. Drag the arrows to move it. **Ctrl+D** makes a copy.
- The walls are **CSGBox3D** nodes inside the node **Room**. Select one and drag the orange dots to change its size. A box whose **Operation** is *Subtraction* cuts a hole, which is how the doorway was made.
- **Ctrl+S**, then **F6** to try it.

You can use any Godot node: lights, particles, animations, imported models. The engine turns the finished picture into DOS afterwards.

**Another level:** choose **Scene > Save Scene As...** and give it a new name in the folder `levels`. To get from one to the other, select the node **Exit** in the first room and pick the new scene under **Level**. If **Level** is empty, the exit is the end of the game and shows the words in **Ending**.

## 4. Type a level as text

For anything with corridors, typing is quicker than dragging boxes.

1. Open `levels/first.tscn` and use **Scene > Save Scene As...** to make a copy.
2. Delete the nodes **Room**, **Door**, **Coin**, **Exit**, **Lamp**, **Lamp2** and **Player**. Keep **Air**, which gives a little light everywhere. Without it, and without lamps, a level is black.
3. Right-click the topmost node, choose **Add Child Node**, type *TextMap*, and create it.
4. In the Inspector, open **Map** and type:

```
###########
#>....#...#
#.....D...#
#..K..#...#
###########
```

`#` is wall. A full stop, or a space, is floor. `>` is where the player starts and which way it looks; `<`, `^` and `v` work too. Nothing typed is wall as well.

5. Drag `addons/640k/parts/first_person.tscn` from FileSystem onto **Player**.
6. Under **Looks**, open **Walls**, add an element, and drag a picture such as `addons/640k/pictures/wall_blocks.png` onto it. Do the same for **Floor Picture** and, if you want one, **Ceiling Picture**. The level appears in the view as you go.
7. **F6**.

The letters `D` and `K` do nothing yet, and a yellow triangle next to the node says so. Letters stand for scenes. In **Things**, add an entry with the letter as the key and a scene as the value. The next chapter tells how to make those scenes; the sample game has a folder `things` full of them.

**Different walls:** the digits `1` to `9` are walls too, with the first to the ninth picture from **Walls**. `#` always takes the first.

**Different floors:** add a letter and a picture to **Other Floors**, such as `~` with `water.png`.

**Size:** one letter is 2.5 metres wide. Change **Tile** and **Height** for something roomier.

Doors turn themselves across their corridor, and things next to a wall turn their back to it. For that, the front of a scene has to look along +Z, the blue arrow.

If the text will not line up, write it in a plain text editor with letters of the same width, such as Notepad, and paste it.

`levels/cellar.tscn` in the sample game is a whole level made like this.

## 5. Things to put in a level

These come with the engine. Add them like any other node (**Add Child Node**, then type the name). Each one needs two children: a **CollisionShape3D**, which is the space it takes up, and something to look at, such as a **MeshInstance3D** or a model.

| Node | What it does | Things to set |
|---|---|---|
| **Pickup** | is picked up by walking into it | **Item**, the name it has in the player's pockets; **Message**; **Sound** |
| **Door** | slides away when used | **Needs**, the item that opens it; **Slide**, which way it goes; **Shut After** |
| **Sign** | can be read | **Heading**, **Words** |
| **Exit** | leads to another level, or ends the game | **Level**, **Spot**, **Ending** |
| **Flicker** | a lamp that flickers like a flame (needs no children) | everything a Godot OmniLight3D has |
| **TextMap** | the level typed as text (needs no children) | [chapter 4](#4-type-a-level-as-text) |

A key is a Pickup with **Item** set to `key`. A door for it has **Needs** set to `key`. What the item is called is up to you, as long as both say the same.

The player is `addons/640k/parts/first_person.tscn`. Drag it into the level. Select it to change how fast it walks and turns, how high it jumps (0 is not at all) and how much its head bobs.

**To use a thing in many places**, make it a scene of its own: right-click the node in the Scene tree, choose **Save Branch as Scene...**, and put it in a folder such as `things`. Then drag it into levels, or give it a letter in a TextMap. Its shape and its model should stand on the floor, around the middle of the scene.

What has been picked up or opened stays that way in a saved game. The engine recognises things by their name and place in the scene tree, so renaming them brings them back in games that were saved before.

## 6. Pictures, models, sounds and music

Copy files into the folders of your game with your computer's file manager. Godot imports them by itself.

**Pictures** for walls and floors look best small, 64x64 or 32x32. PNG is right. They stay sharp by themselves. The engine has 22 in `addons/640k/pictures`.

**Models** can be `.glb` files from Blender or any other program. Few polygons and flat colours look most like the time. Drag a model from FileSystem into the level.

**Sounds** go into `sounds` as `.wav`, `.ogg` or `.mp3`. Type the name without the ending where a sound is asked for, for example `door`. The engine has these already:

> bounce, checkpoint, clang, crack, creak, disk, door, empty, gate, gem, grunt, heal, hit, hum, hurt, jump, key, key_click, knock, land, life, locked, lose, menu_back, menu_move, menu_ok, mumble, nope, ouch, page, pickup, post, power, ratchet, roar, secret, slam, smash, splash, splat, step, step_soft, step_wet, step_wood, stomp, swing, switch, thunder, tick, warp, zap

A sound of yours with one of these names is played instead of the engine's.

**Music** goes into `music`, best as `.ogg`. It repeats by itself. Type its name, without the ending, under **Title Music** in game.tres for the title. For a level, see the first script in [chapter 8](#8-scripts-what-the-engine-can-do-for-you).

## 7. Controls

Two places decide about controls:

- **Project > Project Settings > Input Map** says which keys and gamepad buttons belong to an action. These are there already: `left`, `right`, `up`, `down`, `turn_left`, `turn_right`, `use`, `fire` and `jump`.
- **game.tres > Controls** is the list for the page HOW TO PLAY and for the buttons on a touch screen.

To add an action, say *throw*:

1. In the Input Map, type `throw` in the field at the top, press **Add**, then press **+** next to it and choose a key. Do that again for a gamepad button.
2. In game.tres, open **Controls**, add an element, choose **New GameControl** and click it to open it. Set **Action** to `throw` and **Help** to `THROW A SOCK`.
3. For a button on phones, fill in **Label** (four or five letters fit) and **Spot**: how far the middle of the button is from the bottom right corner. `-28, -30` is right under the thumb.

The stick for walking and the pause button are always there. In your game, dragging a finger over the picture looks around, unless you switch off **Look Around** in game.tres.

These work in every game: Esc or P pauses, F2 changes the video card, F3 turns the sound off, F11 is full screen, F12 saves a picture.

## 8. Scripts: what the engine can do for you

A script belongs to a node: select the node, press the scroll symbol with a green plus above the Scene tree, and press **Create**. Scripts are written in GDScript; Godot has a [good introduction](https://docs.godotengine.org/en/stable/getting_started/step_by_step/scripting_first_script.html).

**Music for a level.** Put this on the topmost node of the level:

```gdscript
extends Node3D

func _ready():
	Music.play("cave")
	Sfx.echo(true)          # everything rings a little, for caves and halls
	Kit.say("IT IS COLD IN HERE.")
```

**Something that can be used.** Anything with a collision shape can be, if it has a function called `use`. `hint` is what the bottom of the picture says:

```gdscript
extends StaticBody3D

func hint():
	return "{use}: PUSH"

func use(who):
	Sfx.play("switch")
	Kit.menu("A RED BUTTON", [["PRESS IT", explode], ["LEAVE IT"]], "It says: do not press.")

func explode():
	Look.flash(Color.ORANGE, 1.0, 1.5)
	Kit.lose("You were told.")
```

`{use}` becomes the right key, gamepad button or touch button by itself.

**Moving to another place, and the end:**

| | |
|---|---|
| `Kit.go("res://levels/two.tscn")` | on to another level |
| `Kit.go("res://levels/two.tscn", "Cellar")` | the same, starting at the node called Cellar in it |
| `Kit.checkpoint()` | TRY AGAIN comes back to here |
| `Kit.lose("EATEN.")` | the end, with TRY AGAIN |
| `Kit.win("They all went home.")` | the good end |

**Words:**

| | |
|---|---|
| `Kit.say("CLICK.")` | a line at the top for a few seconds |
| `Kit.read("A LETTER", "Dear reader...")` | a window; the world waits |
| `Kit.menu("WELL?", [["YES", yes], ["NO"]])` | a choice; `yes` is the name of a function |

**Remembering things.** What you put into `Save.data` is kept with the saved game:

| | |
|---|---|
| `Save.data.gold = 5` | remember a number, a word, a list or a position |
| `Save.data.get("gold", 0)` | read it, or 0 if it was never set |
| `Save.give("key")`, `Save.have("key")`, `Save.take("key")` | the player's pockets |
| `Save.mark(self)`, `Save.marked(self)` | this thing is used up |

The game is saved whenever a level starts, at every checkpoint, and by SAVE AND QUIT.

**Sound and effects:** `Sfx.play("door")`, `Sfx.play("door", 0.8)` for lower, `Sfx.play("door", 1.0, self)` to hear it from where it is. `Look.flash(Color.RED)` flashes the picture.

`Kit.player()` is the player. The scripts in `addons/640k/core` begin with a list of everything they offer.

**A player of your own.** Make a script that starts with `extends FirstPerson`; `things/adventurer.gd` in the sample adds a whip to it. Or make any player you like, from any Godot tutorial: if its node is in the group `player` (**Node > Groups**), the engine works with it. `Pad.move()` is the direction of the stick or the keys, and `Pad.take_look(delta)` how far to turn.

**Creatures.** `things/creep.gd` in the sample is one kind: it goes from square to square of a TextMap, straight at the player. In a level without a map, use Godot's own [navigation](https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_introduction_3d.html).

## 9. Score panels

Make them out of ordinary Godot nodes: a **CanvasLayer** with Labels, ColorRects and TextureRects in it. The screen is 320 wide and 200 high (or 240, with square pixels), however big the window is.

The number under **Layer** decides how they look:

- **1 to 9**: part of the picture, with outlines and dots.
- **11 to 99**: in front of it, with crisp letters in the colours of the video card. This is what you want for a score.

Labels get the engine's lettering by themselves. It has the English alphabet, digits and the usual signs, 8 dots high.

`levels/hud.tscn` in the sample is a small one. Its script fills the labels in whenever `Save.pockets_changed` happens.

## 10. 2D games

Make a level out of 2D nodes, such as TileMapLayer, Sprite2D and CharacterBody2D, and it goes through the same video card. In game.tres:

- set **Shape** to *Square 320x240*, if you want to draw with square pixels;
- switch off **Look Around**.

A player for a side-view game, on a CharacterBody2D in the group `player`:

```gdscript
extends CharacterBody2D

func _physics_process(delta):
	velocity.y += 600 * delta
	velocity.x = Input.get_axis("left", "right") * 80
	if is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = -200
		Sfx.play("jump")
	move_and_slide()
```

Give `jump` a button for touch screens as in [chapter 7](#7-controls). Pickup, Door, Sign, Exit and TextMap are for 3D; in 2D, use Godot's Area2D and the functions from [chapter 8](#8-scripts-what-the-engine-can-do-for-you).

## 11. Colours and video cards

Players change the video card under OPTIONS or with F2. The list is **Video Modes** in game.tres, and the first one is what they start with. The engine has VGA 256, VGA 16, EGA and CGA in `addons/640k/palettes`.

To make your own set of colours:

1. Paint a small PNG with one dot for each colour, 256 at most, and put it into a folder of your game, such as `pictures`.
2. Right-click the folder in FileSystem, choose **Create New > Resource...**, pick **VideoMode**, and save it there.
3. Double-click it. Fill in **Name** and drag the picture onto **Palette**. Save.
4. Add it to **Video Modes** in game.tres and save that too.
5. Choose **Project > Tools > 640K: Work out palettes**. It takes a few seconds.

Do step 5 again whenever you change the colours.

## 12. Give it to other people

Once for each version of Godot, choose **Editor > Manage Export Templates... > Download and Install**.

**Windows:** choose **Project > Export...**, click **Windows**, then **Export Project...** Switch **Export With Debug** off and save it in an empty folder outside your game. Give people the `.exe`. Windows warns about an unknown publisher because the program is not signed; *More info* and *Run anyway* starts it.

**Android:** the first time, Godot needs Java and the Android SDK. Follow [Godot's page about it](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) as far as the Editor Settings. Then choose **Project > Export... > Android > Export Project...** with **Export With Debug** on, which uses Godot's own test key. Copy the `.apk` to a phone and open it there. The phone asks for permission to install apps from that source.

Before you hand out an update for a phone, raise **Version > Code** in that window by one. A phone installs an update only if it was made with the same key, so for an app that is meant to last, make a key of your own as Godot's page describes, and keep a copy of it.

Under CREDITS, the engine shows the licences that Godot asks for, after your own words.

## 13. When something is wrong

- **The level is black.** There is no light. Add an OmniLight3D, or a WorldEnvironment with an ambient light, as in the starter room.
- **The title appears, but NEW GAME says there is no level yet.** Pick a scene under **Start > First Level** in game.tres.
- **The player falls through the floor.** The floor has no collision. For CSG nodes, switch on **Use Collision** on the outermost one. For models, select the mesh and use **Mesh > Create Collision Shape...** above the view.
- **A letter in a TextMap does nothing.** Move the mouse to the yellow triangle beside the node: it names the letters that are missing from **Things**.
- **A door or a sign cannot be used.** It needs a CollisionShape3D with a shape in it.
- **Something I picked up is back, or gone, in an old saved game.** The level has changed since. Start a new game.
- **A new video mode does not show up.** Run **Work out palettes**, and save game.tres.
- **Anything else:** the panel **Output** at the bottom of Godot says what went wrong, and in which line of which script. A message that begins with *640K* comes from the engine.

To leave the engine out of a scene altogether, put its topmost node in the group `640k_off`.
