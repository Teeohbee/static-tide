extends GameSuite
# The canal shows it's moving: flecks and flotsam riding the flow, a fine grain, rain rings, behind a quality flag

@warning_ignore("unused_parameter")
func before(do_skip := true, skip_reason := "The old world's look; the game now runs in world_v2") -> void:
	pass

var ward: Variant

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)

func _water() -> ShaderMaterial:
	return ward.builder.kit.water as ShaderMaterial

func test_the_water_has_drifting_flecks_flotsam_grain_and_rain_rings() -> void:
	var names: Variant = _water().shader.get_shader_uniform_list().map(func(u: Dictionary) -> StringName: return u.name)
	for parameter: String in ["flow", "motion", "fleck_cell", "fleck_chance", "flotsam_cell", "flotsam_chance", "grain_strength", "ring_glint"]:
		assert_array(names).override_failure_message(parameter).contains([parameter])

func test_the_flag_follows_the_quality_preset() -> void:
	ward.weather.quality = NightRainEnvironment.Quality.HIGH
	ward._apply_light_quality()
	assert_bool(_water().get_shader_parameter("motion")).is_true()
	ward.weather.quality = NightRainEnvironment.Quality.STEAM_DECK
	ward._apply_light_quality()
	assert_bool(_water().get_shader_parameter("motion")).is_equal(false)
