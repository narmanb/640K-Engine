extends KitScreen
## Waits for a level to load in the background, then says so.

signal over(scene: PackedScene)

var path := ""
var words := ""
var _done := false

func _init(file: String) -> void:
	path = file
	var all := Kit.info.loading_lines
	words = all[randi() % all.size()] if all.size() else "LOADING"

func enter() -> void:
	if ResourceLoader.exists(path):
		ResourceLoader.load_threaded_request(path)
	Sfx.play("disk", 1.0, null, -6.0)

func tick(_dt: float, _front: bool) -> void:
	if _done or t < 0.35:
		return
	var s := ResourceLoader.load_threaded_get_status(path)
	if s != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_done = true
		over.emit(ResourceLoader.load_threaded_get(path) as PackedScene if s == ResourceLoader.THREAD_LOAD_LOADED else null)

func draw() -> void:
	var p := [0.0]
	if not _done:
		ResourceLoader.load_threaded_get_status(path, p)
	var y := ui.H / 2
	ui.box(0, 0, 320, ui.H, 0)
	ui.text(160, y - 16, ui.cut(words, 300), 21, {"align": 1})
	ui.glass(90, y, 140, 9)
	var n := int((1.0 if _done else p[0]) * 27.0)
	for i in n:
		ui.box(92 + i * 5, y + 2, 4, 5, 30 if i < n - 1 else 31)
