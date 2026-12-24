extends Node3D
## Only the flame needs a script; the light next to it is the engine's Flicker.

var _t := randf() * 9.0
@onready var _flame: Node3D = $Model/flame

func _process(dt: float) -> void:
	_t += dt
	_flame.scale = Vector3(1.0 + 0.12 * sin(_t * 13.0), 1.0 + 0.2 * sin(_t * 9.0) * sin(_t * 4.3), 1.0)
	_flame.rotation.z = 0.12 * sin(_t * 6.1)
