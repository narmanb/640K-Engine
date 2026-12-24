extends Control
## The pretend monitor: a 320x200 picture shown at 4:3, with the level, the
## palette and the menus drawn into it one after the other.
##
## In front of each other, back to front: the level; its CanvasLayers numbered 1
## to 9; the outlines and the palette's dots (10); CanvasLayers numbered 11 to
## 99, which keep crisp lettering; the engine's own menus (100).

const Shape := GameInfo.Shape

var w := 320
var h := 200
var squeeze := 1.2           ## how much taller than wide each pixel is
var view: SubViewport
var level: Node              ## what is showing
var ui_layer: CanvasLayer
var fade := 1.0              ## 0 is black
var dim := 1.0
var screen_rect := Rect2()   ## where the picture sits in the window

var _picture: ColorRect
var _ink: MeshInstance3D
var _sharp := 1

func _init(shape: Shape) -> void:
	if shape == Shape.SQUARE_320x240:
		h = 240
		squeeze = 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)

	view = SubViewport.new()
	view.size = Vector2i(w, h)
	view.size_2d_override = Vector2i(w, h)
	view.size_2d_override_stretch = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.snap_2d_transforms_to_pixel = true
	view.audio_listener_enable_2d = true
	view.audio_listener_enable_3d = true
	view.handle_input_locally = false
	view.physics_object_picking = false
	view.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(view)

	_ink = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_ink.mesh = quad
	_ink.material_override = Look.ink
	_ink.extra_cull_margin = 16384
	_ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.add_child(_ink)

	var pass_ := CanvasLayer.new()
	pass_.layer = 10
	pass_.process_mode = Node.PROCESS_MODE_ALWAYS
	view.add_child(pass_)
	var all := ColorRect.new()
	all.material = Look.finish
	all.size = Vector2(w, h)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass_.add_child(all)
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 100
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	view.add_child(ui_layer)

	_picture = ColorRect.new()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://addons/640k/shaders/screen.gdshader")
	m.set_shader_parameter("src", view.get_texture())
	_picture.material = m
	add_child(_picture)
	set_sharp(false)
	get_viewport().size_changed.connect(layout)
	RenderingServer.frame_pre_draw.connect(_squeeze)
	layout()

func layout() -> void:
	var win := get_viewport_rect().size
	var s := Vector2(win.y * 4.0 / 3.0, win.y)
	if s.x > win.x:
		s = Vector2(win.x, win.x * 3.0 / 4.0)
	s = s.floor()
	screen_rect = Rect2(((win - s) * 0.5).floor(), s)
	_picture.position = screen_rect.position
	_picture.size = s
	_picture.material.set_shader_parameter("out_res", s)

## Twice as many pixels for 3D. Drawings and letters keep their size.
func set_sharp(on: bool) -> void:
	_sharp = 2 if on else 1
	view.size = Vector2i(w, h) * _sharp
	_picture.material.set_shader_parameter("src_res", Vector2(view.size))

func set_crt(on: bool) -> void:
	_picture.material.set_shader_parameter("crt", 1.0 if on else 0.0)

func show_level(n: Node) -> void:
	if level and is_instance_valid(level):
		view.remove_child(level)
		level.queue_free()
	level = n
	if n:
		if n.get_parent():
			n.reparent(view)
		else:
			view.add_child(n)
		n.add_to_group("640k_level")

## 320x200 pixels are taller than wide, so the picture has to be drawn a little
## too wide to look right on a 4:3 screen. Doing it to the camera means that
## every material, sprite and particle comes out right by itself.
func _squeeze() -> void:
	if squeeze == 1.0 or not view.is_inside_tree():
		return
	var cam := view.get_camera_3d()
	if cam:
		var t := cam.get_global_transform_interpolated().orthonormalized()
		RenderingServer.camera_set_transform(cam.get_camera_rid(), t.translated_local(Vector3(cam.h_offset, cam.v_offset, 0)).scaled_local(Vector3(1.0 / squeeze, 1, 1)))

## Where a place in a 3D level lands on the 320x200 picture, z being how far away
## it is. Behind the camera z is -1.
func project(p: Vector3) -> Vector3:
	var cam := view.get_camera_3d()
	if cam == null or cam.is_position_behind(p):
		return Vector3(-999, -999, -1)
	var q := cam.unproject_position(p)
	var mid := view.get_visible_rect().size * 0.5
	return Vector3((q.x - mid.x) * squeeze + mid.x, q.y, cam.global_position.distance_to(p))

## From a spot in the window to a spot in the picture.
func to_picture(p: Vector2) -> Vector2:
	return (p - screen_rect.position) / screen_rect.size * Vector2(w, h)

func _process(_dt: float) -> void:
	_ink.visible = view.get_camera_3d() != null and Look.ink.get_shader_parameter("strength") > 0.01
	Look.finish.set_shader_parameter("fade", fade)
	Look.finish.set_shader_parameter("dim", dim)
	Look.finish.set_shader_parameter("shadow_amount", Kit.info.shadow_amount if view.get_camera_3d() else 0.0)
