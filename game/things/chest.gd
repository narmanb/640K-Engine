class_name Chest
extends StaticBody3D
## Holds more gems than anything else in the cellar.

@export var gems := 10
var is_open := false
@onready var _lid: Node3D = $Model/lid

func _enter_tree() -> void:
	add_to_group("solid")

func _ready() -> void:
	is_open = Save.marked(self)
	_lid.rotation.x = -1.9 if is_open else 0.0

func hint() -> String:
	return "" if is_open else "{use}: OPEN"

func use(_who: Node) -> void:
	if is_open:
		return
	is_open = true
	Save.mark(self)
	Save.data.found += gems
	Save.give("gem", gems)
	Sfx.play("creak", 1.0, self)
	Sfx.play("power")
	Look.flash(Color(0.4, 1.0, 1.0), 0.5, 0.5)
	create_tween().tween_property(_lid, "rotation:x", -1.9, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Kit.say("%d GEMS! THIS IS WHERE THEY ALL WENT." % gems)
	Kit.checkpoint()
