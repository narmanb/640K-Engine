class_name Door
extends AnimatableBody3D
## A door that slides out of the way, locked or not. Give the node a
## CollisionShape3D and something to look at. An open door stays open when the
## game is saved, unless it shuts by itself.

signal opened

## What the player must have in the pockets. Empty: not locked.
@export var needs := ""
## The item is used up by opening the door.
@export var uses_it_up := true
## Where it goes, in metres. Straight up is the way of the time.
@export var slide := Vector3(0, 2.45, 0)
@export var seconds := 0.9
## Shut again after so many seconds. 0 stays open.
@export var shut_after := 0.0
## Walking into it is enough, no button needed.
@export var open_by_touch := false
@export var message_locked := "It is locked."
@export var sound := "door"

var is_open := false
var _home := Vector3.ZERO
var _way := 0.0                  ## 0 shut, 1 open
var _left := 0.0

func _ready() -> void:
	sync_to_physics = false
	_home = position
	if Save.marked(self):
		is_open = true
		_way = 1.0
		position = _home + basis * slide

func hint() -> String:
	return "" if is_open else "{use}: OPEN"

func use(_who: Node) -> void:
	open()

func open() -> void:
	if is_open:
		return
	if needs != "" and Save.have(needs) < 1:
		Kit.say(message_locked, 1.6)
		Sfx.play("locked", 1.0, self)
		return
	if needs != "" and uses_it_up:
		Save.take(needs)
		needs = ""
	is_open = true
	_left = shut_after
	if shut_after <= 0.0:
		Save.mark(self)
	Sfx.play(sound, 1.0, self)
	opened.emit()

func _physics_process(dt: float) -> void:
	if open_by_touch and not is_open:
		var p := Kit.player()
		if p is Node3D and p.is_on_floor() and Pad.move() != Vector2.ZERO:
			for i in p.get_slide_collision_count():
				if p.get_slide_collision(i).get_collider() == self and Engine.get_physics_frames() % 30 == 0:
					open()
	if is_open and _way >= 1.0 and shut_after > 0.0:
		_left -= dt
		var p := Kit.player()
		if _left <= 0.0 and not (p is Node3D and p.global_position.distance_to(global_transform * (-slide)) < 2.0):
			is_open = false
			Sfx.play(sound, 0.8, self)
	var to := 1.0 if is_open else 0.0
	if _way != to:
		_way = move_toward(_way, to, dt / maxf(0.05, seconds))
		position = _home + basis * slide * smoothstep(0.0, 1.0, _way)
