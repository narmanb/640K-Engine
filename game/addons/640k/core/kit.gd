extends Node
## Runs the show: start-up, title, menus, and moving between levels. Reached from
## anywhere as "Kit". The parts of it that a level will want:
##
##   Kit.go("res://levels/two.tscn")          on to another level
##   Kit.go("res://levels/two.tscn", "door")  ...starting at the node called "door"
##   Kit.say("You found a sock.")             a line of text for a few seconds
##   Kit.read("A NOTE", "Dear reader...")     a window to read; the world waits
##   Kit.menu("WELL?", [["YES", do_this], ["NO"]], "Open the box?")    a choice
##   Kit.hint("{use}: OPEN")                  shown while you keep calling it
##   Kit.checkpoint()                         where TRY AGAIN comes back to
##   Kit.lose("YOU WERE EATEN.")              the end, but try again
##   Kit.win("And they all went home.")       the end, the good one
##   Kit.player()                             the player, if there is one

const Stage := preload("res://addons/640k/core/stage.gd")
const TouchPad := preload("res://addons/640k/ui/touch_pad.gd")
const Boot := preload("res://addons/640k/ui/boot.gd")
const Title := preload("res://addons/640k/ui/title.gd")
const Loading := preload("res://addons/640k/ui/loading.gd")
const Pages := preload("res://addons/640k/ui/pages.gd")
const Help := preload("res://addons/640k/ui/help.gd")
const Credits := preload("res://addons/640k/ui/credits.gd")
const Menus := preload("res://addons/640k/ui/menus.gd")
const Talk := preload("res://addons/640k/ui/talk.gd")

signal level_started(level: Node)

var info: GameInfo
var stage: Stage
var ui: KitUi
var touch: TouchPad
var talk: Talk
var level: Node                  ## the level being played, if any
var level_file := ""
var more_options: Array = []     ## extra rows for the options menu, see KitMenu
var more_pause: Array = []       ## extra rows for the pause menu
var trying := false              ## started on one level with F6, not from the title

var _full := false
var _going := false              ## a level is on its way
var _wait := -1                  ## ticks until the world moves again

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -10
	info = GameInfo.current()
	# The scene Godot was told to run is not here yet. Start-up waits for it.
	_begin.call_deferred()

func _begin() -> void:
	var scene := get_tree().current_scene
	if scene and scene.is_in_group("640k_off"):
		return # a scene that wants plain Godot
	setup()
	if scene == null or scene.scene_file_path == "res://addons/640k/start.tscn":
		switch_on()
	else: # one level by itself, with "Run Current Scene"
		trying = true
		Save.enabled = false
		Save.new_game()
		get_tree().current_scene = null
		level_file = scene.scene_file_path
		_enter(scene, "")

func switch_on() -> void:
	if not info.boot_screen:
		title()
		return
	var b := Boot.new()
	b.over.connect(title, CONNECT_DEFERRED)
	ui.open(b)

func setup() -> void:
	get_tree().quit_on_go_back = false
	get_window().title = info.title
	# Labels and buttons in levels get the old lettering without being asked.
	ThemeDB.get_default_theme().default_font = load("res://addons/640k/font/dos.fnt")
	ThemeDB.get_default_theme().default_font_size = 8
	stage = Stage.new(info.shape)
	stage.name = "Stage"
	add_child(stage)
	ui = KitUi.new()
	ui.stage = stage
	stage.ui_layer.add_child(ui)
	talk = Talk.new()
	ui.add_child(talk)
	talk.ui = ui
	touch = TouchPad.new()
	touch.stage = stage
	touch.ui = ui
	add_child(touch)
	Save.settings_changed.connect(_settings)
	_fit_window()
	_settings()

func _settings() -> void:
	var s := Save.settings
	Look.set_mode(int(s.video))
	Look.finish.set_shader_parameter("bright", s.bright)
	stage.set_sharp(s.sharp)
	stage.set_crt(s.crt)
	touch.big = s.touch_size
	if s.fullscreen != _full and not OS.has_feature("mobile") and DisplayServer.get_name() != "headless":
		_full = s.fullscreen
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if _full else DisplayServer.WINDOW_MODE_WINDOWED)

## A window in the shape of an old screen, as big as the desktop has room for.
func _fit_window() -> void:
	if OS.has_feature("mobile") or OS.has_feature("web") or DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	var room := DisplayServer.screen_get_usable_rect(get_window().current_screen)
	var k := floorf(minf(room.size.x * 0.96 / 320.0, room.size.y * 0.94 / 240.0) * 4.0) / 4.0
	if k >= 1.0:
		get_window().size = Vector2i(int(320 * k), int(240 * k))
		get_window().position = room.position + (room.size - get_window().size) / 2

# ---- every frame --------------------------------------------------------------------
## In a level, with nothing in front of it.
func playing() -> bool:
	return level != null and ui.top() == null and not get_tree().paused

func _input(e: InputEvent) -> void:
	if stage == null:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed):
			Pad.not_ok = Engine.get_process_frames() + 3
			Save.set_setting("fullscreen", not Save.settings.fullscreen)
			return
		if e.keycode == KEY_F12:
			_photo()
			return
	if touch.take(e):
		return
	ui.take(e)
	if playing(): # buttons and _input() inside the level work as in any Godot scene
		var k := Vector2(stage.w, stage.h) / stage.screen_rect.size
		stage.view.push_input(e.xformed_by(Transform2D(Vector2(k.x, 0), Vector2(0, k.y), -stage.screen_rect.position * k)), true)

func _process(_dt: float) -> void:
	if stage == null:
		return
	touch.playing = playing()
	stage.dim = 0.4 if level and ui.top() and not ui.top() is Loading else 1.0
	var grab: bool = playing() and info.look_around and Save.settings.mouse and Pad.device == "keys" and get_window().has_focus()
	var want := Input.MOUSE_MODE_CAPTURED if grab else (Input.MOUSE_MODE_HIDDEN if playing() and info.look_around else Input.MOUSE_MODE_VISIBLE)
	if Input.mouse_mode != want and DisplayServer.get_name() != "headless":
		Input.mouse_mode = want
	if Pad.hit("kit_video"):
		Save.set_setting("video", wrapi(Look.mode + 1, 0, Look.modes.size()))
		say(Look.modes[Look.mode].name, 1.6)
	if Pad.hit("kit_mute"):
		Music.mute = not Music.mute
		Sfx.mute = Music.mute
		say("SOUND OFF" if Sfx.mute else "SOUND ON", 1.2)
	if playing() and Pad.hit("kit_pause"):
		pause()

func _physics_process(_dt: float) -> void:
	# The key that shut a window must not also do something in the world.
	if _wait > 0:
		_wait -= 1
		if _wait == 0 and ui.top() == null:
			get_tree().paused = false
			Pad.forget_look()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			if stage:
				touch.release()
				if playing():
					pause()
				if OS.has_feature("mobile"):
					keep()
		NOTIFICATION_WM_GO_BACK_REQUEST: # a phone's Back is the pause bolt
			if stage:
				Input.action_press("kit_pause")
				Input.action_release("kit_pause")

func _photo() -> void:
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if dir == "" or not DirAccess.dir_exists_absolute(dir):
		dir = OS.get_user_data_dir()
	var file := dir.path_join("%s %s.png" % [info.title.validate_filename(), Time.get_datetime_string_from_system().replace(":", "-")])
	var pic := stage.get_viewport().get_texture().get_image()
	say("SAVED A PICTURE" if pic and pic.save_png(file) == OK else "COULD NOT SAVE IT", 1.6)

# ---- title --------------------------------------------------------------------------
## Drop whatever is showing and start from a clean slate.
func _clear() -> void:
	ui.clear()
	talk.clear()
	touch.release()
	level = null
	level_file = ""
	_going = false
	stage.show_level(null)
	stage.fade = 1.0
	Look.finish.set_shader_parameter("tint", 0.0)
	Sfx.echo(false)
	Music.hold(1.0)
	_wait = -1
	get_tree().paused = false

func title(quick := false) -> void:
	_clear()
	trying = false
	if info.title_scene != "":
		stage.show_level(load(info.title_scene).instantiate())
	var t := Title.new(quick)
	t.ready_for_menu.connect(main_menu, CONNECT_DEFERRED)
	ui.open(t)

func main_menu() -> void:
	var rows := []
	if Save.exists():
		rows.append({"text": "CONTINUE", "go": continue_game})
	rows.append({"text": "NEW GAME", "go": new_game})
	rows.append({"text": "OPTIONS", "go": func(): ui.open(Menus.options())})
	rows.append({"text": "HOW TO PLAY", "go": help})
	rows.append({"text": "CREDITS", "go": func(): _open_over(Credits.new())})
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		rows.append({"text": "QUIT TO DOS", "go": get_tree().quit})
	var h := 20 + rows.size() * 13
	ui.open(KitMenu.new("", rows, Rect2(96, stage.h - 12 - h, 128, h)))

func help() -> void:
	_open_over(Help.new())

## Open a page that goes away by itself when it is done.
func _open_over(s: KitScreen) -> void:
	s.connect("over", ui.close.bind(s))
	ui.open(s)

func shut() -> void:
	ui.close(ui.top())

func new_game() -> void:
	if info.first_level == "" or not ResourceLoader.exists(info.first_level):
		ui.open(Menus.ask("NO LEVEL YET", "Open game.tres in Godot and pick a scene under Start, First Level.", [{"text": "ALL RIGHT", "go": shut}]))
		return
	Save.new_game()
	if info.story.strip_edges() == "":
		go(info.first_level)
		return
	_clear()
	var s := Pages.new("", info.story, true)
	s.over.connect(go.bind(info.first_level), CONNECT_DEFERRED)
	ui.open(s)

func continue_game() -> void:
	if Save.open():
		_resume_at(Save.data)

## Back to where a saved game was: its level, and the very spot if it is known.
func _resume_at(d: Dictionary) -> void:
	go(d.get("_level", info.first_level), d.get("_spot", ""), d.get("_place"))

# ---- levels -------------------------------------------------------------------------------
func go(file: String, spot := "", place: Variant = null) -> void:
	if _going:
		return
	_going = true
	var l := Loading.new(file)
	l.over.connect(func(scene: PackedScene):
		if ui.top() != l:
			return # something else took over meanwhile
		_going = false
		ui.close(l)
		if scene == null:
			title(true)
			ui.open(Menus.ask("THE LEVEL IS GONE", "There is no scene called %s" % file.get_file(), [{"text": "ALL RIGHT", "go": shut}]))
			return
		level_file = file
		Save.data._level = file
		Save.data._spot = spot
		_enter(scene.instantiate(), spot, place), CONNECT_DEFERRED)
	# The level asking for this may be in the middle of something, so not at once.
	(func():
		_clear()
		_going = true
		ui.open(l)).call_deferred()

func _enter(n: Node, spot: String, place: Variant = null) -> void:
	level = n
	stage.show_level(n)
	var p := player()
	if p and spot != "":
		var at := n.find_child(spot, true, false)
		if at and "global_transform" in at:
			p.global_transform = at.global_transform
		else:
			push_warning("640K: %s has nothing called \"%s\" to start at" % [level_file.get_file(), spot])
	if p and place != null and typeof(place) == typeof(p.global_transform):
		p.global_transform = place
	if p and p.has_method("arrive"):
		p.arrive()
	get_tree().call_group("640k_level", "reset_physics_interpolation")
	Pad.forget_look()
	Save.data.erase("_place")
	if place == null:
		Save.safe()
	level_started.emit(n)

func player() -> Node:
	for p in get_tree().get_nodes_in_group("player"):
		if level and (p == level or level.is_ancestor_of(p)):
			return p
	return null

func _freeze() -> void:
	get_tree().paused = true
	_wait = -1
	touch.release()

func pause() -> void:
	if not playing():
		return
	_freeze()
	Music.hold(0.3)
	Sfx.play("menu_ok")
	var rows := [{"text": "CARRY ON", "go": resume}]
	rows.append_array(more_pause)
	rows.append({"text": "OPTIONS", "go": func(): ui.open(Menus.options())})
	rows.append({"text": "HOW TO PLAY", "go": help})
	if trying:
		rows.append({"text": "QUIT", "go": get_tree().quit})
	else:
		rows.append({"text": "SAVE AND QUIT", "go": func():
			keep()
			title(true)})
	var h := 34 + rows.size() * 13
	var m := KitMenu.new("PAUSED", rows, Rect2(88, stage.h / 2 - h / 2, 144, h))
	m.on_back = resume
	ui.open(m)

## Shut every window and let the world move again.
func resume() -> void:
	ui.clear()
	Music.hold(1.0)
	_wait = 3

## Write the game down with the player exactly where it stands.
func keep() -> void:
	if level == null or trying:
		return
	var p := player()
	if p and "global_transform" in p:
		Save.data._place = p.global_transform
	Save.keep()

## TRY AGAIN comes back to this moment, with the player in this spot.
func checkpoint() -> void:
	var p := player()
	if p and "global_transform" in p:
		Save.data._place = p.global_transform
	Save.safe()

# ---- words ------------------------------------------------------------------------------------
func say(words: String, seconds := 2.5) -> void:
	if talk:
		talk.say(Pad.fill(words), seconds)

func hint(words: String) -> void:
	if talk:
		talk.hint(Pad.fill(words))

## then is called when the reader is done.
func read(heading: String, words: String, then := Callable()) -> void:
	_freeze()
	Sfx.play("page")
	var s := Pages.new(heading, words)
	s.over.connect(func():
		resume()
		if then.is_valid():
			then.call())
	ui.open(s)

## rows: [["YES", some_function], ["NO"]]. Every choice shuts the menu first.
func menu(heading: String, rows: Array, words := "") -> void:
	_freeze()
	var list := []
	for r in rows:
		list.append({"text": r[0], "go": func():
			resume()
			if r.size() > 1:
				r[1].call()})
	ui.open(Menus.ask(heading, words, list))

func lose(words := "") -> void:
	if level == null or ui.top():
		return
	_freeze()
	Music.stop()
	ui.open(Menus.ask("GAME OVER", words, [
		{"text": "TRY AGAIN", "go": func():
			if trying:
				Save.rewind()
				go(level_file)
			else:
				Save.rewind()
				_resume_at(Save.data)},
		{"text": "GIVE UP", "go": func():
			Save.rewind()
			Save.keep()
			title(true)}]))

func win(words := "THE END") -> void:
	if level == null:
		return
	var s := Pages.new("", words, true)
	s.over.connect(title.bind(true), CONNECT_DEFERRED)
	# Not at once: the level that says so may still need its data this moment.
	(func():
		_clear()
		Save.forget()
		ui.open(s)).call_deferred()
