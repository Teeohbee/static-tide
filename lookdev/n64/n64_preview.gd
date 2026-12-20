extends Control

const LOW_SIZE := Vector2i(320, 240)
const PREVIEW_ENVIRONMENT := preload("res://lookdev/n64/n64_environment.tres")
const SURFACE_SHADER := preload("res://lookdev/n64/n64_cyberpunk_preview.gdshader")
const DITHER_SHADER := preload("res://lookdev/n64/n64_dither.gdshader")

@export var comparison_scene: PackedScene

var _low_resolution := true
var _viewport: SubViewport
var _picture: TextureRect
var _status: Label
var _dither: ColorRect
var _cameras: Array[Camera3D] = []
var _camera_index := 0


func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("#090810")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_viewport = SubViewport.new()
	_viewport.size = LOW_SIZE
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_viewport.scaling_3d_scale = 1.0
	add_child(_viewport)
	if comparison_scene:
		var set_piece := comparison_scene.instantiate()
		_viewport.add_child(set_piece)
		var camera := _viewport.get_camera_3d()
		if camera:
			_cameras.assign(set_piece.find_children("*", "Camera3D", true, false))
			if not _cameras.has(camera):
				_cameras.push_front(camera)
			for shot: Camera3D in _cameras:
				if shot.environment == null:
					shot.environment = PREVIEW_ENVIRONMENT
			_camera_index = _cameras.find(camera)
		else:
			push_error("The comparison scene needs a Camera3D.")
	else:
		_build_corridor()

	var effect_layer := CanvasLayer.new()
	effect_layer.layer = 20
	_viewport.add_child(effect_layer)
	_dither = ColorRect.new()
	var effect := ShaderMaterial.new()
	effect.shader = DITHER_SHADER
	_dither.material = effect
	_dither.hide()
	effect_layer.add_child(_dither)
	_dither.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.texture = _viewport.get_texture()
	add_child(_picture)

	_status = Label.new()
	_status.position = Vector2(16, 12)
	_status.add_theme_color_override("font_color", Color("#f2eadc"))
	_status.add_theme_color_override("font_shadow_color", Color.BLACK)
	_status.add_theme_constant_override("shadow_offset_x", 1)
	_status.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_status)
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("act"):
		_low_resolution = not _low_resolution
		_layout()
	elif (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_D) \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y):
		_dither.visible = not _dither.visible
		_layout()
	elif _cameras.size() > 1 and (event.is_action_pressed("move_left") or event.is_action_pressed("move_right")):
		var direction := 1 if event.is_action_pressed("move_right") else -1
		select_view(posmod(_camera_index + direction, _cameras.size()))
	elif event.is_action_pressed("back"):
		get_tree().quit()


func select_view(index: int) -> Camera3D:
	_camera_index = index
	var camera := _cameras[index]
	camera.make_current()
	_layout()
	return camera


func _layout() -> void:
	var target := get_viewport()
	if target == null or not is_instance_valid(_picture):
		return
	var output := target.get_visible_rect().size
	if target is Window:
		output = Vector2((target as Window).size)
	output = output.max(Vector2.ONE)
	var output_unit := maxi(1, floori(minf(output.x / 4.0, output.y / 3.0)))
	var native_size := Vector2i(4, 3) * output_unit
	var canvas_per_pixel := size / output
	_picture.size = Vector2(native_size) * canvas_per_pixel
	_picture.position = ((output - Vector2(native_size)) * 0.5).floor() * canvas_per_pixel
	_viewport.size = LOW_SIZE if _low_resolution else native_size
	var mode := "Low-res" if _low_resolution else "Native"
	var dither := "on" if _dither.visible else "off"
	_status.text = "%s  %d×%d   ·   RGB555 %s\nA / Space   Resolution     Y / D   Dither     B / Backspace   Exit" % [
		mode, _viewport.size.x, _viewport.size.y, dither,
	]
	if _cameras.size() > 1:
		_status.text += "\nLeft / Right   View: " + str(_cameras[_camera_index].name)


func _build_corridor() -> void:
	var world := WorldEnvironment.new()
	world.environment = PREVIEW_ENVIRONMENT
	_viewport.add_child(world)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.67, 3.5)
	camera.rotation_degrees = Vector3(-6.0, -7.5, 0.0)
	camera.fov = 62.0
	camera.far = 55.0
	_viewport.add_child(camera)
	camera.make_current()

	var concrete := _surface(Color("#9a899f"), Vector2(3, 1))
	var floor_material := _surface(Color("#787c91"), Vector2(3, 2))
	var teal := _neon(Color("#19f2cf"))
	var violet := _neon(Color("#ef39e4"))
	var gold := _neon(Color("#ff9249"))
	for bay in range(9):
		var z := -float(bay) * 4.0
		var strip := teal if bay % 2 == 0 else violet
		var floor_mesh := PlaneMesh.new()
		floor_mesh.size = Vector2(7.0, 4.0)
		floor_mesh.subdivide_width = 6
		floor_mesh.subdivide_depth = 3
		_place(floor_mesh, Vector3(0, 0, z), floor_material)
		for side: float in [-1.0, 1.0]:
			var x: float = side * 3.5
			_box(Vector3(x, 1.9, z), Vector3(0.22, 3.8, 4.0), concrete)
			_box(Vector3(x - side * 0.23, 1.9, z + 1.8), Vector3(0.4, 3.8, 0.35), concrete)
			_box(Vector3(x - side * 0.15, 0.45, z), Vector3(0.05, 0.055, 2.8), strip)
		_box(Vector3(0, 3.65, z + 1.8), Vector3(7.0, 0.35, 0.35), concrete)
		_box(Vector3(0, 3.45, z + 1.8), Vector3(2.8, 0.045, 0.12), strip)
		if bay < 5:
			var light := OmniLight3D.new()
			light.position = Vector3(1.6 if bay % 2 else -1.6, 2.7, z + 1.1)
			light.light_color = Color("#19f2cf") if bay % 2 == 0 else Color("#ef39e4")
			light.light_energy = 2.1
			light.light_specular = 0.0
			light.omni_range = 6.0
			_viewport.add_child(light)

	_box(Vector3(1.6, 0.5, -3.2), Vector3(1.15, 1.0, 1.15), concrete)
	_box(Vector3(1.6, 0.84, -2.61), Vector3(0.9, 0.04, 0.035), gold)
	var grate := QuadMesh.new()
	grate.size = Vector2(2.2, 1.7)
	_place(grate, Vector3(-1.8, 1.0, -5.0), _grate())
	var sign_text := Label3D.new()
	sign_text.text = "PUMP\nSTATION"
	sign_text.position = Vector3(1.75, 2.45, -7.0)
	sign_text.font_size = 72
	sign_text.pixel_size = 0.007
	sign_text.outline_size = 0
	sign_text.modulate = Color(0.3, 2.0, 1.65)
	sign_text.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	_viewport.add_child(sign_text)


func _surface(tint: Color, tiles: Vector2) -> ShaderMaterial:
	var image := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	var random := RandomNumberGenerator.new()
	random.seed = 47
	for y in range(64):
		for x in range(64):
			var value := 0.64 + random.randf_range(-0.045, 0.045)
			if x % 32 < 2 or y % 32 < 2:
				value *= 0.54
			image.set_pixel(x, y, Color(value, value, value))
	image.generate_mipmaps()
	var surface := ShaderMaterial.new()
	surface.shader = SURFACE_SHADER
	surface.set_shader_parameter("albedo_texture", ImageTexture.create_from_image(image))
	surface.set_shader_parameter("tint", tint)
	surface.set_shader_parameter("tiles", tiles)
	return surface


func _neon(color: Color) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.albedo_color = color * Color(3.0, 3.0, 3.0, 1.0)
	return surface


func _grate() -> StandardMaterial3D:
	var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var bar := x % 8 < 2 or y % 8 < 2
			image.set_pixel(x, y, Color(0.45, 0.64, 0.72, 1.0 if bar else 0.0))
	image.generate_mipmaps()
	var surface := StandardMaterial3D.new()
	surface.albedo_texture = ImageTexture.create_from_image(image)
	surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	surface.alpha_scissor_threshold = 0.45
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	surface.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	return surface


func _box(at: Vector3, dimensions: Vector3, surface: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	_place(mesh, at, surface)


func _place(mesh: Mesh, at: Vector3, surface: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = surface
	instance.position = at
	_viewport.add_child(instance)
