class_name Adventurer
extends FirstPerson
## The player: the engine's first-person walker, with a whip in one hand and a
## bag of gems that keep it alive.

const REACH := 3.3                ## how far the whip gets, in metres
const LASH := 14                  ## pieces the lash is drawn with

var flat := false                 ## walking about in the text, seen from above
var _swing := 9.0                 ## seconds since the last crack of the whip
var _hit := true
var _sore := 0.0
var _lash := ImmediateMesh.new()

@onready var whip: Node3D = $Head/Camera/Whip
@onready var _whip_home: Vector3 = whip.position

func _ready() -> void:
	super()
	$Head/Camera/Lash.mesh = _lash

func steer(dt: float) -> Vector2:
	if not flat:
		return super(dt)
	# From above, right is right and up is up, whichever way one was looking.
	Pad.take_look(dt)
	var s := Pad.move()
	s.x = clampf(s.x + Input.get_axis("turn_left", "turn_right"), -1.0, 1.0)
	if s.length() < 0.2:
		return Vector2.ZERO
	rotation.y = atan2(-s.x, s.y)
	return Vector2(0, minf(1.0, s.length()))

func _physics_process(dt: float) -> void:
	super(dt)
	_sore -= dt
	_swing += dt
	if not awake:
		return
	if Input.is_action_just_pressed("fire") and _swing > 0.42:
		_swing = 0.0
		_hit = false
		Sfx.play("whip", randf_range(0.93, 1.08))
	if not _hit and _swing > 0.1:
		_hit = true
		_strike()
	if Input.is_action_just_pressed("scroll"):
		_read_scroll()
	if Input.is_action_just_pressed("map"):
		Kit.level.set_flat(not flat)

## Everything alive in front of the whip is hit, and the nearest thing that is not.
func _strike() -> void:
	var ahead := -global_basis.z
	var thing: Node3D = null
	var near := 99.0
	for n: Node3D in get_tree().get_nodes_in_group("whip"):
		var to := n.global_position - global_position
		to.y = 0.0
		var far := to.length()
		if n is Breakable: # what counts is the side of a wall, not its middle
			far = maxf(0.01, far - n.thick)
			to = to.normalized() * far
		if far > REACH or n.is_queued_for_deletion() or (far > 1.0 and ahead.dot(to / far) < 0.78):
			continue
		if not Kit.level.sees(Kit.level.map.cell_at(global_position), Kit.level.map.cell_at(n.global_position)):
			continue
		if n is Creep:
			n.whipped(self)
		elif far < near:
			near = far
			thing = n
	if thing:
		thing.whipped(self)

func _read_scroll() -> void:
	if not Save.take("scroll"):
		Sfx.play("nope")
		Kit.say("YOU HAVE NO SCROLL TO READ.", 1.5)
		return
	global_position = Kit.level.somewhere()
	reset_physics_interpolation()
	Sfx.play("warp")
	Look.flash(Color(0.7, 0.3, 1.0), 0.8, 0.6)
	Kit.say("THE SCROLL TAKES YOU SOMEWHERE ELSE.")

## Costs a gem. Returns whether it hurt. Without a gem left it is the end.
func hurt(from: Vector3) -> bool:
	if _sore > 0.0 or not awake:
		return false
	_sore = 1.0
	Look.flash(Color(1.0, 0.1, 0.05), 0.55, 0.4)
	Pad.rumble(0.6, 0.25)
	var away := global_position - from
	away.y = 0.0
	velocity += away.normalized() * 9.0
	if Save.take("gem"):
		Sfx.play("ouch")
		if Save.have("gem") == 0:
			Kit.say("THAT WAS YOUR LAST GEM!")
	else:
		Sfx.play("lose")
		Kit.lose("Without a gem to its name, no adventurer lasts long down here.")
	return true

# ---- drawing the whip ----------------------------------------------------------------------
func _process(_dt: float) -> void:
	var k := clampf(_swing / 0.4, 0.0, 1.0)
	var out := sin(k * PI) if k < 1.0 else 0.0        # how far the lash is out
	var pace := Vector2(velocity.x, velocity.z).length() / walk_speed
	var sway := Vector3(sin(steps / 1.9 * PI) * 0.012, -absf(cos(steps / 1.9 * PI)) * 0.012, 0) * pace * bob
	var up := sin(minf(1.0, k * 2.4) * PI) if k < 1.0 else 0.0
	whip.position = _whip_home + sway + Vector3(-0.1 * out, 0.12 * up, -0.1 * out)
	whip.rotation = Vector3(0.75 * up - 0.7 * out, 0.12, 0.1)
	_draw_lash(k, out)

func _draw_lash(k: float, out: float) -> void:
	var a := whip.position + whip.basis * Vector3(0, 0.12, -0.02)
	# At rest it hangs over the hand in a loop; thrown, it is a straight line that
	# runs out to where the player looks, with a wave going down it.
	var rest := [Vector3(-0.02, 0.05, -0.02), Vector3(-0.1, -0.02, 0.0), Vector3(-0.09, -0.2, 0.02), Vector3(-0.02, -0.34, 0.06)]
	var tip := Vector3(0.0, 0.03, -2.7)
	var pts := PackedVector3Array()
	for i in LASH + 1:
		var u := float(i) / LASH
		var slack: Vector3 = a + _bend(rest, u)
		var tight := a.lerp(tip, u) + Vector3(0, sin(u * PI * 1.5 + k * 9.0) * 0.16 * (1.0 - k) + sin(u * PI) * 0.12, 0)
		pts.append(slack.lerp(tight, out))
	_lash.clear_surfaces()
	_lash.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in LASH + 1:
		var along := (pts[mini(i + 1, LASH)] - pts[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3(0.3, 0.2, 1.0).lerp(pts[i].normalized(), 0.8)).normalized()
		var w := lerpf(0.011, 0.004, float(i) / LASH) * (1.0 + 2.2 * out * float(i) / LASH)
		_lash.surface_set_normal(Vector3(0, 0.5, 1).normalized())
		_lash.surface_add_vertex(pts[i] - side * w)
		_lash.surface_set_normal(Vector3(0, 0.5, 1).normalized())
		_lash.surface_add_vertex(pts[i] + side * w)
	_lash.surface_end()

func _bend(p: Array, u: float) -> Vector3:
	return (Vector3.ZERO as Vector3).bezier_interpolate(p[0] + Vector3(0, 0.06, 0), p[1], p[3], u) + p[2] * sin(u * PI) * 0.3
