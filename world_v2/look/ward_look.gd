class_name WardLook
extends Node
# Runs the ward's look: the hour's colours, the lamps, the sun's shadows, the mirror under the water and the
# passes that draw the picture. Set hour and rain; call follow() with the camera that is on.

const SURFACE := preload("res://world_v2/look/ward_surface.tres")
const THING := preload("res://world_v2/look/ward_thing.gdshader")
const CLOTH := preload("res://world_v2/look/ward_cloth.gdshader")
const LAMP_GROUP := &"ward_lamps"  # Nodes with a `glows` array (WardPiece)
const CITY_LAYER := 1 << 1
const SUN_REACH := 60.0
const SUN_AT := Vector3(0, 4, -8)
const SUN_FAR := 70.0
const SUN_NEAR_CLIP := 1.0
const SUN_FAR_CLIP := 140.0
const MIRROR_SCALE := 0.5
const LIGHT_MIRROR_SCALE := 0.35
const TUG_LAMP := 1.1
const MOVED := 0.06  # Metres a mover goes before its shadow is drawn again
const SHADOW_FRAMES := 3
const LIGHT_SHADOW_FRAMES := 8
const MIST := 0.012  # Fog's own thickness, times how much more than usual the weather brings

var hour := 23.5
var rain := 0.0
var time := 12.0
var clock_running := true
var ink_on_people := false
var lines_on_the_lens := false  # Water lines and rain drawn on the picture, as the reference has them, not in the world
var state: WardHour
var mist := 0.0  # Fog on top of the hour's own
var clear_air := 1.0  # Times the hour's own fog
var sky := WeatherLook.OVERCAST
var slant := 0.0  # How far the wind leans the rain
var streak_length := 0.35
var broken_signs := false
var lightning := Lightning.new()
var screen_effects := GameSettings.EFFECTS_FULL:  # Anything less holds failing and storm-struck signs steady
	set(value):
		screen_effects = value
		lightning.effects = value
		_hold_the_signs(SURFACE)
var lamps_lit := 0  # How many the light was last worked out from
var lamps_held := -1.0  # The share of lamps lit, when something other than the hour says so
var movers: Array[Node3D] = []  # What casts a moving shadow
var tug: Node3D  # Whose lamps move
var tug_lamps := 1.0
var light_touch := false  # The Deck preset: a smaller mirror and fewer shadow redraws
var shared := WardShared.new()
var city_x := -1e5  # What's west of here is city, as well as what's to the north

var _picture := WardPicture.new()
var _finish := WardFinish.new()
var _lamps := WardLamps.new()
var _mirror: SubViewport
var _mirror_camera: Camera3D
var _sun_view: SubViewport
var _mirror_eye := Vector3.INF  # Which camera the mirror was drawn for
var _sun_camera: Camera3D
var _followed: Camera3D
var _environment := Environment.new()
var _uniforms := {}  # View size and camera -> uniform buffer. Render thread only.
var _lamps_filled := -9.0
var _lamps_moved := true
var _sun_drawn := Vector3.ZERO
var _movers_drawn: Array[Vector3] = []
var _since_shadows := 0
var _tug_lamps_at := Vector3.INF
var _tug_lamp_now := Vector4.ZERO

func _ready() -> void:
	process_priority = 100  # After whatever moves the camera
	_on_gpu(shared.make)
	_picture.look = self
	_finish.look = self
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color.BLACK
	_environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_mirror = _helper_view(Vector2i(960, 540), false)
	_mirror_camera = _mirror.get_child(0)
	_sun_view = _helper_view(Vector2i(WardShared.SHADOW_SIZE, WardShared.SHADOW_SIZE), true)
	_sun_camera = _sun_view.get_child(0)
	_sun_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_sun_camera.size = SUN_REACH
	_sun_camera.near = SUN_NEAR_CLIP
	_sun_camera.far = SUN_FAR_CLIP
	_sun_camera.cull_mask = 1
	dress(SURFACE)
	Ambience.lightning.connect(strike)
	_apply()
	_lamps_moved = true  # The towers aren't in the tree yet

func _exit_tree() -> void:
	_on_gpu(_free_all)

# Headless there's no card to draw with, so tests skip this
static func _on_gpu(work: Callable) -> void:
	if RenderingServer.get_rendering_device() != null:
		RenderingServer.call_on_render_thread(work)

# Gives a ward material the textures every surface reads
func dress(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"shadow_map", shared.shadow)
	material.set_shader_parameter(&"lamp_light", shared.lamp_light)
	material.set_shader_parameter(&"lamp_direction", shared.lamp_direction)

func strike(closeness: float) -> void:
	if can_process():  # Or it would wait, and flash as a held game carries on
		lightning.strike(closeness)

func signs_stutter() -> bool:
	return broken_signs and screen_effects == GameSettings.EFFECTS_FULL

func _hold_the_signs(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"flicker", 1.0 if screen_effects == GameSettings.EFFECTS_FULL else 0.0)

# How one of Calendar.WEATHERS looks: its sky, rain, wind, fog and signs
func wear(weather: String) -> void:
	var look: Dictionary = WeatherLook.LOOKS[weather]
	rain = Calendar.RAIN[weather]
	mist = maxf(float(look.fog) - 1.0, 0.0) * MIST
	clear_air = minf(look.fog, 1.0)
	sky = WeatherLook.sky(weather)
	slant = WeatherLook.slant(look.wind)
	streak_length = look.streak_length
	broken_signs = look.broken_signs

# Draws the ward's picture through this camera, and mirrors it in the water
func follow(camera: Camera3D) -> void:
	if camera == _followed:
		return
	_followed = camera
	draw_through(camera)

func draw_through(camera: Camera3D) -> void:
	var compositor := Compositor.new()
	compositor.compositor_effects = [_picture, _finish]
	camera.compositor = compositor
	camera.environment = _environment

func lamps_moved() -> void:
	_lamps_moved = true

func _process(delta: float) -> void:
	if clock_running:
		time += delta
	lightning.step(delta)
	_apply()
	_place_mirror()

func _apply() -> void:
	state = WardHour.at(hour, rain, sky)
	state.fog_density = state.fog_density * clear_air + mist
	if lamps_held >= 0.0:
		state.lamps = lamps_held
	if lightning.light > 0.0:
		state.flash(lightning.light)
	_set_global(&"ward_time", time)
	_set_global(&"ward_sunlight", _with(state.sunlight, state.rain))
	_set_global(&"ward_light_up", _with(state.light_up, state.night))
	_set_global(&"ward_light_down", _with(state.light_down, state.day))
	_set_global(&"ward_zenith", _with(state.zenith, state.lamps))
	_set_global(&"ward_horizon", _with(state.horizon, state.city))
	_set_global(&"ward_broken_signs", float(signs_stutter()))
	var sun := state.towards_sun
	_set_global(&"ward_sun", Vector4(sun.x, sun.y, sun.z, state.adverts))
	_tug_lamp_now = _tug_lamp()
	_set_global(&"ward_tug_lamp", _tug_lamp_now)
	if _lamps_moved or absf(state.lamps - _lamps_filled) > 0.004:
		_lamps_moved = false
		_lamps_filled = state.lamps
		var lamps := _gather_lamps(false)
		@warning_ignore("integer_division")
		lamps_lit = lamps.size() / WardLamps.NUMBERS
		_on_gpu(_lamps.fill.bind(shared, lamps, state.lamps))
		_tug_lamps_at = Vector3.INF
	var tug_at := tug.global_position if tug != null else Vector3.ZERO
	if _tug_lamps_at.distance_to(tug_at) > MOVED:
		_tug_lamps_at = tug_at
		_on_gpu(_lamps.add_moving.bind(shared, _gather_lamps(true), state.lamps))
	_since_shadows += 1
	if sun.distance_to(_sun_drawn) > 0.001 or (_since_shadows >= (LIGHT_SHADOW_FRAMES if light_touch else SHADOW_FRAMES) and _movers_moved()):
		_draw_shadows()

func _tug_lamp() -> Vector4:
	if tug == null or not tug.is_inside_tree() or not tug.is_visible_in_tree():
		return Vector4.ZERO
	var at := tug.global_position + Vector3(0, 3.2, 0)
	return Vector4(at.x, at.y, at.z, TUG_LAMP * tug_lamps * smoothstep(0.05, 0.5, state.lamps))

func _movers_moved() -> bool:
	for i in movers.size():
		if i >= _movers_drawn.size() or movers[i].global_position.distance_to(_movers_drawn[i]) > MOVED:
			return true
	return false

func _draw_shadows() -> void:
	_sun_drawn = state.towards_sun
	_since_shadows = 0
	_movers_drawn.assign(movers.map(func(mover: Node3D) -> Vector3: return mover.global_position))
	var middle := _shadows_round()
	_sun_camera.look_at_from_position(middle + _sun_drawn * SUN_FAR, middle)
	var view := _sun_camera.global_transform.affine_inverse()
	_set_global(&"ward_shadow_x", _row(view, 0, 1.0 / SUN_REACH, 0.5))
	_set_global(&"ward_shadow_y", _row(view, 1, -1.0 / SUN_REACH, 0.5))
	var depth := SUN_FAR_CLIP - SUN_NEAR_CLIP
	_set_global(&"ward_shadow_z", _row(view, 2, -1.0 / depth, -SUN_NEAR_CLIP / depth))
	_sun_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _shadows_round() -> Vector3:
	return SUN_AT

static func _row(view: Transform3D, axis: int, scale: float, offset: float) -> Vector4:
	return Vector4(view.basis.x[axis] * scale, view.basis.y[axis] * scale, view.basis.z[axis] * scale, view.origin[axis] * scale + offset)

static func _with(c: Color, a: float) -> Vector4:
	return Vector4(c.r, c.g, c.b, a)

static func _set_global(uniform: StringName, value: Variant) -> void:
	RenderingServer.global_shader_parameter_set(uniform, value)

func _gather_lamps(on_the_tug: bool) -> PackedFloat32Array:
	var lamps := PackedFloat32Array()
	for node in get_tree().get_nodes_in_group(LAMP_GROUP):
		var piece := node as WardPiece
		if (tug != null and tug.is_ancestor_of(piece)) != on_the_tug or not piece.is_visible_in_tree():
			continue
		var at := piece.global_transform
		for i in range(0, piece.glows.size(), 8):
			var p := at * Vector3(piece.glows[i], piece.glows[i + 1], piece.glows[i + 2])
			lamps.append_array([p.x, p.y, p.z, piece.glows[i + 6], piece.glows[i + 3], piece.glows[i + 4], piece.glows[i + 5], piece.glows[i + 7]])
	return lamps

func _place_mirror() -> void:
	if _followed == null or not is_instance_valid(_followed) or not _followed.is_inside_tree():
		return
	var size := Vector2i(Vector2(_followed.get_viewport().get_visible_rect().size) * _mirror_scale())
	var viewport := _followed.get_viewport()
	if viewport is Window:
		size = Vector2i(Vector2((viewport as Window).size) * viewport.scaling_3d_scale * _mirror_scale())
	_mirror.size = size.max(Vector2i(2, 2))
	_mirror_camera.fov = _followed.fov
	_mirror_camera.keep_aspect = _followed.keep_aspect
	_mirror_camera.near = _followed.near
	_mirror_camera.far = _followed.far
	_mirror_eye = _followed.global_position
	_mirror_camera.global_transform = mirrored(_followed.global_transform)

func _mirror_scale() -> float:
	return LIGHT_MIRROR_SCALE if light_touch else MIRROR_SCALE

# The camera's reflection in the water, turned back into a right-handed one: its picture comes out upside down
static func mirrored(camera: Transform3D) -> Transform3D:
	const FLIP := Vector3(1, -1, 1)
	var basis := camera.basis.orthonormalized()
	return Transform3D(Basis(basis.x * FLIP, -basis.y * FLIP, basis.z * FLIP), camera.origin * FLIP)

func _helper_view(size: Vector2i, from_sun: bool) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED if from_sun else SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	view.positional_shadow_atlas_size = 0
	var camera := Camera3D.new()
	var capture := WardCapture.new()
	capture.shared = shared
	capture.from_sun = from_sun
	capture.city_x = city_x
	var compositor := Compositor.new()
	compositor.compositor_effects = [capture]
	camera.compositor = compositor
	camera.environment = _environment
	view.add_child(camera)
	add_child(view)
	camera.current = true
	return view

# --- Render thread ---

func uniforms_for(data: RenderData, size: Vector2i) -> RID:
	var mirrored_here := data.get_render_scene_data().get_cam_transform().origin.distance_to(_mirror_eye) < 0.5
	var scene := data.get_render_scene_data()
	var camera := scene.get_cam_transform()
	var projection := scene.get_cam_projection()
	var b := camera.basis
	var o := camera.origin
	var numbers := PackedFloat32Array([b.x.x, b.x.y, b.x.z, 0, b.y.x, b.y.y, b.y.z, 0, b.z.x, b.z.y, b.z.z, 0, o.x, o.y, o.z, 1,
		1.0 / projection.x.x, absf(1.0 / projection.y.y), projection.z.z, projection.w.z,
		size.x, size.y, maxf(1.0, size.y / 1080.0), (1.0 if ink_on_people else 0.0) + (0.0 if mirrored_here else 2.0)])
	for pair: Array in [[state.sunlight, state.rain], [state.light_up, state.night], [state.light_down, state.day],
			[state.zenith, state.lamps], [state.horizon, state.city]]:
		_append(numbers, pair[0], pair[1])
	numbers.append_array([state.towards_sun.x, state.towards_sun.y, state.towards_sun.z, state.adverts])
	_append(numbers, state.fog, state.fog_density)
	_append(numbers, state.deep, time)
	_append(numbers, state.shallow, 1.0 if lines_on_the_lens else 0.0)
	var lamp := _tug_lamp_now
	numbers.append_array([lamp.x, lamp.y, lamp.z, lamp.w])
	numbers.append_array([slant, sky.clouds, sky.stars, streak_length])
	var rd := RenderingServer.get_rendering_device()
	var bytes := numbers.to_byte_array()
	var key := data.get_render_scene_buffers().get_instance_id()
	if not _uniforms.has(key):
		_uniforms[key] = rd.uniform_buffer_create(bytes.size())
	rd.buffer_update(_uniforms[key], 0, bytes.size(), bytes)
	return _uniforms[key]

static func _append(numbers: PackedFloat32Array, c: Color, a: float) -> void:
	numbers.append_array([c.r, c.g, c.b, a])

func _free_all() -> void:
	var rd := RenderingServer.get_rendering_device()
	for buffer: RID in _uniforms.values():
		rd.free_rid(buffer)
	_uniforms.clear()
	_lamps.free_buffers()
	shared.free_textures()
