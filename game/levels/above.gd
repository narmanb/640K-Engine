extends Control
## The level the way it looked before anybody thought of going inside: one letter
## for each square, seen from above, live. Little drawings stand for the letters,
## the way the old code pages had faces and diamonds in them.

const SIGNS := {
	"player": ["..####..", ".######.", ".#.##.#.", ".######.", ".#.##.#.", ".##..##.", "..####..", "........"],
	"*": ["...#....", "..###...", ".#####..", "#######.", ".#####..", "..###...", "...#....", "........"],
	"K": ["..###...", ".#...#..", ".#...#..", "..###...", "...#....", "...###..", "...#....", "...##..."],
	"S": ["..###...", ".#......", "..###...", ".#...#..", "..###...", ".....#..", "..###...", "........"],
	"C": ["........", ".######.", "#......#", "########", "#..##..#", "#......#", "########", "........"],
	"T": ["..####..", ".#....#.", "#..##..#", "#.####.#", "#..##..#", ".#....#.", "..####..", "........"],
	"E": ["########", "######.#", "####.#.#", "##.#.#.#", "##.#.#.#", "##.#.#.#", "########", "........"],
	"D": [".######.", ".#....#.", ".#....#.", ".#...##.", ".#....#.", ".#....#.", ".######.", "........"],
	"G": ["#.#.#.#.", "########", "#.#.#.#.", "#.#.#.#.", "########", "#.#.#.#.", "#.#.#.#.", "........"],
	"L": ["......##", ".....##.", "....#...", "...#....", ".#####..", ".#####..", "#######.", "........"],
	"i": [".######.", ".#....#.", ".######.", "...##...", "...##...", "...##...", "..####..", "........"],
	"o": ["..####..", ".#....#.", ".######.", ".#....#.", ".#....#.", ".######.", "..####..", "........"],
	"w": ["#..#..#.", ".#.#.#..", "..###...", "#######.", "..###...", ".#.#.#..", "#..#..#.", "........"],
	"X": ["#.#.#.#.", ".#.#.#.#", "#.#.#.#.", ".#.#.#.#", "#.#.#.#.", ".#.#.#.#", "#.#.#.#.", ".#.#.#.#"],
	"t": ["...#....", "..##....", "..###...", ".####...", "..##....", "..##....", "..##....", "........"],
	"r": ["........", "......#.", "..####..", ".######.", "########", ".#.##.#.", "#.......", ".####..."],
	"c": ["#.####.#", ".######.", ".#.##.#.", ".######.", "#.#.#.#.", ".#.#.#.#", ".######.", ".##..##."],
	"~": ["........", ".##...#.", "#..#.#..", "....#...", ".##...#.", "#..#.#..", "....#...", "........"],
}
## Colours from the old sixteen: 0 to 15.
const COLORS := {"player": 15, "*": 11, "K": 14, "S": 13, "C": 14, "T": 13, "E": 15, "D": 6, "G": 7, "L": 12, "i": 7, "o": 6, "w": 7, "X": 8, "t": 12, "r": 7, "c": 12, "~": 9}

var _pictures := {}
var _t := 0.0

func _ready() -> void:
	for s in SIGNS:
		var i := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
		for y in 8:
			for x in 8:
				if SIGNS[s][y][x] == "#":
					i.set_pixel(x, y, Color.WHITE)
		_pictures[s] = ImageTexture.create_from_image(i)

func _process(dt: float) -> void:
	_t += dt
	if is_visible_in_tree():
		queue_redraw()

func _put(at: Vector2, s: String, color := -1) -> void:
	draw_texture(_pictures[s], at, KitUi.PAL[COLORS[s] if color < 0 else color])

func _draw() -> void:
	var level: Cellar = Kit.level as Cellar
	if level == null:
		return
	var map := level.map
	var ink := KitUi.PAL
	draw_rect(Rect2(0, 0, 320, 240), ink[0])
	var from := Vector2(roundf(160 - map.size.x * 4), 14)
	for y in map.size.y:
		for x in map.size.x:
			var c := Vector2i(x, y)
			var at := from + Vector2(x, y) * 8.0
			var l := map.letter(c)
			if map.is_wall(c):
				draw_rect(Rect2(at, Vector2(8, 8)), ink[1])
				draw_rect(Rect2(at, Vector2(7, 3)), ink[9])
				draw_rect(Rect2(at + Vector2(0, 4), Vector2(3, 3)), ink[9])
				draw_rect(Rect2(at + Vector2(4, 4), Vector2(4, 3)), ink[9])
				continue
			var n := level.thing_at(c)
			if n and l == "%": # keeps its secret up here as well
				draw_rect(Rect2(at, Vector2(8, 8)), ink[1])
				draw_rect(Rect2(at, Vector2(7, 3)), ink[9])
				draw_rect(Rect2(at + Vector2(0, 4), Vector2(3, 3)), ink[9])
				draw_rect(Rect2(at + Vector2(4, 4), Vector2(4, 3)), ink[9])
			elif n and _pictures.has(l):
				if n is Door and n.is_open:
					_put(at, l, 8)
				elif n is Chest and n.is_open:
					_put(at, l, 8)
				elif l != "E" or fmod(_t, 0.8) < 0.5:
					_put(at, l)
			elif l == "~":
				_put(at, "~", 9 if (x + y + int(_t * 2.0)) % 2 else 1)
			else:
				draw_rect(Rect2(at + Vector2(3, 3), Vector2(1, 1)), ink[8])
	# What moves is drawn where it is, a whole square at a time.
	for g in map.get_children():
		if g is Pickup and not g.is_queued_for_deletion() and not level.things.values().has(g):
			_put(from + Vector2(map.cell_at(g.global_position)) * 8.0, "*")
	for b: Creep in get_tree().get_nodes_in_group("creep"):
		var at := from + Vector2(b.cell) * 8.0
		draw_rect(Rect2(at, Vector2(8, 8)), ink[0])
		_put(at, ("c" if b.awake else "o") if b.hides else "r")
	var p := Kit.player() as Node3D
	if p:
		var at := from + Vector2(map.cell_at(p.global_position)) * 8.0
		draw_rect(Rect2(at, Vector2(8, 8)), ink[1] if fmod(_t, 0.5) < 0.25 else ink[0])
		_put(at, "player")
		var ahead: Vector3 = -p.global_basis.z
		draw_rect(Rect2(at + Vector2(3, 3) + Vector2(ahead.x, ahead.z).round() * 6.0, Vector2(2, 2)), ink[14])
		if p._swing < 0.3: # the whip
			for i in 4:
				draw_rect(Rect2(at + Vector2(3, 3) + Vector2(ahead.x, ahead.z) * (8.0 + i * 3.0), Vector2(2, 1)), ink[12])
