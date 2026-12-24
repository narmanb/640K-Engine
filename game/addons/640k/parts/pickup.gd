class_name Pickup
extends Area3D
## Something to pick up by walking into it. Give the node a CollisionShape3D and
## something to look at. What was picked up stays gone when the game is saved.

signal taken(who: Node3D)

## What it is called in the player's pockets, see Save.have(). Can be empty.
@export var item := "coin"
@export var count := 1
## Said when it is picked up.
@export var message := ""
@export var sound := "pickup"
## The whole picture flashes this colour. No flash if it is black.
@export var flash := Color.BLACK
## Turns a second.
@export var spin := 0.5
## How far it floats up and down, in metres.
@export var float_height := 0.08

var _kids: Array = []
var _t := randf() * 10.0

func _ready() -> void:
	if Save.marked(self):
		queue_free()
		return
	body_entered.connect(_touched)
	for k in get_children():
		if k is Node3D and not k is CollisionShape3D:
			_kids.append([k, k.position.y])

func _physics_process(dt: float) -> void:
	_t += dt
	for k in _kids:
		k[0].rotate_y(spin * TAU * dt)
		k[0].position.y = k[1] + sin(_t * 2.6) * float_height

func _touched(who: Node3D) -> void:
	if not who.is_in_group("player") or is_queued_for_deletion():
		return
	if item != "":
		Save.give(item, count)
	Save.mark(self)
	Sfx.play(sound)
	if message != "":
		Kit.say(message)
	if flash != Color.BLACK:
		Look.flash(flash, 0.3, 0.25)
	taken.emit(who)
	queue_free()
