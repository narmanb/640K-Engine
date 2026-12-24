extends KitScreen
## Which button does what, for whatever is being held, and then the tips.

signal over

var _rows: Array = []
var _tips: Array = []        ## pages of lines
var page := 0

func enter() -> void:
	if InputMap.has_action("left"):
		_rows.append(["MOVE", "move"])
	if Kit.info.look_around:
		_rows.append(["LOOK AROUND", "look"])
	for c in Kit.info.controls:
		if c and c.help != "":
			_rows.append([c.help, c.action])
	_rows.append(["PAUSE", "pause"])
	_rows = _rows.slice(0, 9)
	var lines := PackedStringArray()
	for q in Kit.info.how_to_play.split("\n", false):
		var w := ui.wrap(Pad.fill(KitUi.plain(q)), 232)
		if lines.size() + w.size() > 13:
			_tips.append(lines)
			lines = PackedStringArray()
		lines.append_array(w)
		lines.append("")
	if lines.size():
		_tips.append(lines)

func tick(_dt: float, front: bool) -> void:
	if not front or t < 0.15:
		return
	if Pad.hit("kit_left") and page > 0:
		page -= 1
		Sfx.play("page")
	elif back():
		over.emit()
	elif ok() or ui.tap != Vector2.INF or (Pad.hit("kit_right") and page < _tips.size()):
		Sfx.play("page")
		page += 1
		if page > _tips.size():
			page -= 1
			over.emit()

func draw() -> void:
	var top := ui.H / 2 - 90
	ui.window(26, top, 268, 180, "HOW TO PLAY")
	if page == 0:
		for i in _rows.size():
			var y := top + 21 + i * 16
			ui.text(44, y + 2, ui.cut(_rows[i][0], 120), 26, {"shadow": 0})
			var s := Pad.name_of(_rows[i][1])
			ui.cap(276 - ui.width(s) - 6, y, s)
	else:
		for i in _tips[page - 1].size():
			ui.text(44, top + 21 + i * 10, _tips[page - 1][i], 43)
	ui.text(160, top + 164, "MORE" if page < _tips.size() else "GOT IT", 31 if fmod(ui.t, 0.8) < 0.5 else 30, {"align": 1})
