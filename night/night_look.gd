class_name NightLook
extends WardLook
# The ward's look over the whole flooded ward, with still water over what lies below and the lamp she sweeps

const SHADOW_STEP := 2.0
const ALONE_FROM := 70.0  # Metres from home where the night starts to close in...
const ALONE_BY := 260.0  # ...and where it's as dark as it gets
const ALONE := Color(0.15, 0.22, 0.30)
const CITY_ALONE := 0.3
const STRIKES_WITHIN := 0.4  # Radians either side of where you're looking
const SIGNS := 8  # still_water.glslinc has room for this many
const SHOWS := 0.85  # How much of a sign shows without the lamp

var surface := ShaderMaterial.new()
var sea: NightSea
var still: Array[Vector4] = []  # x, z, how wide, and 1 if the lamp tells it from salvage
var beam_way := Vector2(0, -1)
var beam_reach := 62.0
var beam := 1.0  # How bright the lamp she sweeps is
var work_lamp := Vector4.ZERO  # Where the lamp over the line is, and how bright
var sonar_light := Vector4.ZERO  # The same for the light off the sonar's screen
var console_lamp := Vector4.ZERO  # The same for the lamp over the console
var skyline := Vector2.ZERO  # How bright the city's own lights are, then its adverts
var struck_at := 0.0  # Which way the lightning is, in radians round from north
var afterglow := 0.0  # What is left of an amber sunset, low in the west
var haze := 0.0  # Over the far skyline
var at_work := 0.0  # 0 sailing to 1 at the console
var _sea_buffer: RID
var _still_buffer: RID

func _init() -> void:
	_picture = NightPicture.new()
	city_x = NightKit.CITY_WEST + 9.0
	surface.shader = preload("res://night/night_surface.gdshader")
	for texture: StringName in [&"noise_map", &"advert_sheet"]:
		surface.set_shader_parameter(texture, SURFACE.get_shader_parameter(texture))
	dress(surface)

func _ready() -> void:
	super()
	_mirror_camera.cull_mask &= ~SunkenCity.LAYER

# Out far the night is darker and colder, and the city's glow doesn't reach. The city itself stays bright
func _apply() -> void:
	super()
	_set_global(&"ward_work_lamp", work_lamp)
	_set_global(&"ward_sonar_light", sonar_light)
	if tug == null:
		return
	var lamp := beam_from()
	_set_global(&"ward_beam", beam_now())
	_set_global(&"ward_beam_from", Vector4(lamp.x, lamp.y, lamp.z, 0.0))
	var away := Vector2(tug.global_position.x, tug.global_position.z).length()
	var alone := smoothstep(ALONE_FROM, ALONE_BY, away) * smoothstep(0.5, 1.0, state.night)
	var cast := Color.WHITE.lerp(ALONE, alone * (1.0 - lightning.light))
	for colour: StringName in [&"zenith", &"horizon", &"light_up", &"light_down", &"shallow", &"deep", &"fog"]:
		state.set(colour, (state.get(colour) as Color) * cast)
	skyline = Vector2(state.city, state.adverts)
	state.city *= lerpf(1.0, CITY_ALONE, alone)
	_set_global(&"ward_light_up", _with(state.light_up, state.night))
	_set_global(&"ward_light_down", _with(state.light_down, state.day))
	_set_global(&"ward_zenith", _with(state.zenith, state.lamps))
	_set_global(&"ward_horizon", _with(state.horizon, skyline.x))
	_set_global(&"ward_sun", Vector4(state.towards_sun.x, state.towards_sun.y, state.towards_sun.z, skyline.y))

# Somewhere in view, or its bolt would mostly go unseen
func strike(closeness: float) -> void:
	super(closeness)
	if _followed != null:
		struck_at = randf_range(-STRIKES_WITHIN, STRIKES_WITHIN) - _followed.global_rotation.y

func _hold_the_signs(material: ShaderMaterial) -> void:
	super(material)
	if material != surface:
		super(surface)

# The bolt itself: only with every effect on
func bolt() -> float:
	return lightning.light if screen_effects == GameSettings.EFFECTS_FULL else 0.0

# Which way the lamp points, how bright and how far. It's out while you're at the console
func beam_now() -> Vector4:
	return Vector4(beam_way.x, beam_way.y, beam * (1.0 - at_work), beam_reach)

func beam_from() -> Vector3:
	return tug.global_position + Vector3(0, RhodaKit.LAMP_HEIGHT, 0)

func _tug_lamp() -> Vector4:
	return super().lerp(console_lamp, at_work)

# The sun's shadows go with the tug
func _shadows_round() -> Vector3:
	return SUN_AT if tug == null else tug.global_position.snappedf(SHADOW_STEP) + Vector3(0, 4, 0)

# The mirror lies level with the water round the tug
func _place_mirror() -> void:
	super()
	if _followed == null or tug == null:
		return
	var level := sea.height(Vector2(tug.global_position.x, tug.global_position.z))
	var seen := _followed.global_transform
	seen.origin.y -= level
	seen = mirrored(seen)
	seen.origin.y += level
	_mirror_camera.global_transform = seen

# Draws nothing of the ward while something covers it
func rest(covered: bool) -> void:
	get_viewport().disable_3d = covered
	_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED if covered else SubViewport.UPDATE_ALWAYS

func _exit_tree() -> void:
	get_viewport().disable_3d = false
	super()

# --- Render thread ---

# What night_sea.glslinc reads
func sea_uniforms() -> RID:
	_sea_buffer = _fill(_sea_buffer, sea_numbers())
	return _sea_buffer

func sea_numbers() -> PackedFloat32Array:
	var turn := tug.global_basis.get_euler().y
	return PackedFloat32Array([sea.swell, sea.time, bolt(), struck_at,
		tug.global_position.x, tug.global_position.z, sin(turn), cos(turn),
		work_lamp.x, work_lamp.y, work_lamp.z, work_lamp.w, afterglow, haze, sea.gusts.strength, 0.0,
		sea.gusts.middle.x, sea.gusts.middle.y, sea.gusts.way.x, sea.gusts.way.y])

# What still_water.glslinc reads: the signs, then the lamp
func still_uniforms() -> RID:
	var numbers := PackedFloat32Array()
	for i in SIGNS:
		var it := still[i] if i < still.size() else Vector4.ZERO
		numbers.append_array([it.x, it.y, it.z, it.w])
	var points := beam_now()
	numbers.append_array([points.x, points.y, points.z, points.w])
	numbers.append_array([tug.global_position.x, tug.global_position.z, SHOWS, 0.0])
	_still_buffer = _fill(_still_buffer, numbers)
	return _still_buffer

static func _fill(buffer: RID, numbers: PackedFloat32Array) -> RID:
	var rd := RenderingServer.get_rendering_device()
	var bytes := numbers.to_byte_array()
	if not buffer.is_valid():
		buffer = rd.uniform_buffer_create(bytes.size())
	rd.buffer_update(buffer, 0, bytes.size(), bytes)
	return buffer

func _free_all() -> void:
	super()
	for buffer: RID in [_sea_buffer, _still_buffer]:
		if buffer.is_valid():
			RenderingServer.get_rendering_device().free_rid(buffer)
