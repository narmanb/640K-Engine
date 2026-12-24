@tool
class_name GameControl
extends Resource
## One thing the player can do, for the HOW TO PLAY page and the touch screen.
## Which keys and gamepad buttons do it is set in Project Settings > Input Map.

enum Tint { STEEL, RED, ORANGE, GREEN, BRASS, VIOLET }
const COLORS := {Tint.STEEL: [22, 23, 24, 25], Tint.RED: [27, 28, 29, 30], Tint.ORANGE: [16, 17, 30, 31], Tint.GREEN: [32, 33, 34, 35], Tint.BRASS: [17, 18, 19, 20], Tint.VIOLET: [36, 37, 38, 39]}

## The name of the action in Project Settings > Input Map, such as "jump".
@export var action := ""
## What HOW TO PLAY calls it. Leave empty to keep it off that page.
@export var help := ""
@export_group("Touch screen")
## The word on the button. Leave empty for no button. Four or five letters fit.
@export var label := ""
## Where the middle of the button is, counted from the bottom right corner:
## left and up are negative. The whole screen is 200 high.
@export var spot := Vector2(-28, -30)
## How big it is, from the middle to the edge.
@export_range(8, 30) var size := 16.0
@export var color: Tint = Tint.STEEL
