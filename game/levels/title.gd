extends Node3D
## Behind the menu: a corner of the cellar, and a barrel that cannot keep still.

var _t := 0.0

func _process(dt: float) -> void:
	_t += dt
	$Camera.position.x = 8.75 + sin(_t * 0.25) * 0.5
	$Camera.rotation.y = sin(_t * 0.25) * 0.06
	var peek := smoothstep(0.55, 0.8, sin(_t * 0.7))
	var lid: Node3D = $Cask.find_child("lid")
	lid.rotation.x = -0.45 * peek
	for n in ["face", "tongue", "foot_l", "foot_r"]:
		$Cask.find_child(n).visible = peek > 0.02
	$Cask/body.position.y = 0.13 * peek
