extends KitScreen
## A short, skippable pretend start-up. Its words come from game.tres.

signal over

var _lines: Array = []       ## [when, words, colour, sound]
var _memory := -1            ## which line counts up
var _typing := 0.0           ## when the typing starts
var _done := false
var _said := {}
var _typed := 0
var _command := ""

func enter() -> void:
	ui.stage.fade = 0.0
	var at := 0.15
	_lines.append([at, "%s SYSTEMS" % Kit.info.maker if Kit.info.maker else "", 15, ""])
	for s in Kit.info.boot_lines:
		at += 0.2
		if s.strip_edges().to_upper().begins_with("MEMORY") and _memory < 0:
			_memory = _lines.size()
			_lines.append([at, "MEMORY ......... ", 7, ""])
			at += 0.85
		else:
			_lines.append([at, s, 7, "key_click" if at > 0.9 else ""])
	_typing = at + 1.0
	_command = Kit.info.command

func tick(_dt: float, front: bool) -> void:
	for i in _lines.size():
		if t > _lines[i][0] and not _said.has(i):
			_said[i] = true
			if _lines[i][3] != "":
				Sfx.play(_lines[i][3])
	if _memory >= 0:
		var k: float = t - _lines[_memory][0]
		if k > 0.0 and k < 0.75 and fmod(k, 0.07) < 0.02:
			Sfx.play("tick", 0.6, null, -8.0)
	if t > _typing - 0.8 and not _said.has("beep"):
		_said["beep"] = true
		Sfx.play("post")
	var n := clampi(int((t - _typing) / 0.09), 0, _command.length())
	if n > _typed:
		_typed = n
		Sfx.play("key_click", randf_range(0.9, 1.1))
	var ran := _typing + _command.length() * 0.09 + 0.25
	if t > ran and not _said.has("disk"):
		_said["disk"] = true
		Sfx.play("disk")
	if not _done and (t > ran + 1.0 or (front and t > 0.2 and (ui.any_key or ok()))):
		_done = true
		over.emit()

func draw() -> void:
	ui.box(0, 0, 320, ui.H, 0)
	for i in _lines.size():
		if t < _lines[i][0]:
			break
		var s: String = _lines[i][1]
		if i == _memory:
			var k := clampf((t - _lines[i][0]) / 0.75, 0, 1)
			s += "%05dK%s" % [int(k * 640), " OK" if k >= 1.0 else ""]
		ui.text(8, 8 + i * 11, ui.cut(s, 260), _lines[i][2])
	# the sticker everyone's computer had
	for k in 5:
		ui.box(272 + k, 8 + k * 5, 36, 5, [12, 14, 10, 11, 9][k])
	var y := 8 + _lines.size() * 11 + 11
	var here := "C:\\GAMES>"
	if t > _typing - 0.5:
		ui.text(8, y, here + _command.left(_typed), 7)
		if fmod(t, 0.4) < 0.2:
			ui.box(9 + ui.width(here + _command.left(_typed)), y + 7, 5, 1, 7)
