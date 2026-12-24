extends Node3D
## Shows every model in res://models side by side, to look at with "npm run shoot".

func _ready() -> void:
	var i := 0
	for f in DirAccess.get_files_at("res://models"):
		if not f.ends_with(".glb"):
			continue
		var m: Node3D = load("res://models/" + f).instantiate()
		add_child(m)
		var box := AABB()
		for k in m.find_children("*", "MeshInstance3D"):
			box = box.merge(global_transform.affine_inverse() * k.global_transform * k.get_aabb())
		var s := 1.5 / maxf(0.1, box.get_longest_axis_size())
		m.scale = Vector3.ONE * s
		m.position = Vector3((i % 6 - 2.5) * 2.0, 1.9 - floorf(i / 6.0) * 2.0, 0) - Basis(Vector3.UP, -0.5) * box.get_center() * s
		m.rotation.y = -0.5
		i += 1
