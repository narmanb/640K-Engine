extends Node
## What the game remembers. Reached from anywhere as "Save".
##
##   Save.data.gold = 5            anything you like, kept with the saved game
##   Save.data.get("gold", 0)      read it back, 0 if it was never set
##   Save.mark(self)               remember that this thing is used up
##   Save.marked(self)             was it?
##   Save.give("key")              put one in the player's pockets (or  "coin", 5)
##   Save.have("key")              how many there are
##   Save.take("key")              use one up; false if there was none
##   Save.settings                 what the options menu holds
##
## Numbers, words, true/false, colours, positions, lists and dictionaries can be
## saved. Nodes and resources cannot.

signal settings_changed
signal pockets_changed

const GAME := "save.dat"
const SETTINGS := "settings.dat"
const MARK := 0x4B303436         ## "640K", the first letters of every file

var folder := "user://"        ## where the files go
var data := {}                 ## yours; names starting with "_" are the engine's
var running := false           ## there is a game to carry on with
var enabled := true            ## tests, and trying out one level, write nothing
var settings := {
	"music": 0.7, "sound": 0.8, "video": 0, "bright": 1.0, "sharp": false, "crt": false, "fullscreen": false,
	"look_speed": 1.0, "flip_x": false, "flip_y": false, "mouse": true, "rumble": true, "touch_size": 1.0,
}
var _safe := {}                ## data as it was at the last safe place

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var d = _read(SETTINGS)
	if d:
		for k in d:
			if not settings.has(k) or typeof(settings[k]) == typeof(d[k]):
				settings[k] = d[k]

## Change one setting, tell everyone, and write it down. Yours may join in: give
## it a first value with  Save.settings.get_or_add("blood", true)
func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	settings_changed.emit()
	if enabled:
		_write(SETTINGS, settings)

func new_game() -> void:
	data = {}
	running = true
	safe()

## This moment is where TRY AGAIN comes back to. Also writes the file.
func safe() -> void:
	_safe = data.duplicate(true)
	keep()

## Go back to the last safe place.
func rewind() -> void:
	data = _safe.duplicate(true)

func keep() -> void:
	if enabled and running:
		_write(GAME, {"version": 1, "data": data, "safe": _safe})

func exists() -> bool:
	var d = _read(GAME)
	return d != null and d.get("data") is Dictionary and d.data.has("_level")

func open() -> bool:
	if not exists():
		return false
	var d = _read(GAME)
	data = d.data
	_safe = d.get("safe", d.data).duplicate(true)
	running = true
	return true

## The story is over: there is nothing left to continue.
func forget() -> void:
	data = {}
	_safe = {}
	running = false
	if enabled and FileAccess.file_exists(folder + GAME):
		DirAccess.remove_absolute(folder + GAME)

# ---- things that stay used ---------------------------------------------------------
func _name_of(thing: Node) -> String:
	var root := Kit.level
	if root and (root == thing or root.is_ancestor_of(thing)):
		return "%s:%s" % [Kit.level_file, root.get_path_to(thing)]
	return str(thing.name)

func mark(thing: Node, value: Variant = true) -> void:
	data.get_or_add("_marks", {})[_name_of(thing)] = value

func marked(thing: Node) -> Variant:
	return data.get("_marks", {}).get(_name_of(thing), false)

# ---- pockets ----------------------------------------------------------------------------
func have(item: String) -> int:
	return data.get("_pockets", {}).get(item, 0)

func give(item: String, count := 1) -> void:
	var p: Dictionary = data.get_or_add("_pockets", {})
	p[item] = p.get(item, 0) + count
	pockets_changed.emit()

func take(item: String, count := 1) -> bool:
	if have(item) < count:
		return false
	give(item, -count)
	return true

# ---- files ----------------------------------------------------------------------------
## Written beside the old one first, so a phone that dies halfway loses nothing.
func _write(file: String, what: Dictionary) -> void:
	var path := folder + file
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_32(MARK)
	f.store_var(what)
	var fine := f.get_error() == OK
	f.close()
	if fine:
		DirAccess.rename_absolute(path + ".new", path)

func _read(file: String) -> Variant:
	var path := folder + file
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 12 or f.get_32() != MARK:
		return null
	var d = f.get_var()
	return d if d is Dictionary else null
