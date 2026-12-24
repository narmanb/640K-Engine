class_name KitMenu
extends KitScreen
## A list of choices in a riveted window. Kit.menu() makes one without fuss.
## Rows are dictionaries:
## text, go (Callable), and for settings: value (Callable), turn (Callable(dir)).
## note is shown at the foot when the row is picked; off greys it out.

var title := ""
var rows: Array = []
var at := 0
var box := Rect2(80, 60, 160, 90)
var step := 13
var on_back := Callable()
var framed := true
var foot := 0            ## lines kept free at the bottom for notes

func _init(name := "", list: Array = [], r := Rect2()) -> void:
	title = name
	rows = list
	if r.size.x > 0:
		box = r

func row_y(i: int) -> float:
	var room := box.size.y - (25 if title != "" else 16) - foot * 10
	return box.position.y + (17 if title != "" else 8) + (room - rows.size() * step) / 2.0 + i * step

func enter() -> void:
	while rows.size() and rows[at].get("off", false):
		at = (at + 1) % rows.size()

func _move(d: int) -> void:
	for k in rows.size():
		at = wrapi(at + d, 0, rows.size())
		if not rows[at].get("off", false):
			break
	Sfx.play("menu_move")

func _choose() -> void:
	var r: Dictionary = rows[at]
	if r.get("off", false):
		Sfx.play("locked")
	elif r.has("turn"):
		r.turn.call(1)
		Sfx.play("menu_move")
	elif r.has("go"):
		Sfx.play("menu_ok")
		r.go.call()

func tick(dt: float, front: bool) -> void:
	if not front or t < 0.12 or rows.is_empty():
		return
	if ui.nudge("kit_down", dt):
		_move(1)
	elif ui.nudge("kit_up", dt):
		_move(-1)
	for d in [["kit_left", -1], ["kit_right", 1]]:
		if ui.nudge(d[0], dt) and rows[at].has("turn"):
			rows[at].turn.call(d[1])
			Sfx.play("menu_move")
	# mouse and finger
	for i in rows.size():
		var r := Rect2(box.position.x + 8, row_y(i) - 2, box.size.x - 16, step)
		if rows[i].get("off", false):
			continue
		if ui.moved and at != i and r.has_point(ui.point):
			at = i
		if ui.tap != Vector2.INF and r.has_point(ui.tap):
			at = i
			if rows[i].has("turn"):
				rows[i].turn.call(-1 if ui.tap.x < r.get_center().x + r.size.x * 0.18 else 1)
				Sfx.play("menu_move")
			else:
				_choose()
			return
	var beside := Pad.device == "touch" and ui.tap != Vector2.INF and not box.grow(4).has_point(ui.tap)
	if Pad.hit("kit_ok"):
		_choose()
	elif (back() or beside) and on_back.is_valid():
		Sfx.play("menu_back")
		on_back.call()

func draw() -> void:
	if framed:
		ui.window(box.position.x, box.position.y, box.size.x, box.size.y, title)
	for i in rows.size():
		var r: Dictionary = rows[i]
		var y := row_y(i)
		var on := i == at
		var c := 23 if r.get("off", false) else (14 if on else 26)
		var x := box.position.x + 22
		if on:
			ui.tint(box.position.x + 8, y - 2, box.size.x - 16, step - 1, KitUi.PAL[37])
			_nut(box.position.x + 14, y + 3)
		if r.has("value"):
			ui.text(x, y, r.text, c, {"shadow": 0})
			var v = r.value.call()
			if v is float:
				_bar(box.position.x + box.size.x - 64, y, v, on)
			else:
				ui.text(box.position.x + box.size.x - 13, y, str(v), 31 if on else 20, {"align": 2, "shadow": 0})
		else:
			ui.text(x, y, r.text, c, {"shadow": 0})
	if foot and rows.size() and rows[at].has("note"):
		var lines := ui.wrap(rows[at].note, int(box.size.x) - 26)
		for k in lines.size():
			ui.text(box.position.x + box.size.x / 2, box.position.y + box.size.y - 8 - foot * 10 + k * 10 - 1, lines[k], 39, {"align": 1})

## The pointer is a hex nut that turns.
func _nut(x: float, y: float) -> void:
	var a := ui.t * 3.0
	var p := PackedVector2Array()
	for k in 6:
		p.append(Vector2(x, y) + Vector2(cos(a + k * TAU / 6), sin(a + k * TAU / 6)) * 4.4)
	ui.draw_colored_polygon(p, KitUi.PAL[31])
	ui.box(x - 1, y - 1, 3, 3, 17)

func _bar(x: float, y: float, v: float, on: bool) -> void:
	for k in 10:
		var lit := v * 10.0 > k + 0.4
		ui.box(x + k * 5, y + 7 - k * 0.6, 4, 1 + k * 0.6, (31 if on else 20) if lit else 17)
