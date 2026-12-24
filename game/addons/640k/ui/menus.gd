extends RefCounted
## The menus every game needs: options, and boxes that ask or tell.

static func options() -> KitMenu:
	var s := Save.settings
	var keep := Save.set_setting
	var level_row := func(name: String, key: String, note: String) -> Dictionary:
		return {"text": name, "note": note, "value": func(): return float(s[key]), "turn": func(d): keep.call(key, clampf(snappedf(s[key] + d * 0.1, 0.1), 0.0, 1.0))}
	var flag := func(name: String, key: String, yes: String, no: String, note: String) -> Dictionary:
		return {"text": name, "note": note, "value": func(): return yes if s[key] else no, "turn": func(_d): keep.call(key, not s[key])}
	var percent := func(name: String, key: String, low: float, high: float, note: String) -> Dictionary:
		return {"text": name, "note": note, "value": func(): return "%d%%" % roundi(s[key] * 100), "turn": func(d): keep.call(key, clampf(snappedf(s[key] + d * 0.1, 0.1), low, high))}
	var rows := [level_row.call("MUSIC", "music", "How loud the tune is."), level_row.call("SOUND", "sound", "How loud everything else is.")]
	if Look.modes.size() > 1:
		rows.append({"text": "VIDEO CARD", "note": "How many colors you could afford.", "value": func(): return Look.modes[Look.mode].name, "turn": func(d): keep.call("video", wrapi(Look.mode + d, 0, Look.modes.size()))})
	rows.append(percent.call("BRIGHTNESS", "bright", 0.7, 1.8, "For dark dungeons and sunny rooms."))
	rows.append(flag.call("SCREEN", "sharp", "%d X %d" % [Kit.stage.w * 2, Kit.stage.h * 2], "%d X %d" % [Kit.stage.w, Kit.stage.h], "Showing off costs extra."))
	rows.append(flag.call("CRT GLASS", "crt", "ON", "OFF", "Scan lines and a gentle bulge."))
	if not OS.has_feature("mobile"):
		rows.append(flag.call("FULL SCREEN", "fullscreen", "ON", "OFF", "Fill the whole monitor."))
	if Kit.info.look_around:
		rows.append(percent.call("LOOKING SPEED", "look_speed", 0.3, 2.0, "For the stick, the mouse or a finger."))
		rows.append(flag.call("LEFT AND RIGHT", "flip_x", "SWAPPED", "NORMAL", "Which way looking goes."))
		rows.append(flag.call("UP AND DOWN", "flip_y", "SWAPPED", "NORMAL", "Which way looking goes."))
		if not OS.has_feature("mobile"):
			rows.append(flag.call("MOUSE LOOK", "mouse", "ON", "OFF", "Move the mouse to look around."))
	rows.append(flag.call("RUMBLE", "rumble", "ON", "OFF", "Controllers and phones that buzz."))
	if DisplayServer.is_touchscreen_available():
		rows.append(percent.call("TOUCH BUTTONS", "touch_size", 0.7, 1.4, "How big the buttons on the glass are."))
	rows.append_array(Kit.more_options)
	rows.append({"text": "DONE", "go": Kit.shut, "note": "That will do."})
	var step := mini(13, 154 / rows.size())
	var h := 36 + rows.size() * step
	var m := KitMenu.new("OPTIONS", rows, Rect2(42, Kit.stage.h / 2 - h / 2, 236, h))
	m.foot = 1
	m.step = step
	m.on_back = Kit.shut
	return m

static func ask(title: String, words: String, rows: Array) -> KitMenu:
	var lines := Kit.ui.wrap(Pad.fill(words), 180) if words != "" else PackedStringArray()
	var h := 38 + lines.size() * 10 + rows.size() * 13
	var m := Ask.new(title, rows, Rect2(58, Kit.stage.h / 2 - h / 2, 204, h))
	m.words = lines
	return m

class Ask extends KitMenu:
	var words := PackedStringArray()
	func row_y(i: int) -> float:
		return box.end.y - 14 - rows.size() * step + i * step
	func draw() -> void:
		super.draw()
		for i in words.size():
			ui.text(160, box.position.y + 23 + i * 10, words[i], 43, {"align": 1})
