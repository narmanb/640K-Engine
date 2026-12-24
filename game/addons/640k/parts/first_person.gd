class_name FirstPerson
extends CharacterBody3D
## Walks around and looks out of its own eyes. Drop first_person.tscn into a
## level and press play. It is an ordinary Godot character: copy it and change it
## when your game needs something else.
##
## Whatever it looks at from close by can be used, if its script (or that of the
## node it belongs to) has   func use(who)   and, for the line at the bottom of
## the picture,   func hint() -> String

@export var walk_speed := 5.0
## Radians a second, for the turning keys.
@export var turn_speed := 2.8
## In metres. 0 means no jumping, like most games of the time.
@export var jump_height := 0.0
## How far away things can be used, in metres.
@export var reach := 2.4
## How much the head goes up and down while walking. Some people dislike it: 0.
@export_range(0.0, 2.0) var bob := 1.0
@export var step_sound := "step"
## Turn off to make the player stand still, for a scene that tells something.
@export var awake := true

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera

var target: Node                 ## what would be used right now
var steps := 0.0                 ## metres walked
var _eye := 0.0
var _pitch := 0.0
var _was_on_floor := true
var _fall := 0.0
var _front := BoxShape3D.new()

func _ready() -> void:
	add_to_group("player")
	_eye = head.position.y
	_front.size = Vector3(0.7, 1.6, reach)

## Called when the level puts the player somewhere.
func arrive() -> void:
	rotation = Vector3(0, rotation.y, 0)
	velocity = Vector3.ZERO
	_pitch = 0.0
	head.rotation.x = 0.0

func _physics_process(dt: float) -> void:
	var stick := steer(dt)
	head.rotation.x = _pitch
	var want := basis * Vector3(stick.x, 0, -stick.y) * walk_speed
	var quick := 1.0 - exp(-14.0 * dt)
	velocity.x = lerpf(velocity.x, want.x, quick)
	velocity.z = lerpf(velocity.z, want.z, quick)
	velocity.y -= 22.0 * dt
	if is_on_floor() and awake and jump_height > 0.0 and InputMap.has_action("jump") and Input.is_action_just_pressed("jump"):
		velocity.y = sqrt(2.0 * 22.0 * jump_height)
		Sfx.play("jump")
	_fall = minf(_fall, velocity.y)
	move_and_slide()
	if is_on_floor():
		if not _was_on_floor and _fall < -5.0:
			Sfx.play("land")
		_fall = 0.0
		var before := int(steps / 1.9)
		steps += Vector2(get_real_velocity().x, get_real_velocity().z).length() * dt
		if int(steps / 1.9) != before:
			Sfx.play(step_sound, randf_range(0.92, 1.08), null, -7.0)
	_was_on_floor = is_on_floor()
	var pace := Vector2(velocity.x, velocity.z).length() / walk_speed
	head.position.y = _eye + sin(steps / 1.9 * TAU) * 0.045 * bob * minf(1.0, pace)
	_use()

## Turns the player, and returns where it wants to walk: x to the right, y
## forward. Write your own in a script that extends this one to change how it works.
func steer(dt: float) -> Vector2:
	var look := Pad.take_look(dt)
	if not awake:
		return Vector2.ZERO
	var turn := Input.get_axis("turn_left", "turn_right") if InputMap.has_action("turn_left") else 0.0
	rotation.y -= look.x + turn * turn_speed * dt
	_pitch = clampf(_pitch - look.y, -1.35, 1.35)
	return Pad.move()

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, 0xffffffff, [get_rid()])
	q.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(q)

func _usable(n: Node) -> Node:
	while n and not n.has_method("use"):
		n = n.get_parent()
	return n

## Nothing in the exact middle? Then the nearest thing in front will do, so that
## nobody has to look down at every chest.
func _in_front() -> Node:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _front
	q.transform = Transform3D(global_basis, global_transform * Vector3(0, _front.size.y * 0.5 + 0.05, -reach * 0.5))
	q.collide_with_areas = true
	q.exclude = [get_rid()]
	var best: Node = null
	var near := 99.0
	for h in get_world_3d().direct_space_state.intersect_shape(q, 12):
		var n := _usable(h.collider)
		if n == null or not n is Node3D:
			continue
		# The middle of its shape, rather than of the node, which may be off to one side.
		var at: Vector3 = h.collider.shape_owner_get_owner(h.collider.shape_find_owner(h.shape)).global_position
		var seen := _ray(head.global_position, at)
		var far := global_position.distance_to(at)
		if far < near and (seen.is_empty() or _usable(seen.collider) == n):
			near = far
			best = n
	return best

func _use() -> void:
	target = null
	if not awake:
		return
	var from := head.global_position
	var hit := _ray(from, from - head.global_basis.z * reach)
	target = _usable(hit.collider) if hit else null
	if target == null:
		target = _in_front()
	var n := target
	if n == null:
		return
	var words: String = n.hint() if n.has_method("hint") else "{use}"
	if words != "":
		Kit.hint(words)
	if Input.is_action_just_pressed("use"):
		n.use(self)
