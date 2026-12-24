@tool
extends EditorPlugin
## The engine's part in the Godot editor: two entries under Project > Tools, and
## keeping the project's name the same as the one in game.tres.

const PALETTES := "640K: Work out palettes"
const FRESH := "640K: Start a new game..."

func _enter_tree() -> void:
	add_tool_menu_item(PALETTES, _palettes)
	add_tool_menu_item(FRESH, _fresh)
	resource_saved.connect(_saved)

func _exit_tree() -> void:
	remove_tool_menu_item(PALETTES)
	remove_tool_menu_item(FRESH)

func _tell(words: String) -> void:
	var d := AcceptDialog.new()
	d.title = "640K Engine"
	d.dialog_text = words
	EditorInterface.popup_dialog_centered(d)
	d.visibility_changed.connect(func(): if not d.visible: d.queue_free())

func _saved(r: Resource) -> void:
	if r is GameInfo and r.resource_path == GameInfo.FILE:
		r.name_project()

func _palettes() -> void:
	var baker := preload("res://addons/640k/core/palette_baker.gd")
	var said := PackedStringArray()
	for m in GameInfo.current().video_modes:
		if m and not m.resource_path.begins_with("res://addons/"):
			var wrong: String = baker.update(m)
			said.append("%s: %s" % [m.name, wrong if wrong else "done"])
			if wrong == "":
				EditorInterface.get_resource_filesystem().scan()
				await EditorInterface.get_resource_filesystem().filesystem_changed
				m.table = load(baker.table_file(m))
				ResourceSaver.save(m)
	_tell("\n".join(said) if said.size() else "game.tres has no video modes of your own yet.\nThe ones that come with the engine are ready to use.")

func _fresh() -> void:
	var d := EditorFileDialog.new()
	d.file_mode = EditorFileDialog.FILE_MODE_OPEN_DIR
	d.access = EditorFileDialog.ACCESS_FILESYSTEM
	d.title = "Pick or make an empty folder for the new game"
	d.dir_selected.connect(func(dir: String):
		var wrong: String = preload("res://addons/640k/core/new_game.gd").make(dir)
		_tell(wrong if wrong else "Your new game is in\n%s\n\nOpen it from Godot's project list: Import, then pick project.godot in that folder." % dir))
	d.visibility_changed.connect(func(): if not d.visible: d.queue_free())
	EditorInterface.popup_dialog_centered_ratio(d, 0.6)
