extends KitScreen
## Words to read, a page at a time: the story, a letter, an ending.

signal over

var title := ""
var pages: Array = []        ## each a list of lines
var at := 0
var plain := false           ## white on black, filling the screen, instead of a window
var _from := 0.0
var _box := Rect2()

## An empty line in the words starts a new page.
func _init(name: String, words: String, on_black := false) -> void:
	title = name
	plain = on_black
	pages = [words]

func enter() -> void:
	var words: String = Pad.fill(KitUi.plain(pages[0])).replace("\r", "")
	pages = []
	var tall := 3
	for part in words.split("\n\n", false):
		var lines := ui.wrap(part.strip_edges(), 232)
		while lines.size() > 12: # too much for one page
			pages.append(lines.slice(0, 12))
			lines = lines.slice(12)
		pages.append(lines)
	if pages.is_empty():
		pages = [PackedStringArray([""])]
	for p in pages:
		tall = maxi(tall, p.size())
	var h := 52 + tall * 10
	_box = Rect2(30, ui.H / 2 - h / 2, 260, h)

func shown() -> int:
	return int((t - _from) * (70.0 if plain else 400.0))

func tick(_dt: float, front: bool) -> void:
	if not front or t < 0.15:
		return
	if plain and shown() < _letters() and fmod(t, 0.09) < 0.017:
		Sfx.play("tick", 0.8, null, -16.0)
	if not (ok() or back() or ui.tap != Vector2.INF):
		return
	if shown() < _letters():
		_from = -999.0
		return
	at += 1
	_from = t
	Sfx.play("page")
	if at >= pages.size():
		at = pages.size() - 1
		over.emit()

func _letters() -> int:
	var n := 0
	for l in pages[at]:
		n += l.length()
	return n

func draw() -> void:
	if plain:
		ui.box(0, 0, 320, ui.H, 0)
	else:
		ui.window(_box.position.x, _box.position.y, _box.size.x, _box.size.y, title)
	var left := shown()
	var y := _box.position.y + 25
	for l in pages[at]:
		ui.text(44, y, l.left(maxi(0, left)), 43 if plain else 26, {"shadow": 0})
		left -= l.length()
		y += 10
	if left > 0 and fmod(ui.t, 0.8) < 0.5:
		ui.text(160, _box.end.y - 17, "MORE" if at + 1 < pages.size() else "OK", 31, {"align": 1})
