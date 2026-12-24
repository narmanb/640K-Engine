extends Node
## Tries out every part of the engine without a person: "npm test", or open this
## scene in Godot and press F6. Each function below that starts with "test_" is
## one test; check() says what must be true.
##
## Your own game can have its tests here too, or in another scene that extends
## this script.

var bad := 0
var good := 0
var _now := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Asking Godot to quit while it is still starting up is sometimes forgotten.
	for i in 3:
		await get_tree().process_frame
	Save.folder = "user://test_"
	Save.enabled = false
	Sfx.mute = true
	Music.mute = true
	Kit.setup()
	var want := OS.get_cmdline_user_args()
	for m in get_method_list():
		var n: String = m.name
		if n.begins_with("test_") and (want.is_empty() or n.trim_prefix("test_") in want):
			_now = n.trim_prefix("test_")
			var was := bad
			release_all()
			await call(n)
			print("%s %s" % ["ok    " if bad == was else "BAD   ", _now])
	print("RESULT %s: %d checks, %d bad" % ["FAIL" if bad else "PASS", good + bad, bad])
	get_tree().quit(1 if bad else 0)

# ---- helpers -------------------------------------------------------------------------------
func check(fine: bool, what: String) -> void:
	if fine:
		good += 1
	else:
		bad += 1
		print("FAIL %s: %s" % [_now, what])

func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
	await get_tree().process_frame

## Wait until something is true. False if it never was.
func until(what: Callable, longest := 600) -> bool:
	var t := Time.get_ticks_msec() # files load in real time, however fast the test runs
	var n := 0
	while n < longest or Time.get_ticks_msec() - t < 6000:
		if what.call():
			return true
		await get_tree().physics_frame
		n += 1
	return false

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func press(k: Key) -> void:
	key(k, true)
	await ticks(3)
	key(k, false)
	await ticks(3)

func finger(p: Vector2, down: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.pressed = down
	e.position = p
	Input.parse_input_event(e)
	await ticks(2)

func drag(p: Vector2, by: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	e.relative = by
	Input.parse_input_event(e)
	await ticks(2)

func release_all() -> void:
	Kit.touch.release()
	for a in InputMap.get_actions():
		Input.action_release(a)

func play(file: String, spot := "") -> void:
	Save.new_game()
	Kit.go(file, spot)
	await ticks(2)
	check(await until(func(): return Kit.playing()), "%s never started" % file)
	await ticks(5)

func put(p: Vector3, degrees := 0.0) -> void:
	Kit.player().global_position = p
	Kit.player().rotation.y = deg_to_rad(degrees)
	Kit.player().arrive()
	await ticks(3)

## What the front window is called.
func front() -> String:
	return Kit.ui.top().title if Kit.ui.top() is KitMenu else ("" if Kit.ui.top() == null else Kit.ui.top().get_script().resource_path.get_file())

const ROOM := "res://addons/640k/template/room.tscn"

# ---- the tests -------------------------------------------------------------------------------
func test_start() -> void:
	Kit.switch_on()
	check(front() == "boot.gd", "it starts with the start-up screen")
	await ticks(20)
	await press(KEY_ENTER)
	check(await until(func(): return front() == "title.gd"), "a key skips to the title")
	check(await until(func(): return Kit.ui.top() is KitMenu), "the menu comes up by itself")
	Kit.title(true)
	check(await until(func(): return Kit.ui.top() is KitMenu), "the menu comes up at once when asked")

func test_menus() -> void:
	Kit.title(true)
	await until(func(): return Kit.ui.top() is KitMenu)
	await ticks(12)
	var m: KitMenu = Kit.ui.top()
	for i in m.rows.size():
		if m.rows[i].text == "OPTIONS":
			while m.at != i:
				await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(front() == "OPTIONS", "OPTIONS opens")
	await ticks(12)
	m = Kit.ui.top()
	for i in m.rows.size():
		m.at = i
		if m.rows[i].has("turn") and m.rows[i].text != "FULL SCREEN":
			var before := str(m.rows[i].value.call())
			await press(KEY_RIGHT)
			check(str(m.rows[i].value.call()) != before, "%s changes to the right" % m.rows[i].text)
			await press(KEY_LEFT)
			check(str(m.rows[i].value.call()) == before, "%s changes back to the left" % m.rows[i].text)
		check(m.row_y(i) > m.box.position.y + 15 and m.row_y(i) + 8 < m.box.end.y - 16, "%s fits in the window" % m.rows[i].text)
	await press(KEY_ESCAPE)
	check(front() != "OPTIONS", "Esc shuts it")

func test_walk() -> void:
	await play(ROOM)
	var p := Kit.player()
	check(p.is_on_floor(), "the player stands on the floor")
	var from: Vector3 = p.global_position
	key(KEY_W, true)
	await ticks(30)
	key(KEY_W, false)
	var gone: Vector3 = p.global_position - from
	check(gone.z < -1.5 and absf(gone.x) < 0.1, "W walks forward: %.2v" % gone)
	await put(Vector3(0, 0, 0), 90)
	from = p.global_position
	key(KEY_UP, true)
	await ticks(30)
	key(KEY_UP, false)
	check(p.global_position.x - from.x < -1.5, "forward is where the player looks")
	from = p.rotation
	key(KEY_RIGHT, true)
	await ticks(20)
	key(KEY_RIGHT, false)
	check(p.rotation.y < from.y - 0.5, "the right arrow turns right")
	await put(Vector3(0, 0, 3), 180)
	key(KEY_W, true)
	await ticks(90)
	key(KEY_W, false)
	check(p.global_position.z < 4.6, "walls are solid")

func test_things() -> void:
	await play(ROOM)
	var door: Door = Kit.level.get_node("Door")
	await put(Vector3(0, 0, -3.2))
	check(Kit.talk.showing() == "E: OPEN", "the door says how to open it, not \"%s\"" % Kit.talk.showing())
	await press(KEY_E)
	check(not door.is_open and Kit.talk.lines.size() == 1, "the door is locked and says so")
	await put(Vector3(3, 0, -1.5))
	check(Save.have("coin") == 1 and Kit.level.get_node_or_null("Coin") == null, "the coin is picked up")
	await put(Vector3(0, 0, -3.2))
	await press(KEY_E)
	check(door.is_open and Save.have("coin") == 0, "the coin opens the door and is used up")
	await ticks(70)
	key(KEY_W, true)
	check(await until(func(): return front() == "pages.gd"), "walking through ends the game")
	key(KEY_W, false)
	check(Kit.level == null and not Save.running, "the level is gone and there is nothing to continue")
	for i in 12:
		if front() == "pages.gd":
			await ticks(12)
			await press(KEY_ENTER)
	check(await until(func(): return Kit.ui.top() is KitMenu), "and then comes the title")

func test_pause() -> void:
	await play(ROOM)
	await press(KEY_ESCAPE)
	check(front() == "PAUSED" and get_tree().paused, "Esc pauses")
	var from: Vector3 = Kit.player().global_position
	key(KEY_W, true)
	await ticks(20)
	key(KEY_W, false)
	check(Kit.player().global_position == from, "nothing moves meanwhile")
	await press(KEY_ESCAPE)
	await ticks(5)
	check(Kit.playing(), "Esc again carries on")
	Kit._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(front() == "PAUSED", "looking at another program pauses")
	Kit.resume()
	await ticks(8)
	Kit._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await ticks(3)
	check(front() == "PAUSED", "a phone's Back button pauses")

func test_words() -> void:
	await play(ROOM)
	var asked := []
	Kit.menu("WELL?", [["YES", func(): asked.append(1)], ["NO"]], "Is it?")
	await ticks(12)
	check(get_tree().paused, "the world waits for an answer")
	await press(KEY_ENTER)
	await ticks(6)
	check(asked == [1] and Kit.playing(), "the answer is acted on, once")
	var s := Sign.new()
	s.words = "ONE\n\nTWO"
	Kit.level.add_child(s)
	s.use(null)
	await ticks(12)
	check(front() == "pages.gd" and Kit.ui.top().pages.size() == 2, "a sign with two pages")
	for i in 8:
		if Kit.ui.top():
			await press(KEY_ENTER)
	await ticks(6)
	check(Kit.playing(), "and out again")
	Pad.device = "pad"
	check(Pad.fill("{use}, {move}, {nothing}") == "A, LEFT STICK, NOTHING", "names on a gamepad: " + Pad.fill("{use}, {move}, {nothing}"))
	Pad.device = "touch"
	check(Pad.fill("{use}") == "USE", "names on a phone: " + Pad.fill("{use}"))
	Pad.device = "keys"
	check(KitUi.plain("Größe – “ça”") == "Grosse - \"ca\"", "foreign letters: " + KitUi.plain("Größe – “ça”"))
	Kit.say("{use}")
	check(Kit.talk.lines[-1][0] == "E", "messages name the button")

func test_saving() -> void:
	Save.enabled = true
	Save.forget()
	check(not Save.exists(), "no game to begin with")
	await play(ROOM)
	check(Save.exists(), "a new level is saved")
	Save.data.name = "Bo"
	Save.data.spots = [Vector3(1, 2, 3)]
	await put(Vector3(3, 0, -1.5))
	await put(Vector3(-2, 0, 1), 30)
	Kit.keep()
	Kit.title(true)
	Save.data = {}
	Kit.continue_game()
	await ticks(2)
	check(await until(func(): return Kit.playing()), "it carries on")
	await ticks(3)
	var p := Kit.player()
	check(p.global_position.distance_to(Vector3(-2, 0, 1)) < 0.1 and absf(p.rotation.y - deg_to_rad(30)) < 0.05, "in the same spot: %.2v" % p.global_position)
	check(Save.data.get("name") == "Bo" and Save.data.spots == [Vector3(1, 2, 3)], "with what was put in Save.data")
	check(Save.have("coin") == 1 and Kit.level.get_node_or_null("Coin") == null, "and the coin stays taken")
	Kit.lose("OUCH")
	await ticks(12)
	check(front() == "GAME OVER", "losing says so")
	await press(KEY_ENTER)
	await ticks(4)
	check(await until(func(): return Kit.playing()), "try again")
	check(Save.have("coin") == 0 and Kit.level.get_node_or_null("Coin") != null, "from the last safe place")
	Kit.win("BYE")
	await ticks(5)
	check(not Save.exists(), "a finished game is not there to continue")
	var f := FileAccess.open(Save.folder + Save.GAME, FileAccess.WRITE)
	f.store_string("this is not a saved game at all")
	f.close()
	check(not Save.exists() and not Save.open(), "a broken file is not a saved game")
	Save.running = true
	Save.forget()
	DirAccess.remove_absolute(Save.folder + Save.SETTINGS)
	Save.enabled = false

func test_levels() -> void:
	await play(ROOM)
	var spot := Marker3D.new()
	Kit.go(ROOM, "Lamp")
	Kit.go("res://nowhere.tscn") # asking twice must not do it twice
	await ticks(2)
	check(await until(func(): return Kit.playing()), "a level can start at a named place")
	await get_tree().process_frame
	check(Vector2(Kit.player().global_position.x, Kit.player().global_position.z).distance_to(Vector2(-2.5, 0)) < 0.2, "and does")
	Kit.go("res://nowhere.tscn")
	check(await until(func(): return front() == "THE LEVEL IS GONE"), "a missing level is explained, not a crash")
	Kit.go(ROOM)
	await ticks(2)
	Kit.title(true)
	await play(ROOM)
	check(Kit.playing(), "leaving while a level loads does not block the next one")
	spot.free()

func test_touch() -> void:
	await play(ROOM)
	var win := get_viewport().get_visible_rect().size
	await finger(Vector2(win.x * 0.6, win.y * 0.4), true)
	check(Pad.device == "touch" and Kit.touch.visible, "a finger brings up the touch controls")
	var before: float = Kit.player().rotation.y
	await drag(Vector2(win.x * 0.7, win.y * 0.4), Vector2(win.x * 0.1, 0))
	check(Kit.player().rotation.y < before - 0.05, "dragging looks round")
	await finger(Vector2(win.x * 0.7, win.y * 0.4), false)
	await put(Vector3(0, 0, 3))
	var stick := Vector2(win.x * 0.15, win.y * 0.7)
	await finger(stick, true, 1)
	await drag(stick - Vector2(0, win.y * 0.12), Vector2(0, -win.y * 0.12), 1)
	await ticks(25)
	check(Kit.player().global_position.z < 1.8, "the stick walks: %.2v" % Kit.player().global_position)
	await finger(stick, false, 1)
	await ticks(20)
	check(Pad.move() == Vector2.ZERO, "and stops when let go")
	await put(Vector3(0, 0, -3.2))
	Save.give("coin")
	var use: Array = Kit.touch._spots["use"]
	await finger(use[0], true, 2)
	check(Input.is_action_pressed("use"), "a button presses its action")
	await finger(use[0], false, 2)
	check(not Input.is_action_pressed("use"), "and lets go")
	check(Kit.level.get_node("Door").is_open, "and that opens the door")
	await finger(Kit.touch._spots["kit_pause"][0], true, 3)
	check(front() == "PAUSED", "the bolt pauses")
	await finger(Kit.touch._spots["kit_pause"][0], false, 3)
	Pad.device = "keys"

func test_text_map() -> void:
	var m := TextMap.new()
	m.map = "#######\n#>..D.#\n#..2#K#\n#######"
	m.player = load("res://addons/640k/parts/first_person.tscn")
	var thing := PackedScene.new()
	var n := Node3D.new()
	n.name = "Thing"
	thing.pack(n)
	n.free()
	m.things = {"D": thing, "K": thing}
	var root := Node3D.new()
	root.add_child(m)
	Save.new_game()
	Kit._clear()
	Kit._enter(root, "")
	await ticks(20)
	var p := Kit.player()
	check(p != null and p.is_on_floor(), "the player stands in the map")
	check(m.cell_at(p.global_position) == Vector2i(1, 1), "at the arrow: %s" % m.cell_at(p.global_position))
	key(KEY_W, true)
	await ticks(150)
	key(KEY_W, false)
	check(m.cell_at(p.global_position) == Vector2i(5, 1), "walks east to the end: %s" % m.cell_at(p.global_position))
	check(absf(p.global_position.x - (6 * m.tile - 0.4)) < 0.1, "and no further: %.2f" % p.global_position.x)
	var d: Node3D
	var k: Node3D
	for c in m.get_children():
		if str(c.name).ends_with("_4_1"): d = c
		if str(c.name).ends_with("_5_2"): k = c
	check(d and absf(angle_difference(d.rotation.y, PI / 2)) < 0.01, "a door stands across its corridor")
	check(k and m.middle(Vector2i(5, 2)).is_equal_approx(k.global_position), "a key lies in the middle of its place")
	# Seen from the inside, every surface has to face the room.
	var faces := 0
	for c in m.get_children():
		if c is MeshInstance3D:
			for s in c.mesh.get_surface_count():
				var a: Array = c.mesh.surface_get_arrays(s)
				for i in range(0, a[Mesh.ARRAY_VERTEX].size(), 3):
					var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
					faces += 0 if Plane(v[i], v[i + 1], v[i + 2]).normal.dot(a[Mesh.ARRAY_NORMAL][i]) > 0.9 else 1
	check(faces == 0, "no surface is inside out: %d are" % faces)
	check(m.is_wall(Vector2i(3, 2)) and m.is_wall(Vector2i(-1, 50)) and not m.is_wall(Vector2i(4, 1)), "it knows its walls")
	m.map = "###\n#?#\n###"
	check(m._get_configuration_warnings().size() == 1, "an unknown letter is pointed out")

func test_flat_game() -> void:
	var root := Node2D.new()
	var floor_ := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(1000, 20)
	floor_.position = Vector2(0, 150)
	floor_.add_child(shape)
	root.add_child(floor_)
	var p := CharacterBody2D.new()
	p.add_to_group("player")
	var s2 := CollisionShape2D.new()
	s2.shape = RectangleShape2D.new()
	s2.shape.size = Vector2(12, 20)
	p.add_child(s2)
	var code := GDScript.new()
	code.source_code = "extends CharacterBody2D\nvar clicks := 0\nfunc _input(e):\n\tif e is InputEventMouseButton and e.pressed: clicks += 1; set_meta(&\"at\", e.position)\nfunc _physics_process(dt):\n\tvelocity.y += 600 * dt\n\tvelocity.x = Input.get_axis(\"left\", \"right\") * 80\n\tif is_on_floor() and Input.is_action_just_pressed(\"jump\"): velocity.y = -200\n\tmove_and_slide()\n"
	code.reload()
	p.set_script(code)
	p.position = Vector2(50, 100)
	root.add_child(p)
	Save.new_game()
	Kit._clear()
	Kit._enter(root, "")
	await ticks(60)
	check(p.is_on_floor(), "2D physics runs")
	key(KEY_D, true)
	await ticks(30)
	key(KEY_D, false)
	check(p.position.x > 80, "a 2D player walks: %.1f" % p.position.x)
	await press(KEY_J)
	check(p.velocity.y < 0 or not p.is_on_floor(), "and jumps")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Kit.stage.screen_rect.position + Kit.stage.screen_rect.size * 0.5
	Input.parse_input_event(e)
	await ticks(3)
	check(p.clicks == 1 and p.get_meta(&"at").distance_to(Vector2(160, 100)) < 1.5, "a click arrives in the picture's own measure: %s" % [p.get_meta(&"at", null)])

func test_window() -> void:
	var w := get_window()
	var was := w.size
	for s in [Vector2i(1280, 720), Vector2i(500, 900), Vector2i(2340, 1080), Vector2i(640, 480)]:
		w.size = s
		await ticks(2)
		var r: Rect2 = Kit.stage.screen_rect
		check(absf(r.size.x / r.size.y - 4.0 / 3.0) < 0.02 and r.size.x <= s.x and r.size.y <= s.y and (r.size.x > s.x - 2 or r.size.y > s.y - 2), "the picture fills a window of %s as well as it can: %s" % [s, r])
		check(Kit.stage.to_picture(r.get_center()).distance_to(Vector2(160, Kit.stage.h * 0.5)) < 1.0, "and its middle is the middle")
	w.size = was
	await ticks(2)

func test_colors() -> void:
	check(Look.modes.size() > 0, "there is a video card")
	for m in Look.modes:
		check(m.colors().size() >= 2 and m.table and m.table.get_size() == Vector2(48 * 48, 48), "%s has a palette and its table" % m.name)
	var cga: VideoMode = load("res://addons/640k/palettes/cga.tres")
	var fresh: Image = load("res://addons/640k/core/palette_baker.gd").new().bake(cga)
	var kept := cga.table.get_image()
	kept.convert(Image.FORMAT_RGB8)
	kept.clear_mipmaps()
	check(fresh.get_data() == kept.get_data(), "the palette tool makes the same table again")
	# The dots of a table must average out to the colour asked for.
	var vga: VideoMode = load("res://addons/640k/palettes/vga.tres")
	var t := vga.table.get_image()
	var c := vga.colors()
	var off := 0.0
	for i in 200:
		var r := i * 7 % 48
		var g := i * 13 % 48
		var b := i * 29 % 48
		var e := t.get_pixel(r + g * 48, b)
		var mix := c[roundi(e.r * 255)].lerp(c[roundi(e.g * 255)], e.b)
		var ask := Color(pow(r / 47.0, 1.5), pow(g / 47.0, 1.5), pow(b / 47.0, 1.5))
		off += absf(mix.get_luminance() - ask.get_luminance())
	check(off / 200.0 < 0.06, "256 colours come close to any colour: off by %.3f" % (off / 200.0))

func test_sounds() -> void:
	for n in ["menu_move", "menu_ok", "menu_back", "locked", "page", "disk", "post", "tick", "key_click", "slam", "land", "step", "jump", "pickup", "door", "warp"]:
		check(Sfx.find(n) != null, "the engine's own sound %s is there" % n)
	var before := Sfx.count
	Sfx.play("step", 1.0, Vector3.ZERO)
	Sfx.play("step", 1.0, Vector2.ZERO)
	check(Sfx.count == before + 2, "sounds play from a place")

func test_new_game() -> void:
	var maker := preload("res://addons/640k/core/new_game.gd")
	check(maker.make(ProjectSettings.globalize_path("res://")) != "", "it will not write into a folder that has things in it")
	var into := OS.get_environment("K640_NEW_GAME") # tools/dev/test.mjs then runs what is made
	if into != "":
		check(maker.make(into, "Bo's Game") == "", "it makes a new game")

func test_front_layers() -> void:
	var root := Node3D.new()
	var bar := CanvasLayer.new()
	bar.layer = 11
	var l := Label.new()
	l.text = "SCORE"
	bar.add_child(l)
	root.add_child(bar)
	Kit._clear()
	Kit._enter(root, "")
	await ticks(3)
	check(l.material == Look.flat, "a score panel in front stays crisp")
	check(l.get_theme_font("font").resource_path.ends_with("dos.fnt"), "and gets the old lettering")

func test_names() -> void:
	check(ProjectSettings.get_setting("application/config/name") == Kit.info.title, "project.godot and game.tres have the same name (save game.tres in the Godot editor)")
	check(ProjectSettings.get_setting("application/config/version") == Kit.info.version, "and the same version")
	for c in Kit.info.controls:
		check(InputMap.has_action(c.action), "the control \"%s\" is in the Input Map" % c.action)
	check(ResourceLoader.exists(Kit.info.first_level), "the first level is there")
