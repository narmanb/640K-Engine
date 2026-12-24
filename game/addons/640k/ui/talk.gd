extends Control
## Lines of text over the level: messages at the top, a hint at the bottom.

var ui: KitUi
var lines: Array = []        ## [words, seconds left]
var _hint := ""
var _hint_age := 9

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Look.flat

func clear() -> void:
	lines.clear()
	_hint = ""

func say(words: String, seconds: float) -> void:
	for l in lines:
		if l[0] == words:
			l[1] = seconds
			return
	lines.append([words, seconds])
	if lines.size() > 3:
		lines.pop_front()

func hint(words: String) -> void:
	_hint = words
	_hint_age = 0

func showing() -> String:
	return _hint if _hint_age < 4 else ""

func _process(dt: float) -> void:
	_hint_age += 1
	for l in lines.duplicate():
		l[1] -= dt
		if l[1] <= 0.0:
			lines.erase(l)
	visible = ui.top() == null
	queue_redraw()

func _draw() -> void:
	var y := 8.0
	for l in lines:
		for s in ui.wrap(KitUi.plain(l[0]), 290):
			_line(y, s, 15)
			y += 10
		y += 2
	if showing() != "" and Kit.playing():
		_line(ui.H * 0.64, KitUi.plain(_hint), 14)

func _line(y: float, s: String, c: int) -> void:
	var at := Vector2(roundf(160 - ui.width(s) / 2.0), roundf(y) + 7)
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]:
		draw_string(ui.font, at + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, KitUi.PAL[0])
	draw_string(ui.font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, KitUi.PAL[c])
