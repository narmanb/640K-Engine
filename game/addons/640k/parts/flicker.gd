class_name Flicker
extends OmniLight3D
## A flame: an ordinary light that will not hold still.

## 0 is steady, 1 nearly goes out.
@export_range(0.0, 1.0) var amount := 0.3
@export var speed := 1.0

var _full := 1.0
var _t := randf() * 100.0

func _ready() -> void:
	_full = light_energy

func _process(dt: float) -> void:
	_t += dt * speed * 9.0
	light_energy = _full * (1.0 - amount * (0.5 + 0.5 * sin(_t) * sin(_t * 1.7 + 1.0)))
