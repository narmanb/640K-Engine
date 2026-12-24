class_name Creep
extends Node3D
## What comes towards you. In the old games these were letters that moved from
## one square of the text to the next, and these still do: only the walking
## between the squares is new.

## Seconds for one square.
@export var beat := 0.5
## Rest between two squares.
@export var pause := 0.1
## How many lashes it takes.
@export var toughness := 1
## How many squares away it notices you, if nothing is in between.
@export var notices_at := 7
## Pretends to be a barrel until then.
@export var hides := false
@export var cry := "squeal"

var awake := false
var cell := Vector2i.ZERO         ## the square it is on, or on its way to
var _last := Vector2i.ZERO
var _from := Vector3.ZERO
var _k := 1.0
var _rest := 0.0
var _t := randf() * 5.0
var _hop := 0.0

@onready var body: Node3D = $Model/body
@onready var _left: Array = _parts(["foot_l", "leg_fl", "leg_br"])
@onready var _right: Array = _parts(["foot_r", "leg_fr", "leg_bl"])
@onready var _lid: Node3D = $Model.find_child("lid")
@onready var _tail: Node3D = $Model.find_child("tail")

func _parts(names: Array) -> Array:
	return names.map(func(n): return $Model.find_child(n)).filter(func(n): return n != null)

func _enter_tree() -> void:
	add_to_group("whip")
	add_to_group("creep")

func _ready() -> void:
	if Save.marked(self):
		queue_free()
		return
	# Wait for the map to be finished before asking it anything.
	_settle.call_deferred()
	_show_face(not hides)

func _settle() -> void:
	cell = Kit.level.map.cell_at(global_position)
	_last = cell
	_from = global_position

func _show_face(on: bool) -> void:
	for n in ["face", "tongue", "foot_l", "foot_r"]:
		var p: Node3D = $Model.find_child(n)
		if p:
			p.visible = on

func wake() -> void:
	if awake:
		return
	awake = true
	_rest = 0.45
	_show_face(true)
	Sfx.play("grunt" if hides else "squeal", randf_range(0.9, 1.15), self, -4.0)

func _physics_process(dt: float) -> void:
	_t += dt
	var who := Kit.player() as Node3D
	if who == null or Kit.level == null:
		return
	var here: Vector2i = Kit.level.map.cell_at(who.global_position)
	if not awake:
		var far := Vector2(here - cell).length()
		if far <= notices_at and Kit.level.sees(cell, here):
			wake()
		return
	_rest -= dt
	if _k < 1.0:
		_k = minf(1.0, _k + dt / beat)
		global_position = _from.lerp(Kit.level.map.middle(cell), _k)
	elif _rest <= 0.0:
		_step(here)
	var gap := who.global_position - global_position
	gap.y = 0.0
	if gap.length() < 0.95 and _rest < beat:
		if who.hurt(global_position):
			_go(_last) # and back off, to have another go
			_rest = beat + 0.9
	_move_parts(dt, gap)

## One square nearer, along the longer way first, the way they always did it.
func _step(goal: Vector2i) -> void:
	var d := goal - cell
	if d == Vector2i.ZERO or Vector2(d).length() > 14.0:
		return
	var ways := [Vector2i(signi(d.x), 0), Vector2i(0, signi(d.y))]
	if absi(d.y) > absi(d.x) or (absi(d.y) == absi(d.x) and randf() < 0.5):
		ways.reverse()
	if randf() < 0.25: # not every one of them is clever
		ways.append([Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].pick_random())
	for w in ways:
		if w != Vector2i.ZERO and Kit.level.free_for(cell + w, self):
			_go(cell + w)
			_rest = beat + pause * randf_range(0.5, 1.5)
			if hides:
				Sfx.play("shuffle", randf_range(0.8, 1.1), self, -8.0)
			return
	_rest = 0.2

func _go(c: Vector2i) -> void:
	_last = cell if c != cell else _last
	_from = global_position
	cell = c
	_k = 0.0

func _move_parts(dt: float, gap: Vector3) -> void:
	var walking := 1.0 if _k < 1.0 else 0.0
	_hop = lerpf(_hop, walking, 1.0 - exp(-12.0 * dt))
	$Model.rotation.y = lerp_angle($Model.rotation.y, atan2(gap.x, gap.z) - global_rotation.y, 1.0 - exp(-9.0 * dt))
	var s := sin(_t * TAU / maxf(0.2, beat * 0.8))
	for p in _left:
		p.rotation.x = s * 0.8 * _hop
	for p in _right:
		p.rotation.x = -s * 0.8 * _hop
	body.position.y = absf(s) * _hop * (0.1 if hides else 0.03) + (0.13 if hides else 0.0)
	body.rotation.z = s * _hop * (0.09 if hides else 0.03)
	if _lid:
		_lid.rotation.x = -0.18 - 0.55 * absf(sin(_t * 5.0)) * clampf(2.2 - gap.length() * 0.35, 0.25, 1.0)
	if _tail:
		_tail.rotation.y = sin(_t * 7.0) * 0.5

func whipped(who: Node3D) -> void:
	wake()
	toughness -= 1
	Kit.level.puff(global_position + Vector3(0, 0.6, 0), Color(0.6, 0.35, 0.18) if hides else Color(0.5, 0.42, 0.6), 6 if toughness > 0 else 16)
	if toughness > 0:
		Sfx.play("knock", randf_range(0.9, 1.1), self)
		var d := global_position - who.global_position
		var away := Vector2i(signi(roundi(d.x)), 0) if absf(d.x) > absf(d.z) else Vector2i(0, signi(roundi(d.z)))
		if away != Vector2i.ZERO and Kit.level.free_for(cell + away, self):
			_go(cell + away)
		_rest = beat + 0.35
		return
	Sfx.play(cry, randf_range(0.9, 1.1), self)
	Save.mark(self)
	Save.data.beasts += 1
	queue_free()
