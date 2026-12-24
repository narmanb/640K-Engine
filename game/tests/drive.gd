extends Node
## Plays the game from a list of orders and takes pictures of it, for checking
## how something looks without playing up to it. See tools/dev/shoot.mjs.

const KEYS := {"enter": KEY_ENTER, "esc": KEY_ESCAPE, "up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "space": KEY_SPACE, "tab": KEY_TAB, "shift": KEY_SHIFT}
var out := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.enabled = false
	Sfx.mute = true
	Music.mute = true
	out = ProjectSettings.globalize_path("res://").path_join("../.shots/")
	DirAccess.make_dir_recursive_absolute(out)
	Kit.setup()
	for order in " ".join(OS.get_cmdline_user_args()).split(";", false):
		var w := order.strip_edges().split(" ", false)
		if w.size():
			await _do(w)
	get_tree().quit()

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _key(k: String, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEYS.get(k, k.to_upper().unicode_at(0))
	e.keycode = e.physical_keycode
	e.pressed = down
	Input.parse_input_event(e)

func _finger(p: Vector2, down: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.pressed = down
	e.position = p
	Input.parse_input_event(e)

func _do(w: PackedStringArray) -> void:
	match w[0]:
		"size": # size <wide> <high>, of the window
			get_window().size = Vector2i(int(w[1]), int(w[2]))
			await _wait(0.1)
		"boot": Kit.switch_on()
		"title": Kit.title(w.size() > 1)
		"play": # play <scene> [place to start]
			Save.new_game()
			Kit.go(w[1], w[2] if w.size() > 2 else "")
			await Kit.level_started
			await _wait(0.2)
		"wait": await _wait(float(w[1]))
		"press": # press <key>
			_key(w[1], true)
			await _wait(0.07)
			_key(w[1], false)
			await _wait(0.07)
		"hold": # hold <key> <seconds>
			_key(w[1], true)
			await _wait(float(w[2]))
			_key(w[1], false)
		"tap": # tap <x> <y> on the window
			_finger(Vector2(float(w[1]), float(w[2])), true)
			await _wait(0.08)
			_finger(Vector2(float(w[1]), float(w[2])), false)
			await _wait(0.08)
		"place": # place <x> <y> <z> <degrees>
			var p := Kit.player()
			p.global_position = Vector3(float(w[1]), float(w[2]), float(w[3]))
			p.rotation.y = deg_to_rad(float(w[4]))
			p.arrive()
			p.reset_physics_interpolation()
			await _wait(0.15)
		"give": Save.give(w[1], int(w[2]) if w.size() > 2 else 1)
		"set": Save.set_setting(w[1], str_to_var(w[2]))
		"call": Callable(Kit, w[1]).callv(Array(w.slice(2)))
		"shot":
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + w[1] + ".png")
			var p := Kit.player()
			print("%s: %d fps, %d draws%s" % [w[1], Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ", player at %.1v" % p.global_position if p is Node3D else ""])
		_: print("FAIL what is \"%s\"?" % " ".join(w))
