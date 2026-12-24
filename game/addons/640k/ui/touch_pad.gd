extends Control
## Buttons on the glass for phones and tablets: the casing of a scrap-metal
## handheld, down both sides of the picture. Each finger keeps its own job.
## The buttons are the controls in game.tres that have a label; pressing one
## presses that action, exactly as a key would.

const STICK := 23.0                  ## how far the stick leans, in fat pixels
const Stage := preload("res://addons/640k/core/stage.gd")
var stage: Stage
var ui: KitUi
var big := 1.0                       ## the size setting
var playing := false                 ## in the world, not in a menu
var buttons := {}                    ## action -> its GameControl
var stick := true                    ## the game has something to steer
var font: Font

var _u := 4.0                        ## one fat pixel, in real ones
var _spots := {}                     ## name -> [centre, radius] in real pixels
var _home := Vector2.ZERO
var _left := 0.0                     ## what a camera hole takes off the left side
var _room := false                   ## the controls fit beside the picture
var _stick_at := Vector2.ZERO
var _lean := Vector2.ZERO
var _fingers := {}                   ## index -> {job, from}
var _down := {}                       ## what the fingers are pressing
var _discs := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	font = load("res://addons/640k/font/dos.fnt")
	visible = false
	for c in Kit.info.controls:
		if c and c.label != "" and InputMap.has_action(c.action):
			buttons[c.action] = c

func showing() -> bool:
	return Pad.device == "touch"

func _process(_dt: float) -> void:
	visible = showing()
	if not visible:
		if _fingers.size():
			release()
		return
	_layout()
	queue_redraw()

func _layout() -> void:
	var win := get_viewport_rect().size
	_u = win.y / 200.0
	# Keep clear of camera holes and rounded corners.
	if OS.has_feature("mobile"):
		var safe := Rect2(DisplayServer.get_display_safe_area()).intersection(Rect2(Vector2.ZERO, win))
		if safe.size.x > win.x * 0.7 and safe.size.y > win.y * 0.7:
			win = safe.end
			_left = safe.position.x
	var bar := stage.screen_rect.position.x
	var k := _u * big
	_room = bar / _u > 78.0 * big
	for n in buttons:
		_spots[n] = [win + buttons[n].spot * k, buttons[n].size * k]
	_spots["kit_pause"] = [Vector2(win.x - 15.0 * _u, 15.0 * _u), 10.0 * _u]
	_home = Vector2(clampf(bar * 0.5, _left + 36.0 * k, _left + 52.0 * k), win.y - 46.0 * k)

## Let go of everything: a menu opened, or the phone rang.
func release() -> void:
	_fingers.clear()
	_lean = Vector2.ZERO
	_apply_stick()
	for n in _down:
		Input.action_release(n)
	_down.clear()

func _button_at(q: Vector2) -> String:
	var best := ""
	var near := 1.3
	for n in _spots:
		if not (_way_out() if n == "kit_pause" else (playing or _room)):
			continue # not on show, so it must not get in the way of a menu
		var d: float = q.distance_to(_spots[n][0]) / _spots[n][1]
		if d < near:
			near = d
			best = n
	return best

## Is there anything for the pause bolt to do?
func _way_out() -> bool:
	return playing or (ui.top() is KitMenu and ui.top().on_back.is_valid())

func _press(n: String) -> void:
	_down[n] = true
	Input.action_press(n)
	if n != "kit_pause" and Save.settings.rumble and OS.has_feature("mobile"):
		Input.vibrate_handheld(12, 0.3)

func _let_go(n: String) -> void:
	if _down.erase(n):
		Input.action_release(n)

## Returns true when the event was for the casing, not the picture.
func take(e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		if _spots.is_empty():
			_layout()
		if e.pressed:
			var n := _button_at(e.position)
			if n != "":
				_fingers[e.index] = {"job": n}
				_press(n)
				return true
			if stick and playing and e.position.x < get_viewport_rect().size.x * 0.42 and e.position.y > get_viewport_rect().size.y * 0.22 or (stick and (playing or _room) and e.position.distance_to(_home) < STICK * 1.6 * _u):
				# The stick comes to the thumb.
				_fingers[e.index] = {"job": "stick"}
				_stick_at = e.position
				_lean = Vector2.ZERO
				return true
			_fingers[e.index] = {"job": "look" if playing else "ui"}
			return playing
		var f: Dictionary = _fingers.get(e.index, {})
		_fingers.erase(e.index)
		match f.get("job", ""):
			"stick":
				_lean = Vector2.ZERO
				_apply_stick()
				return true
			"look": return true
			"ui", "": return false
			_:
				_let_go(f.job)
				return true
	elif e is InputEventScreenDrag:
		var f: Dictionary = _fingers.get(e.index, {})
		match f.get("job", ""):
			"stick":
				var r := STICK * _u * big
				_lean = (e.position - _stick_at) / r
				if _lean.length() > 1.0:
					# Drag the base along so turning round never needs a long reach.
					if _lean.length() > 1.5:
						_stick_at = e.position - _lean.normalized() * r * 1.5
					_lean = _lean.normalized()
				_apply_stick()
				return true
			"look":
				if Kit.info.look_around:
					Pad.add_look(e.relative / get_viewport_rect().size.y * 3.6)
				return true
			"ui", "": return false
			_:
				# Rolling the thumb from one button to the next presses it.
				var n := _button_at(e.position)
				if n != "" and n != f.job:
					_let_go(f.job)
					f.job = n
					_press(n)
				return true
	return false

func _apply_stick() -> void:
	for q in [["left", -_lean.x], ["right", _lean.x], ["up", -_lean.y], ["down", _lean.y]]:
		for a in [q[0], "kit_" + q[0]]:
			if q[1] > (0.1 if a == q[0] else 0.6):
				if not _down.has(a) or a == q[0]:
					_down[a] = true
					Input.action_press(a, q[1])
			else:
				_let_go(a)

# ---- drawing, all in fat pixels ----------------------------------------------------
func _box(x: float, y: float, w: float, h: float, c: int, a := 1.0) -> void:
	draw_rect(Rect2(x * _u, y * _u, w * _u, h * _u), Color(KitUi.FULL[c], a))

func _draw() -> void:
	if _spots.is_empty():
		_layout()
	var win := get_viewport_rect().size
	var bar := stage.screen_rect.position.x
	var wide := bar / _u
	if wide > 6:
		_casing(0.0, wide, false)
		_casing(win.x / _u - wide, wide, true)
	var way_out := _way_out()
	if not playing and not _room:
		if way_out:
			_knob("kit_pause", 1.0)
		return
	var a := 1.0 if _room else 0.62
	var held := false
	for f in _fingers.values():
		held = held or f.job == "stick"
	var c := _stick_at if held else _home
	var r := STICK * big
	if stick:
		_disc(c, r + 5, [0, 16, 22, 23], a, true)
		_disc(c + _lean * r * _u * 0.8, r * 0.62, [27, 28, 29, 30], a)
	for n in buttons:
		_knob(n, a)
	if way_out:
		_knob("kit_pause", 1.0)

func _knob(n: String, a: float) -> void:
	var s: Array = _spots[n]
	var down: bool = _down.has(n)
	var cols: Array = GameControl.COLORS[buttons[n].color] if buttons.has(n) else [17, 18, 19, 20]
	var c: Vector2 = s[0] + (Vector2(0, _u * 1.5) if down else Vector2.ZERO)
	var r: float = s[1] / _u
	_disc(s[0] + Vector2(0, _u * 2.0), r + 1.5, [0, 0, 0, 16], a)
	_disc(c, r, cols, a, false, down)
	if n == "kit_pause":
		var x := roundf(c.x / _u)
		var y := roundf(c.y / _u)
		if playing:
			_box(x - 3, y - 4, 2, 8, 21); _box(x + 1, y - 4, 2, 8, 21)
		else: # in a menu it is the way back
			for i in 4:
				_box(x - 4 + i, y - 1 - i, 1, 2 + i * 2, 21)
			_box(x, y - 1, 5, 2, 21)
		return
	var k := _u * (1.0 if big < 1.25 else 1.25)
	var w := font.get_string_size(buttons[n].label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	draw_set_transform((c - Vector2(w * 0.5, 4.0) * k).round(), 0, Vector2(k, k))
	draw_string(font, Vector2(1, 8), buttons[n].label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(KitUi.FULL[0], a))
	draw_string(font, Vector2(0, 7), buttons[n].label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(KitUi.FULL[15], a))
	draw_set_transform(Vector2.ZERO)

## A round button painted once at low resolution and stretched.
func _disc(at: Vector2, r: float, cols: Array, a: float, hollow := false, down := false) -> void:
	var n := maxi(3, int(round(r)))
	var key := "%d|%s|%s|%s" % [n, cols, hollow, down]
	if not _discs.has(key):
		var i := Image.create_empty(n * 2, n * 2, false, Image.FORMAT_RGBA8)
		for y in n * 2:
			for x in n * 2:
				var q := Vector2(x + 0.5 - n, y + 0.5 - n) / n
				var d := q.length()
				if d > 1.0:
					continue
				var lit := (-q.y * 0.8 - q.x * 0.45) * (-1.0 if hollow or down else 1.0)
				var c: int = cols[2]
				if d > 1.0 - 1.4 / n:
					c = 0
				elif d > 1.0 - 3.4 / n:
					c = cols[3] if lit > 0.15 else cols[1]
				elif lit > 0.42 and (x + y) % 2 == 0:
					c = cols[3]
				elif lit < -0.4 and (x + y) % 2 == 0:
					c = cols[1]
				i.set_pixel(x, y, KitUi.FULL[c])
		_discs[key] = ImageTexture.create_from_image(i)
	draw_texture_rect(_discs[key], Rect2((at / _u - Vector2(n, n)).round() * _u, Vector2(n, n) * 2.0 * _u), false, Color(1, 1, 1, a))

func _casing(x: float, w: float, right: bool) -> void:
	_box(x, 0, w, 200, 22)
	_box(x, 0, w, 1, 24)
	# a brass trim against the picture
	var e := x if right else x + w - 3
	_box(e, 0, 3, 200, 18); _box(e + (0 if right else 1), 0, 1, 200, 20 if right else 17); _box(e + (2 if right else 0), 0, 1, 200, 16)
	for y in range(8, 200, 23):
		_box(e, y, 3, 3, 17); _box(e, y, 2, 2, 21)
	if w < 24:
		return
	# seams and scuffs
	_box(x + 3, 118 if right else 96, w - 7, 1, 0); _box(x + 3, 119 if right else 97, w - 7, 1, 23)
	for i in 9:
		_box(x + 4 + (i * 37) % int(w - 14), 6 + (i * 53) % 186, 2 + i % 4, 1, 23 if i % 2 else 0)
	if not right:
		for i in 6: # a speaker, or possibly a vent
			_box(x + w * 0.5 - 14, 14 + i * 5, 28, 2, 0); _box(x + w * 0.5 - 14, 16 + i * 5, 28, 1, 23)
	var word := (Kit.info.maker if not right else "640K").left(8)
	var long := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	if long > w - 8:
		return
	var mid := x + (w + (3 if right else -3) - long) * 0.5
	draw_set_transform(Vector2(mid * _u, (56 if not right else 38) * _u).round(), 0, Vector2(_u, _u))
	draw_string(font, Vector2(1, 8), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, KitUi.FULL[0])
	draw_string(font, Vector2(0, 7), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, KitUi.FULL[24])
	draw_set_transform(Vector2.ZERO)
