@tool
class_name TextMap
extends Node3D
## Rooms and corridors typed as text, seen from above, the way the first
## treasure hunts were drawn. It shows in the editor while you type.
##
##   #######      #        a wall, with the first of the wall pictures
##   #>...K#      1 to 9   a wall with that picture from the list
##   ###D###      . space  floor
##     #.#        > < ^ v  where the player starts, and which way it looks
##     #X#        letters  whatever scene you give them in the list "things"

@export_multiline("monospace", "no_wrap") var map := "#####\n#>..#\n#####":
	set(v): map = v; _again()
## Which scene each letter stands for, such as "K" for a key.
@export var things: Dictionary[String, PackedScene] = {}:
	set(v): things = v; _again()
@export var player: PackedScene:
	set(v): player = v; _again()
@export_group("Looks")
## The first is for #, and 1 to 9 count from the first as well.
@export var walls: Array[Texture2D] = []:
	set(v): walls = v; _again()
@export var floor_picture: Texture2D:
	set(v): floor_picture = v; _again()
## Leave empty for open sky.
@export var ceiling_picture: Texture2D:
	set(v): ceiling_picture = v; _again()
## A different floor for some letters, such as "~" for water.
@export var other_floors: Dictionary[String, Texture2D] = {}:
	set(v): other_floors = v; _again()
@export_group("Size")
## How wide one letter is, in metres.
@export_range(1.0, 8.0) var tile := 2.5:
	set(v): tile = v; _again()
@export_range(1.0, 12.0) var height := 2.5:
	set(v): height = v; _again()

const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const LOOKING := {"^": 0.0, "<": 0.5 * PI, "v": PI, ">": -0.5 * PI}
const BLOCK := 5             ## tiles to a piece, so that each piece has few lights on it

var rows: PackedStringArray = []
var size := Vector2i.ZERO
var _made: Array[Node] = []
var _due := false
var _paint := {}

func _ready() -> void:
	build()

func _again() -> void:
	if is_inside_tree() and not _due:
		_due = true
		build.call_deferred()
	update_configuration_warnings()

# ---- asking about it ------------------------------------------------------------------------
## The letter at a place in the text; outside it everything is wall.
func letter(c: Vector2i) -> String:
	return rows[c.y][c.x] if c.y >= 0 and c.y < rows.size() and c.x >= 0 and c.x < rows[c.y].length() else "#"

func is_wall(c: Vector2i) -> bool:
	return letter(c) in "#123456789"

## The place in the text for a point in the level, and back: the middle of its floor.
func cell_at(p: Vector3) -> Vector2i:
	var q := to_local(p) / tile
	return Vector2i(floori(q.x), floori(q.z))

func middle(c: Vector2i) -> Vector3:
	return to_global(Vector3((c.x + 0.5) * tile, 0, (c.y + 0.5) * tile))

func _get_configuration_warnings() -> PackedStringArray:
	var out := PackedStringArray()
	var odd := ""
	for ch in map:
		if not ch in "#123456789. \r\n\t><^v" and not things.has(ch) and not other_floors.has(ch) and not ch in odd:
			odd += ch + " "
	if odd != "":
		out.append("These letters are in the map but not in the list \"things\": " + odd)
	return out

# ---- building it ----------------------------------------------------------------------------
func build() -> void:
	_due = false
	for n in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	rows = map.replace("\r", "").replace("\t", "    ").split("\n")
	size = Vector2i(0, rows.size())
	for r in rows:
		size.x = maxi(size.x, r.length())
	for y in rows.size(): # nothing typed at the end of a line is wall
		rows[y] = rows[y].rpad(size.x, "#")
	for by in range(0, size.y, BLOCK):
		for bx in range(0, size.x, BLOCK):
			_piece(Vector2i(bx, by))
	if not Engine.is_editor_hint():
		_solid()
	for y in size.y:
		for x in size.x:
			_thing(Vector2i(x, y))

func _keep(n: Node) -> void:
	add_child(n)
	_made.append(n)

func _wall_picture(c: Vector2i) -> Texture2D:
	var i := letter(c).to_int() - 1 if letter(c) != "#" else 0
	return walls[mini(i, walls.size() - 1)] if walls.size() else null

func _material(t: Texture2D) -> StandardMaterial3D:
	if not _paint.has(t):
		var m := StandardMaterial3D.new()
		m.albedo_texture = t
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_paint[t] = m
	return _paint[t]

func _piece(from: Vector2i) -> void:
	var parts := {}
	var quad := func(t: Texture2D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3):
		if not parts.has(t):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			parts[t] = s
		for k in [[a, Vector2(0, 1)], [b, Vector2(1, 1)], [c, Vector2(1, 0)], [a, Vector2(0, 1)], [c, Vector2(1, 0)], [d, Vector2(0, 0)]]:
			parts[t].set_normal(n)
			parts[t].set_uv(k[1])
			parts[t].add_vertex(k[0])
	for y in range(from.y, mini(from.y + BLOCK, size.y)):
		for x in range(from.x, mini(from.x + BLOCK, size.x)):
			var c := Vector2i(x, y)
			if is_wall(c):
				continue
			var a := Vector3(x, 0, y) * tile
			var e := tile
			var h := height
			quad.call(other_floors.get(letter(c), floor_picture), a, a + Vector3(e, 0, 0), a + Vector3(e, 0, e), a + Vector3(0, 0, e), Vector3.UP)
			if ceiling_picture:
				quad.call(ceiling_picture, a + Vector3(0, h, e), a + Vector3(e, h, e), a + Vector3(e, h, 0), a + Vector3(0, h, 0), Vector3.DOWN)
			var mid := a + Vector3(e, 0, e) * 0.5
			for side in SIDES:
				if not is_wall(c + side):
					continue
				var out := Vector3(side.x, 0, side.y)
				var right := Vector3(-side.y, 0, side.x) * e * 0.5
				var foot := mid + out * e * 0.5
				quad.call(_wall_picture(c + side), foot + right, foot - right, foot - right + Vector3(0, h, 0), foot + right + Vector3(0, h, 0), -out)
	if parts.is_empty():
		return
	var mesh := ArrayMesh.new()
	for t in parts:
		parts[t].set_material(_material(t))
		parts[t].commit(mesh)
	var m := MeshInstance3D.new()
	m.name = "Piece_%d_%d" % [from.x, from.y]
	m.mesh = mesh
	_keep(m)

func _solid() -> void:
	var body := StaticBody3D.new()
	body.name = "Walls"
	var box := func(at: Vector3, s: Vector3):
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = s
		shape.position = at
		body.add_child(shape)
	var all := Vector3(size.x * tile, 1, size.y * tile)
	box.call(Vector3(all.x * 0.5, -0.5, all.z * 0.5), all)
	if ceiling_picture:
		box.call(Vector3(all.x * 0.5, height + 0.5, all.z * 0.5), all)
	for y in range(-1, size.y + 1):
		var from := -2
		for x in range(-1, size.x + 2): # one box for each row of walls side by side
			var solid := x <= size.x and is_wall(Vector2i(x, y))
			if solid and from == -2:
				from = x
			elif not solid and from != -2:
				box.call(Vector3((from + x) * 0.5 * tile, height * 0.5, (y + 0.5) * tile), Vector3((x - from) * tile, height, tile))
				from = -2
	_keep(body)

func _thing(c: Vector2i) -> void:
	var l := letter(c)
	var scene: PackedScene = player if LOOKING.has(l) else things.get(l)
	if scene == null:
		return
	var n := scene.instantiate()
	n.name = "%s_%d_%d" % [scene.resource_path.get_file().get_basename().to_pascal_case(), c.x, c.y]
	if n is Node3D:
		n.position = Vector3((c.x + 0.5) * tile, 0, (c.y + 0.5) * tile)
		n.rotation.y = LOOKING[l] if LOOKING.has(l) else _turned(c)
	_keep(n)

## Doors end up across their corridor, and things beside a wall with their back
## to it. A scene is made facing towards you, along +Z, for that.
func _turned(c: Vector2i) -> float:
	var w := SIDES.map(func(s): return is_wall(c + s))
	if w[1] and w[3] and not w[0] and not w[2]:
		return 0.0
	if w[0] and w[2] and not w[1] and not w[3]:
		return 0.5 * PI
	for k in 4:
		if w[k]:
			return [0.0, -0.5 * PI, PI, 0.5 * PI][k]
	return 0.0
