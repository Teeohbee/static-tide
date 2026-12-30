extends GdUnitTestSuite
# The swell, and that the shader's copy of the sums matches

func _sea(swell: float) -> NightSea:
	var sea := NightSea.new()
	sea.swell = swell
	return sea

func test_calm_water_is_flat() -> void:
	assert_float(_sea(0.0).height(Vector2(-250, 90))).is_equal(0.0)

func test_the_swell_moves() -> void:
	var sea := _sea(NightSea.LIGHT)
	var out := Vector2(-250, 90)
	var was := sea.height(out)
	sea.time = 2.0
	assert_float(absf(sea.height(out) - was)).is_greater(0.01)

func test_home_is_sheltered_and_less_so_the_more_the_sea_gets_up() -> void:
	const HUNDRED_METRES_OUT := Vector2(-92, 54)
	for weather: String in NightSea.SWELLS:
		var swell: float = NightSea.SWELLS[weather]
		assert_float(NightSea.shelter(Vector2.ZERO, swell)).is_less(0.15)
		assert_float(NightSea.shelter(Vector2(-250, 90), swell)).is_greater(0.95)
	assert_float(NightSea.shelter(HUNDRED_METRES_OUT, NightSea.LIGHT)).is_less(0.5)
	assert_float(NightSea.shelter(HUNDRED_METRES_OUT, 1.0)).is_greater(0.95)

func test_the_shader_has_the_same_waves() -> void:
	var shader := FileAccess.get_file_as_string("res://night/night_sea.glslinc")
	var row := RegEx.create_from_string("WAVES\\[WAVE_COUNT\\] = vec4\\[\\]\\((.*)\\);").search(shader).get_string(1)
	var numbers := PackedFloat32Array()
	for number in RegEx.create_from_string("-?\\d+\\.\\d+").search_all(row):
		numbers.append(number.get_string().to_float())
	var ours := PackedFloat32Array()
	for way in _sea(1.0)._ways:
		ours.append_array([way.x, way.y, way.z, way.w])
	assert_int(numbers.size()).is_equal(ours.size())
	for i in ours.size():
		assert_float(numbers[i]).is_equal_approx(ours[i], 0.0001)
	for line: String in ["SHARP = %s" % NightSea.SHARP, "const vec3 LEE = vec3(%.1f, %.1f, %.2f)" % [NightSea.LEE.x, NightSea.LEE.y, NightSea.LEE.z],
			"STORM_LEE = vec2(%.1f, %.1f)" % [NightSea.STORM_LEE.x, NightSea.STORM_LEE.y], "LIGHT_SWELL = %.2f" % NightSea.LIGHT, "REEF = vec3(25.0, 120.0, 0.45)",
			"GUST = vec2(%.1f, %.1f)" % [NightGusts.LONG * 0.5, NightGusts.WIDE * 0.5],
			"GUST_EDGES = vec3(%.1f, %.1f, %.1f)" % [NightGusts.EDGES.x, NightGusts.EDGES.y, NightGusts.EDGES.z],
			"along = dot(off, sea.gust.zw)", "across = abs(dot(off, vec2(sea.gust.w, -sea.gust.z)))"]:
		assert_str(shader).contains(line)

func test_the_picture_and_the_surfaces_have_the_same_lamps() -> void:
	var lamps := RegEx.create_from_string("vec4\\(-?[\\d.]+, [\\d.]+, -?[\\d.]+, [\\d.]+\\)|\\tvec3\\([\\d., ]+\\)")
	var lists: Array[Array] = []
	for path: String in ["res://night/night_picture.glsl", "res://night/night_lights.gdshaderinc"]:
		lists.append(lamps.search_all(FileAccess.get_file_as_string(path)).map(func(m: RegExMatch) -> String: return m.get_string()))
	assert_array(lists[0]).is_not_empty()
	assert_array(lists[0]).is_equal(lists[1])

func test_the_shaders_have_the_buoy_and_home_where_the_map_does() -> void:
	for path: String in ["res://night/night_picture.glsl", "res://night/night_lights.gdshaderinc"]:
		assert_str(FileAccess.get_file_as_string(path)).contains("vec4(%.1f, %.1f, %.1f, " % [NightMap.BUOY.x, NightMap.BUOY_LAMP, NightMap.BUOY.y]).contains("FLASH = vec2(%.1f, %.1f)" % [NightOut.FLASH.x, NightOut.FLASH.y])
	assert_str(FileAccess.get_file_as_string("res://night/night_picture.glsl")).contains("min(p.z + %.1f, p.x + %.1f)" % [-NightKit.CITY_NORTH, -NightKit.CITY_WEST])
	assert_str(FileAccess.get_file_as_string("res://night/night_picture.glsl")).contains("HOME = vec2(%.1f, %.1f)" % [NightMap.HOME.x, NightMap.HOME.y])

func test_the_lamp_lights_the_water_and_what_stands_in_it_alike() -> void:
	var wedge := RegEx.create_from_string("const vec2 WEDGE = .*;")
	var found: Array[String] = []
	for path: String in ["res://night/still_water.glslinc", "res://night/night_lights.gdshaderinc"]:
		var line := wedge.search(FileAccess.get_file_as_string(path))
		found.append(line.get_string() if line != null else "")
	assert_str(found[0]).is_not_empty()
	assert_str(found[1]).is_equal(found[0])

func test_the_picture_shaders_compile() -> void:
	for path: String in ["res://night/night_picture.glsl", "res://world_v2/look/ward_picture.glsl"]:
		assert_str((load(path) as RDShaderFile).get_spirv().compile_error_fragment).override_failure_message("%s doesn't compile" % path).is_empty()
