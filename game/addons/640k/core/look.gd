extends Node
## The look: video cards, outlines, and what happens to ordinary Godot materials
## so that they fit in. Reached from anywhere as "Look".

var modes: Array[VideoMode] = []
var mode := 0
var finish: ShaderMaterial     ## turns the picture into the palette's colours
var flat: ShaderMaterial       ## the same for lettering, without dots
var ink: ShaderMaterial        ## outlines
var sizes := 256               ## how many colours the current card has

var _colors := {}
var _seen := {}

func _ready() -> void:
	var info := GameInfo.current()
	for m in info.video_modes:
		if m and m.palette and m.table:
			modes.append(m)
	if modes.is_empty():
		modes.append(load("res://addons/640k/palettes/vga.tres"))
	finish = _make("palette")
	flat = _make("flat")
	ink = _make("ink")
	ink.render_priority = 127
	ink.set_shader_parameter("strength", info.outlines)
	finish.set_shader_parameter("shadow_color", info.shadow_color)
	set_mode(0)
	get_tree().node_added.connect(tidy)

func _make(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://addons/640k/shaders/%s.gdshader" % shader)
	return m

func set_mode(i: int) -> void:
	mode = wrapi(i, 0, modes.size())
	var m := modes[mode]
	if not _colors.has(m):
		var list := m.colors()
		var pic := Image.create_empty(256, 1, false, Image.FORMAT_RGB8)
		for k in list.size():
			pic.set_pixel(k, 0, list[k])
		_colors[m] = [ImageTexture.create_from_image(pic), list.size()]
	sizes = _colors[m][1]
	for s in [finish, flat]:
		s.set_shader_parameter("table", m.table)
		s.set_shader_parameter("colors", _colors[m][0])
	finish.set_shader_parameter("dither", m.dither)

## A flash over the whole picture, for getting hurt or picking something up.
func flash(color := Color.RED, amount := 0.5, seconds := 0.35) -> void:
	finish.set_shader_parameter("tint_color", Vector3(color.r, color.g, color.b))
	var t := create_tween()
	t.tween_method(func(k: float): finish.set_shader_parameter("tint", k), amount, 0.0, seconds)

## Every node that enters a game comes through here. Textures lose their blur and
## surfaces their plastic shine; everything else is left as it was made.
func tidy(n: Node) -> void:
	if n is CanvasItem:
		# Score panels and the like, on a CanvasLayer in front of the palette's dots,
		# get their colours from the video card too, but stay crisp.
		if n.material == null and Kit.stage and Kit.stage.level and (Kit.stage.level == n or Kit.stage.level.is_ancestor_of(n)):
			var l: CanvasLayer = n.get_canvas_layer_node()
			if l and l.layer > 10 and l.layer < 100:
				n.material = flat
		return
	if not n is VisualInstance3D:
		return
	if n is GeometryInstance3D:
		_dull(n.material_override)
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			_dull(n.mesh.surface_get_material(i))
			_dull(n.get_surface_override_material(i))
	elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
		for i in n.multimesh.mesh.get_surface_count():
			_dull(n.multimesh.mesh.surface_get_material(i))
	elif n is CSGPrimitive3D and "material" in n:
		_dull(n.material)
	elif n is SpriteBase3D or n is Label3D:
		n.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS

func _dull(m: Material) -> void:
	if not m is BaseMaterial3D or _seen.has(m.get_instance_id()):
		return
	_seen[m.get_instance_id()] = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.metallic = 0.0
