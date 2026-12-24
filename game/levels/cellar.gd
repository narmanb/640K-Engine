class_name Cellar
extends Node3D
## The level itself: knows the squares, keeps the score, and swaps between the
## view from inside and the view from above. The level is typed in the Map node.

@onready var map: TextMap = $Map
@onready var above: Control = $Above/Text

var things := {}                  ## square -> [node, letter], for what stands still
var gems := 0                     ## how many there are to find
var beasts := 0
var secrets := 0

func _ready() -> void:
	Music.play("cellars")
	Sfx.echo(true)
	if not Save.data.has("found"):
		Save.data.merge({"found": 0, "beasts": 0, "secrets": 0, "time": 0.0, "seen": {}})
		Save.give("gem", 5)
	for y in map.size.y:
		for x in map.size.x:
			var c := Vector2i(x, y)
			match map.letter(c):
				"*": gems += 1
				"r", "c": beasts += 1
				"%": secrets += 1
	for n in map.get_children():
		if n is Pickup:
			n.taken.connect(_got.bind(n.item))
		elif n is Door:
			n.opened.connect(Kit.checkpoint)
		if n is Breakable and n.holds_gem():
			gems += 1
		elif n is Chest:
			gems += n.gems
		if n is Node3D and not n is Creep and not n is CharacterBody3D and not n is Light3D and not n.name.begins_with("Piece") and n.name != "Walls":
			things[map.cell_at(n.global_position)] = n
	if Save.data.time == 0.0:
		Kit.say("{use}: READ THE SIGN")

func _physics_process(dt: float) -> void:
	Save.data.time += dt
	var p := Kit.player() as Node3D
	if p:
		Save.data.seen[map.cell_at(p.global_position)] = true

func _got(_who: Node3D, item: String) -> void:
	if item == "gem":
		Save.data.found += 1
	else:
		Kit.checkpoint()

# ---- the squares, for whatever moves about ---------------------------------------------
## Something that stands on a square and is still there.
func thing_at(c: Vector2i) -> Node3D:
	var n = things.get(c)
	return n if is_instance_valid(n) and not n.is_queued_for_deletion() else null

func solid(c: Vector2i) -> bool:
	if map.is_wall(c):
		return true
	var n := thing_at(c)
	return n != null and n.is_in_group("solid") and not (n is Door and n.is_open)

func free_for(c: Vector2i, who: Creep) -> bool:
	if solid(c) or thing_at(c) is MagicPad:
		return false
	for o: Creep in get_tree().get_nodes_in_group("creep"):
		if o != who and o.cell == c and not o.is_queued_for_deletion():
			return false
	return true

## Is there nothing solid between two squares? The two themselves do not count.
func sees(a: Vector2i, b: Vector2i) -> bool:
	var n := int(Vector2(b - a).length() * 4.0)
	for i in range(1, n):
		var c := Vector2i((Vector2(a) + Vector2(b - a) * i / n + Vector2(0.5, 0.5)).floor())
		if c != a and c != b and solid(c):
			return false
	return true

## Somewhere the player has been before, away from here and from anything hungry.
func somewhere() -> Vector3:
	var here := map.cell_at(Kit.player().global_position)
	var good: Array = Save.data.seen.keys().filter(func(c): return not solid(c) and not thing_at(c) is MagicPad and Vector2(c - here).length() > 5.0 and get_tree().get_nodes_in_group("creep").all(func(o): return Vector2(o.cell - c).length() > 4.0))
	return map.middle(good.pick_random() if good.size() else here)

# ---- effects ----------------------------------------------------------------------------------
func drop_gem(at: Vector3) -> void:
	var g: Pickup = preload("res://things/gem.tscn").instantiate()
	g.position = map.to_local(at)
	g.name = "GemFrom_%d_%d" % [map.cell_at(at).x, map.cell_at(at).y] # its own name, or it counts as taken with the last one
	g.taken.connect(_got.bind("gem"))
	map.add_child.call_deferred(g)

func puff(at: Vector3, color: Color, pieces: int) -> void:
	var p := CPUParticles3D.new()
	var bit := BoxMesh.new()
	bit.size = Vector3(0.14, 0.14, 0.14)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	bit.material = m
	p.mesh = bit
	p.amount = pieces
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5
	p.spread = 180.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -12, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	p.angle_max = 180.0
	add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)

# ---- the two ways of looking at it -----------------------------------------------------------
func set_flat(on: bool) -> void:
	$Above.visible = on
	Kit.player().flat = on
	Sfx.play("page")

func report() -> String:
	var t := int(Save.data.time)
	return "You are down the first flight of stairs.\n\nGEMS FOUND  %d OF %d\nBEASTS WHIPPED  %d OF %d\nSECRETS  %d OF %d\nTIME  %d:%02d\n\nThere is a second cellar under the first one. Nobody has typed it yet. Perhaps you will." % [Save.data.found, gems, Save.data.beasts, beasts, Save.data.secrets, secrets, t / 60, t % 60]
