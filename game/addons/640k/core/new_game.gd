@tool
extends RefCounted
## Makes a new, nearly empty game in a folder of its own: the engine, one small
## room, and a game.tres to fill in. The game it is started from is not touched.

const KEEP := {"res://project.godot": "project.godot", "res://export_presets.cfg": "export_presets.cfg", "res://addons/640k/template/icon.png": "icon.png"}

## Returns "" or what went wrong.
static func make(dir: String, title := "MY GAME") -> String:
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var d := DirAccess.open(dir)
	if d == null:
		return "That folder cannot be opened."
	if d.get_files().size() or d.get_directories().size():
		return "That folder is not empty. Make a new one for the game."
	var wrong := _copy("res://addons/640k", dir.path_join("addons/640k"))
	if wrong:
		return wrong
	for f in ["levels", "sounds", "music", "pictures", "models"]:
		DirAccess.make_dir_recursive_absolute(dir.path_join(f))
	for f in KEEP:
		if FileAccess.file_exists(f) and DirAccess.copy_absolute(f, dir.path_join(KEEP[f])) != OK:
			return "Could not write " + f.get_file()
	var project := FileAccess.get_file_as_string(dir.path_join("project.godot"))
	project = _line(_line(project, "config/name", title), "config/version", "0.1.0")
	var info := FileAccess.get_file_as_string("res://addons/640k/template/game.tres").replace("MY GAME", title)
	var level := FileAccess.get_file_as_string("res://addons/640k/template/room.tscn")
	for f in [["project.godot", project], ["game.tres", info], ["levels/first.tscn", level]]:
		var out := FileAccess.open(dir.path_join(f[0]), FileAccess.WRITE)
		if out == null:
			return "Could not write " + f[0]
		out.store_string(f[1])
	return ""

static func _line(text: String, key: String, value: String) -> String:
	var at := text.find(key + "=")
	return text if at < 0 else text.left(at) + "%s=\"%s\"" % [key, value.c_escape()] + text.substr(text.find("\n", at))

static func _copy(from: String, to: String) -> String:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		if DirAccess.copy_absolute(from.path_join(f), to.path_join(f)) != OK:
			return "Could not write " + to.path_join(f)
	for f in DirAccess.get_directories_at(from):
		var wrong := _copy(from.path_join(f), to.path_join(f))
		if wrong:
			return wrong
	return ""
