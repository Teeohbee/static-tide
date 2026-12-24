class_name NightLook
extends WardLook
# The ward's look over the whole flooded ward: the sun's shadows go with the tug

const SHADOW_STEP := 2.0
const ALONE_FROM := 70.0  # Metres from home where the night starts to close in...
const ALONE_BY := 360.0  # ...and where it's as dark as it gets
const ALONE := Color(0.36, 0.43, 0.58)
const CITY_ALONE := 0.4

var surface := ShaderMaterial.new()
var sea: NightSea
var weather: NightWeather
var strike := 0.0  # Lightning, 1 as it hits and gone in a third of a second
var struck_at := 0.0  # Which way, in radians round from north
var steadiness := 1.0
var wet := 0.0  # The lens, 0 to 1
var work_lamp := Vector4.ZERO  # Where the lamp over the line is, and how bright
var sonar_light := Vector4.ZERO  # The same for the light off the sonar's screen
var soaked := 0.0  # A sheet of spray running down it
var _seed := 0.0
var _sea_buffer: RID
var _still_buffer: RID

func _init() -> void:
	_picture = NightPicture.new()
	_finish = NightFinish.new()
	surface.shader = preload("res://lookdev/night/night_surface.gdshader")
	for texture: StringName in [&"noise_map", &"advert_sheet"]:
		surface.set_shader_parameter(texture, SURFACE.get_shader_parameter(texture))
	dress(surface)

# Out far the night is darker and colder, and the city's glow doesn't reach
func _apply() -> void:
	super()
	_set_global(&"ward_work_lamp", work_lamp)
	_set_global(&"ward_sonar_light", sonar_light)
	if tug == null:
		return
	var away := Vector2(tug.global_position.x, tug.global_position.z).length()
	var alone := smoothstep(ALONE_FROM, ALONE_BY, away) * smoothstep(0.5, 1.0, state.night)
	var cast := Color.WHITE.lerp(ALONE, alone)
	for colour: StringName in [&"zenith", &"horizon", &"light_up", &"light_down", &"shallow", &"deep", &"fog"]:
		state.set(colour, (state.get(colour) as Color) * cast)
	state.city *= lerpf(1.0, CITY_ALONE, alone)
	state.adverts *= lerpf(1.0, CITY_ALONE, alone)
	if strike > 0.0:
		_light_the_sky(strike * steadiness)
	_set_global(&"ward_light_up", _with(state.light_up, state.night))
	_set_global(&"ward_light_down", _with(state.light_down, state.day))
	_set_global(&"ward_zenith", _with(state.zenith, state.lamps))
	_set_global(&"ward_horizon", _with(state.horizon, state.city))
	_set_global(&"ward_sun", Vector4(state.towards_sun.x, state.towards_sun.y, state.towards_sun.z, state.adverts))

func _draw_shadows() -> void:
	_sun_drawn = state.towards_sun
	_since_shadows = 0
	_movers_drawn.assign(movers.map(func(mover: Node3D) -> Vector3: return mover.global_position))
	var middle := SUN_AT if tug == null else tug.global_position.snappedf(SHADOW_STEP) + Vector3(0, 4, 0)
	_sun_camera.look_at_from_position(middle + _sun_drawn * SUN_FAR, middle)
	var view := _sun_camera.global_transform.affine_inverse()
	_set_global(&"ward_shadow_x", _row(view, 0, 1.0 / SUN_REACH, 0.5))
	_set_global(&"ward_shadow_y", _row(view, 1, -1.0 / SUN_REACH, 0.5))
	var depth := SUN_FAR_CLIP - SUN_NEAR_CLIP
	_set_global(&"ward_shadow_z", _row(view, 2, -1.0 / depth, -SUN_NEAR_CLIP / depth))
	_sun_view.render_target_update_mode = SubViewport.UPDATE_ONCE

const LIT_SKY := {&"zenith": Color(0.50, 0.58, 0.72), &"horizon": Color(0.80, 0.88, 0.96), &"light_up": Color(0.80, 0.88, 1.0),
	&"light_down": Color(0.05, 0.06, 0.09), &"fog": Color(0.13, 0.16, 0.23), &"shallow": Color(0.42, 0.52, 0.58), &"deep": Color(0.10, 0.15, 0.20)}

# The whole city goes black against a white sky
func _light_the_sky(amount: float) -> void:
	for colour: StringName in LIT_SKY:
		state.set(colour, (state.get(colour) as Color).lerp(LIT_SKY[colour], amount))
	state.city *= 1.0 - amount
	state.adverts *= 1.0 - 0.7 * amount

func lightning(closeness: float, facing: float) -> void:
	strike = lerpf(0.55, 1.0, closeness)
	struck_at = -facing + randf_range(-0.4, 0.4)

# Rain and spray on the lens: rain only when it's looking into the wind
func wet_the_lens(rain_in_it: float, delta: float) -> void:
	wet = lerpf(wet, rain_in_it, 1.0 - exp(-0.7 * delta))
	soaked = move_toward(soaked, 0.0, delta / 1.1)

func soak(force: float) -> void:
	wet = minf(1.0, wet + 0.45 * force)
	soaked = maxf(soaked, force)
	_seed = randf() * 50.0

# Foam holds a little light of its own, or a black night would swallow the sea
func foam() -> Color:
	return state.light_up.lerp(Color(0.62, 0.70, 0.74), 0.42 * state.night) if state != null else Color.WHITE

# The mirror lies level with the water round the tug
func _place_mirror() -> void:
	super()
	if _followed == null or tug == null or not weather.has("waves"):
		return
	var level := sea.height(Vector2(tug.global_position.x, tug.global_position.z))
	var seen := _followed.global_transform
	seen.origin.y -= level
	seen = mirrored(seen)
	seen.origin.y += level
	_mirror_camera.global_transform = seen

# How much home's lights hang in the air, 0 to 1
func _home_glow() -> float:
	return weather.murk() if weather.has("glow") else 0.0

# --- Render thread ---

# What night_sea.glslinc reads
func sea_uniforms() -> RID:
	var rd := RenderingServer.get_rendering_device()
	var turn := tug.global_basis.get_euler().y
	var shows := 1.0 if weather.has("waves") else 0.0
	var numbers := PackedFloat32Array([sea.swell * shows, sea.time, sea.gusts, sea.swell if weather.has("foam") else 0.0,
		tug.global_position.x, tug.global_position.z, sin(turn), cos(turn),
		weather.closeness, weather.front, strike * steadiness, struck_at, wet * steadiness, soaked * steadiness, _seed, _home_glow(),
		work_lamp.x, work_lamp.y, work_lamp.z, work_lamp.w])
	var bytes := numbers.to_byte_array()
	if not _sea_buffer.is_valid():
		_sea_buffer = rd.uniform_buffer_create(bytes.size())
	rd.buffer_update(_sea_buffer, 0, bytes.size(), bytes)
	return _sea_buffer

# What still_water.glslinc reads: eight signs, then the lamp
func still_uniforms() -> RID:
	var rd := RenderingServer.get_rendering_device()
	var bytes := _still_numbers().to_byte_array()
	if not _still_buffer.is_valid():
		_still_buffer = rd.uniform_buffer_create(bytes.size())
	rd.buffer_update(_still_buffer, 0, bytes.size(), bytes)
	return _still_buffer

func _still_numbers() -> PackedFloat32Array:
	var none := PackedFloat32Array()
	none.resize(40)
	return none

func _free_all() -> void:
	super()
	for buffer: RID in [_sea_buffer, _still_buffer]:
		if buffer.is_valid():
			RenderingServer.get_rendering_device().free_rid(buffer)
