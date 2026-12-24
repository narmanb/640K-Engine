class_name MagicPad
extends Area3D
## Step on one and you are on the other one. There are two of them in a level.

var _busy := 0.0

func _ready() -> void:
	add_to_group("pad")
	body_entered.connect(_step)

func _process(dt: float) -> void:
	_busy -= dt
	$Model/ring.rotate_y(dt * (6.0 if _busy > 0.0 else 1.2))

func _step(who: Node3D) -> void:
	if _busy > 0.0 or not who.is_in_group("player"):
		return
	for p in get_tree().get_nodes_in_group("pad"):
		if p == self:
			continue
		p._busy = 1.5
		_busy = 1.5
		who.global_position = p.global_position
		who.reset_physics_interpolation()
		Sfx.play("warp", 1.2)
		Look.flash(Color(0.8, 0.4, 1.0), 0.8, 0.5)
