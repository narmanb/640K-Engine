class_name Lever
extends StaticBody3D
## Pull it and every gate in the level goes up.

var _down := false
@onready var _arm: Node3D = $Model/arm

func _ready() -> void:
	_down = Save.marked(self)
	_arm.rotation.x = _angle()

func _angle() -> float:
	return 2.3 if _down else 0.6

func hint() -> String:
	return "" if _down else "{use}: PULL"

func use(_who: Node) -> void:
	if _down:
		return
	_down = true
	Save.mark(self)
	Sfx.play("switch")
	create_tween().tween_property(_arm, "rotation:x", _angle(), 0.25)
	for g in get_tree().get_nodes_in_group("gate"):
		g.open()
	Kit.say("SOMEWHERE, A CHAIN RATTLES.")
	Kit.checkpoint()
