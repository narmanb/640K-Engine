extends CanvasLayer
## The bar at the bottom. All of it is ordinary Godot: a panel, some pictures and
## some labels, which this script fills in.

@onready var _gems: Label = $Bar/Gems
@onready var _keys: Label = $Bar/Keys
@onready var _scrolls: Label = $Bar/Scrolls
@onready var _icon: TextureRect = $Bar/GemIcon
var _t := 0.0

func _ready() -> void:
	Save.pockets_changed.connect(_fill)
	_fill()

func _fill() -> void:
	_gems.text = str(Save.have("gem"))
	_keys.text = str(Save.have("key"))
	_scrolls.text = str(Save.have("scroll"))

func _process(dt: float) -> void:
	_t += dt
	# Blinks when there are hardly any left.
	_icon.visible = Save.have("gem") > 2 or fmod(_t, 0.5) < 0.3
