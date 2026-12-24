@tool
class_name GameInfo
extends Resource
## Everything that makes this your game and not somebody else's, in one place.
## It lives in res://game.tres: double-click that file and change things in the
## Inspector on the right. Rest the mouse on a name there to read what it does.

const FILE := "res://game.tres"
enum Shape { TALL_320x200, SQUARE_320x240 }

@export_group("Names")
## The name of the game. Also becomes the name of the app and of the window.
@export var title := "MY GAME"
## A second, smaller line under the title.
@export var subtitle := ""
## The company on the start-up screen and on the touch controls.
@export var maker := "HOBBCO"
@export var version := "0.1.0"
## What the start-up screen pretends to type.
@export var command := "GAME.EXE"

@export_group("Start")
## The scene that NEW GAME opens.
@export_file("*.tscn", "*.scn") var first_level := ""
## Show the pretend start-up of an old PC first.
@export var boot_screen := true
## Its lines, one by one. The one that says MEMORY counts up to 640K.
@export var boot_lines: PackedStringArray = ["BIOS REV 3.11   (C) 1991", "CPU: 386DX-33   TURBO: YES PLEASE", "MEMORY", "MOUSE .......... SQUEAKING", "SOUND CARD ..... PORT 220, IRQ 7"]
## Said while a level loads. One is picked at random.
@export var loading_lines: PackedStringArray = ["PRETENDING TO USE THE DISK", "PLEASE DO NOT TURN OFF YOUR COMPUTER"]

@export_group("Title screen")
## A picture to put behind the menu, 320x200. Leave empty for stars.
@export var title_picture: Texture2D
## Or a whole scene to put behind it. It needs a camera if it is 3D.
@export_file("*.tscn", "*.scn") var title_scene := ""
## Turn this off if the picture already shows the name.
@export var show_title := true
## A file from res://music, without the ending.
@export var title_music := ""

@export_group("Words")
## Told after NEW GAME, before the first level. An empty line starts a new page.
@export_multiline var story := ""
## Shown on the second page of HOW TO PLAY. {use} turns into the button for the
## action "use" on whatever the player is holding; {move} and {look} work too.
@export_multiline var how_to_play := ""
## Shown before the licences that Godot asks for, which are added for you.
@export_multiline var credits := ""

@export_group("Picture")
## What DOS games had was 320x200 stretched to fill a 4:3 screen, so each pixel
## is a bit taller than wide. Square pixels are easier for drawing 2D art.
@export var shape: Shape = Shape.TALL_320x200
## The video cards in the options menu. The first is what players start with.
@export var video_modes: Array[VideoMode] = []
## How dark the lines around 3D things are. 0 switches them off.
@export_range(0.0, 1.0) var outlines := 0.85
## How far the dark parts of 3D scenes lean towards one colour.
@export_range(0.0, 1.0) var shadow_amount := 0.35
@export var shadow_color := Color(0.22, 0.12, 0.42)

@export_group("Controls")
## The list for HOW TO PLAY and for the buttons on a touch screen.
@export var controls: Array[GameControl] = []
## The mouse, the right stick and a dragging finger look around. For 3D games.
@export var look_around := true

func height() -> int:
	return 200 if shape == Shape.TALL_320x200 else 240

## Give the Godot project the same name and version, so that the window, the
## Android app and the Windows file are called what the game is called.
func name_project() -> void:
	if ProjectSettings.get_setting("application/config/name") != title or ProjectSettings.get_setting("application/config/version") != version:
		ProjectSettings.set_setting("application/config/name", title)
		ProjectSettings.set_setting("application/config/version", version)
		ProjectSettings.save()

static func current() -> GameInfo:
	var i: GameInfo = load(FILE) if ResourceLoader.exists(FILE) else null
	return i if i else GameInfo.new()
