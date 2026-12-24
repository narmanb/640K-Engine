class_name KitUi
extends Control
## The menus and messages, drawn straight into the 320x200 picture: a box of
## parts made of riveted metal, and a stack of screens that use them. Make your
## own screen by extending KitScreen; its draw() can use everything under "the
## kit" below, with colours counted from the list FULL.

const W := 320
## 0-15 the old sixteen, 16-21 brass, 22-26 steel, 27-31 lamps, 32-35 green
## glass, 36-39 dusk, 40-43 warm skin, 44-47 dark blues.
static var FULL: Array[Color] = _pal(["000000", "0000aa", "00aa00", "00aaaa", "aa0000", "aa00aa", "aa5500", "aaaaaa", "555555", "5555ff", "55ff55", "55ffff", "ff5555", "ff55ff", "ffff55", "ffffff",
	"2a1c30", "4a3040", "7a5048", "a87850", "d8a868", "f8dca0", "1c2434", "38485c", "5c7488", "8ca4b4", "c4d8e0", "3a0c10", "801c18", "ff3020", "ff8838", "ffc850",
	"0c2028", "104838", "28a068", "88f0a0", "180c30", "38206c", "6c40b0", "b080f0", "ec7014", "985034", "eeb180", "ffe0ba", "101018", "282838", "101c40", "2c5098"])
## The colours in use. Snapping works for sixteen well-chosen ones, but the old
## cards need each colour picked by hand or words and lamps run into each other.
static var PAL: Array[Color] = FULL
const EGA := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 0, 4, 6, 6, 14, 14, 0, 8, 8, 7, 15, 0, 4, 12, 12, 14, 0, 0, 2, 10, 1, 5, 5, 11, 12, 6, 14, 15, 0, 8, 1, 9]
const CGA := [0, 0, 11, 11, 13, 13, 13, 15, 0, 11, 11, 11, 13, 13, 15, 15, 0, 0, 13, 11, 15, 15, 0, 0, 11, 11, 15, 0, 13, 13, 15, 15, 0, 0, 11, 11, 0, 13, 13, 11, 13, 13, 15, 15, 0, 0, 0, 11]
const SEGS := [0b1110111, 0b0010010, 0b1011101, 0b1011011, 0b0111010, 0b1101011, 0b1101111, 0b1010010, 0b1111111, 0b1111011]

var H := 200                 ## 240 with square pixels
const Stage := preload("res://addons/640k/core/stage.gd")
var stage: Stage
var font: Font
var screens: Array = []
var t := 0.0
var tap := Vector2.INF       ## where the screen was pressed this frame
var point := Vector2.INF     ## where the mouse is
var drag := Vector2.ZERO
var pressing := false
var moved := false          ## the pointer moved this frame
var freeze := false         ## tests stop the animations with this
var any_key := false
var _held := {}
var _card := 0
var _mesh: ImageTexture      ## two by two chequers

static func _pal(a: Array) -> Array[Color]:
	var o: Array[Color] = []
	for h in a:
		o.append(Color(h))
	return o

func _ready() -> void:
	H = stage.h
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://addons/640k/font/dos.fnt")
	material = Look.flat
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var i := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	i.set_pixel(0, 0, Color.WHITE)
	i.set_pixel(1, 1, Color.WHITE)
	_mesh = ImageTexture.create_from_image(i)
	refresh_mode()

func refresh_mode() -> void:
	if _card == Look.sizes:
		return
	_card = Look.sizes
	PAL = FULL
	if _card <= 16 and Look.modes[Look.mode].resource_path.get_file() in ["ega.tres", "cga.tres"]:
		PAL = []
		for i in (EGA if _card > 4 else CGA):
			PAL.append(FULL[i])

# ---- the stack ------------------------------------------------------------------
func open(s: KitScreen) -> KitScreen:
	s.ui = self
	s.fresh = true
	screens.append(s)
	s.enter()
	return s

func close(s: KitScreen) -> void:
	screens.erase(s)
	s.leave()

func clear() -> void:
	for s in screens.duplicate():
		close(s)

func top() -> KitScreen:
	return screens.back() if screens.size() else null

func _process(dt: float) -> void:
	t += dt
	refresh_mode()
	var a := top()
	for s in screens.duplicate():
		if s.fresh: # the press that opened it must not also be its first one
			s.fresh = false
			continue
		s.t += dt
		s.tick(dt, s == a and s == top())
	tap = Vector2.INF
	any_key = false
	moved = false
	drag = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	for s in screens:
		s.draw()

# ---- controls for menus -----------------------------------------------------------
## The picture is a world of its own, so Kit passes events on by hand.
func take(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		point = to_ui(e.position)
		moved = true
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			drag += e.relative / stage.screen_rect.size * Vector2(W, H)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			pressing = e.pressed
			if e.pressed:
				tap = to_ui(e.position)
				any_key = true
	elif e is InputEventScreenTouch:
		pressing = e.pressed
		if e.pressed:
			tap = to_ui(e.position)
			point = tap
			any_key = true
	elif e is InputEventScreenDrag:
		drag += e.relative / stage.screen_rect.size * Vector2(W, H)
	elif (e is InputEventKey or e is InputEventJoypadButton) and e.pressed and not e.is_echo():
		any_key = true

func to_ui(p: Vector2) -> Vector2:
	return stage.to_picture(p)

## True on the first press and then again and again while held, for menus.
func nudge(a: String, dt: float) -> bool:
	# A quick tap can be over before the next picture is drawn, and still counts.
	if Pad.hit(a) and not _held.has(a):
		_held[a] = dt
		return true
	if not Input.is_action_pressed(a):
		_held.erase(a)
		return false
	var was: float = _held.get(a, -1.0)
	_held[a] = maxf(was, 0.0) + dt
	if was < 0:
		return true
	return was > 0.36 and fmod(was, 0.09) > fmod(_held[a], 0.09)

# ---- the kit ------------------------------------------------------------------------
func box(x: float, y: float, w: float, h: float, c: int) -> void:
	draw_rect(Rect2(x, y, w, h), PAL[c])

func tint(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)

## A chequered veil: the honest way to darken a picture with few colours.
func veil(x := 0.0, y := 0.0, w := 320.0, h := 240.0, c := 0) -> void:
	draw_texture_rect(_mesh, Rect2(x, y, w, h), true, PAL[c])

const ODD := {"ø": "o", "Ø": "O", "ß": "ss", "æ": "ae", "Æ": "AE", "œ": "oe", "Œ": "OE", "ł": "l", "Ł": "L", "đ": "d", "Đ": "D", "ð": "d", "þ": "th", "Þ": "Th", "ı": "i",
	"“": "\"", "”": "\"", "„": "\"", "«": "\"", "»": "\"", "‘": "'", "’": "'", "–": "-", "—": "-", "…": "...", "×": "x", "\u00a0": " "}

## The letters only cover plain English. Give the others the nearest thing.
static func plain(s: String) -> String:
	var odd := false
	for i in s.length():
		odd = odd or s.unicode_at(i) > 126
	if not odd:
		return s
	for k in ODD:
		s = s.replace(k, ODD[k])
	var out := ""
	for ch in TextServerManager.get_primary_interface().strip_diacritics(s):
		out += ch if ch.unicode_at(0) < 127 else "?"
	return out

func width(s: String) -> int:
	return int(font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)

## o: align 0 left, 1 middle, 2 right; shadow colour; outline colour; big scale.
func text(x: float, y: float, s: String, c := 15, o := {}) -> void:
	var k: int = o.get("big", 1)
	var al: int = o.get("align", 0)
	if al:
		x -= width(s) * k * (0.5 if al == 1 else 1.0)
	x = roundf(x); y = roundf(y)
	if k > 1:
		draw_set_transform(Vector2(x, y), 0, Vector2(k, k))
		x = 0; y = 0
	var base := Vector2(x, y + 7)
	if o.has("outline"):
		for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			draw_string(font, base + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, PAL[o.outline])
	if o.has("shadow"):
		draw_string(font, base + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, PAL[o.shadow])
	draw_string(font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, PAL[c])
	if k > 1:
		draw_set_transform(Vector2.ZERO)

## As much of a line as fits.
func cut(s: String, w: int) -> String:
	if width(s) <= w:
		return s
	while s != "" and width(s + "...") > w:
		s = s.left(-1)
	return s.strip_edges() + "..."

## Break text into lines no wider than w.
func wrap(s: String, w: int) -> PackedStringArray:
	var out := PackedStringArray()
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" "):
			var trial := word if line == "" else line + " " + word
			if width(trial) > w and line != "":
				out.append(line)
				line = word
			else:
				line = trial
		out.append(line)
	return out

func rivet(x: float, y: float) -> void:
	box(x, y, 3, 3, 17)
	box(x, y, 2, 2, 20)
	box(x, y, 1, 1, 21)

## Riveted brass plate.
func plate(x: float, y: float, w: float, h: float, rivets := true, scuffs := true) -> void:
	box(x + 1, y, w - 2, h, 0); box(x, y + 1, w, h - 2, 0)
	box(x + 1, y + 1, w - 2, h - 2, 18)
	box(x + 1, y + 1, w - 2, 1, 20); box(x + 1, y + 1, 1, h - 2, 19)
	box(x + 1, y + h - 2, w - 2, 1, 17); box(x + w - 2, y + 2, 1, h - 3, 17)
	# a few old scratches, always in the same places
	var s := int(x * 7 + y * 13 + w * 3)
	for i in (int(w * h / 420.0) + 1 if scuffs else 0):
		var a := (s * (i + 3) * 37) % maxi(1, int(w) - 16)
		var b := (s * (i + 5) * 53) % maxi(1, int(h) - 8)
		var l := 3 + (s + i * 5) % 6
		box(x + 6 + a, y + 4 + b, l, 1, 19 if i % 2 else 17)
	if rivets:
		for q in [Vector2(x + 3, y + 3), Vector2(x + w - 6, y + 3), Vector2(x + 3, y + h - 6), Vector2(x + w - 6, y + h - 6)]:
			rivet(q.x, q.y)

## Sunken dark readout.
func glass(x: float, y: float, w: float, h: float, c := 44) -> void:
	box(x, y, w, h, c)
	box(x - 1, y - 1, w + 2, 1, 16); box(x - 1, y - 1, 1, h + 2, 16)
	box(x - 1, y + h, w + 2, 1, 20); box(x + w, y - 1, 1, h + 2, 19)
	box(x + 1, y + 1, 3, 1, 45)

func window(x: float, y: float, w: float, h: float, title := "") -> void:
	box(x + 3, y + 3, w, h, 0)
	plate(x, y, w, h, true, false)
	glass(x + 7, y + (17 if title != "" else 8), w - 14, h - (25 if title != "" else 16), 36)
	if title != "":
		text(x + w / 2.0, y + 6, title, 21, {"align": 1, "shadow": 16})

## Seven-segment digits. Unlit segments stay faintly visible.
func digits(x: float, y: float, s: String, small := false, on := 29, off := 27) -> void:
	var w := 5 if small else 7
	var h := 9 if small else 11
	var m := h / 2
	for ch in s:
		var bits := 0
		if ch >= "0" and ch <= "9":
			bits = SEGS[int(ch)]
		elif ch == "-":
			bits = 0b0001000
		var r := [[1, 0, w - 2, 1], [0, 1, 1, m - 1], [w - 1, 1, 1, m - 1], [1, m, w - 2, 1], [0, m + 1, 1, m - 1], [w - 1, m + 1, 1, m - 1], [1, h - 1, w - 2, 1]]
		for i in 7:
			var q: Array = r[i]
			box(x + q[0], y + q[1], q[2], q[3], on if bits & (64 >> i) else off)
		x += w + 2

func bulb(x: float, y: float, lit: bool, c := 0) -> void:
	box(x + 1, y, 5, 7, 16); box(x, y + 1, 7, 5, 16)
	var a: int = [30, 34][c]
	box(x + 1, y + 1, 5, 5, a if lit else 28 - c * -5)
	if lit:
		box(x + 2, y + 2, 3, 3, [31, 35][c]); box(x + 2, y + 2, 1, 1, 15)
	else:
		box(x + 2, y + 2, 1, 1, 18)

## A button cap with a letter on it.
func cap(x: float, y: float, s: String) -> int:
	var w := width(s) + 6
	box(x, y, w, 11, 0); box(x + 1, y + 1, w - 2, 9, 24); box(x + 1, y + 1, w - 2, 1, 26); box(x + 1, y + 9, w - 2, 1, 23)
	if _card <= 4:
		text(x + 3, y + 2, s, 0)
	else:
		text(x + 3, y + 2, s, 15, {"shadow": 22})
	return w
