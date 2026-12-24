extends KitScreen
## The name of the game over a picture, a scene or stars.

signal ready_for_menu

var _asked := false
var _y := -60.0
var _speed := 0.0
var _hits := 0

func _init(land_now := false) -> void:
	if land_now:
		_y = 0.0
		_hits = 9

func enter() -> void:
	ui.stage.fade = 0.0
	Music.play(Kit.info.title_music)

func tick(dt: float, front: bool) -> void:
	ui.stage.fade = move_toward(ui.stage.fade, 1.0, dt * 2.0)
	if _hits < 4:
		if front and t > 0.1 and (ui.any_key or ok()):
			_hits = 9
			_y = 0.0
			return
		_speed += 700.0 * dt
		_y += _speed * dt
		if _y >= 0.0:
			_y = 0.0
			_hits += 1
			_speed *= -0.36
			Sfx.play("slam" if _hits == 1 else "land", 1.0, null, -4.0 * _hits)
	elif not _asked:
		_asked = true
		ready_for_menu.emit()

func draw() -> void:
	var info := Kit.info
	if info.title_picture:
		ui.draw_texture_rect(info.title_picture, Rect2(0, 0, 320, ui.H), false)
	elif info.title_scene == "":
		ui.box(0, 0, 320, ui.H, 44)
		for i in 90: # stars coming closer
			var a := fmod(i * 2.39996, TAU)
			var far := pow(fposmod(i * 0.6180339 - t * 0.12, 1.0), 2.0) + 0.04
			var r := 14.0 / far
			var x := 160 + cos(a) * r
			var y := ui.H / 2.0 + sin(a) * r * 0.8
			if x > 0 and x < 319 and y > 0 and y < ui.H - 1:
				ui.box(floorf(x), floorf(y), 1 if far > 0.25 else 2, 1, 24 if far > 0.6 else (26 if far > 0.25 else 15))
	if not info.show_title:
		return
	var size := 4
	while size > 1 and ui.width(info.title) * size > 304:
		size -= 1
	var lines := ui.wrap(info.title, 304 / size)
	for i in lines.size():
		var y := 16 + _y + i * (size * 9)
		for d in size: # solid letters: a few copies, one below the other
			ui.text(160, y + size + 1 - d, lines[i], 16 if d == 0 else 28, {"align": 1, "big": size})
		ui.text(160, y, lines[i], 31, {"align": 1, "big": size, "outline": 0} if size == 1 else {"align": 1, "big": size})
	if _hits >= 4 and info.subtitle != "":
		ui.text(160, 20 + lines.size() * size * 9, info.subtitle, 26, {"align": 1, "outline": 0})
