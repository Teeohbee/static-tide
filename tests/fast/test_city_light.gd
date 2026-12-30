extends GdUnitTestSuite
# The city's light is written out twice, for the towers and for the sky and water; the two must stay the same (ADR 0013)

func _city_light(path: String, clock: String) -> String:
	var code := RegEx.create_from_string("//[^\\n]*").sub(FileAccess.get_file_as_string(path), "", true)
	var body := RegEx.create_from_string("vec3 show\\(float y\\) \\{([^}]*)\\}").search(code)
	assert_object(body).override_failure_message("no show() in " + path).is_not_null()
	if body == null:
		return path
	var timed := RegEx.create_from_string("\\b%s\\b" % clock).sub(body.get_string(1), "TIME", true)
	assert_str(timed).override_failure_message("show() in %s doesn't run on %s" % [path, clock]).contains("TIME")
	return RegEx.create_from_string("\\s+").sub(timed, " ", true)

func test_the_towers_and_the_sky_show_the_same_city_light() -> void:
	assert_str(_city_light("res://world_v2/look/ward_surface.gdshaderinc", "ward_time")) \
		.is_equal(_city_light("res://world_v2/look/ward_picture_parts.glslinc", "uT"))

# What a tower carries is taken apart again in the shader, so its lists and numbers have to be NightSkyline's

const SURFACE := "res://world_v2/look/ward_surface.gdshaderinc"

func _in_the_shader(pattern: String) -> PackedStringArray:
	var found := RegEx.create_from_string(pattern).search(FileAccess.get_file_as_string(SURFACE))
	assert_object(found).override_failure_message("the shader has no " + pattern).is_not_null()
	return found.strings if found else PackedStringArray(["", "nan"])

func test_the_shader_has_the_towers_lights_in_the_same_order() -> void:
	var colours: Array[Color] = []
	var list := _in_the_shader("TOWER_LIGHTS\\[5\\] = vec3\\[\\]\\((.*)\\);")[1]
	for it in RegEx.create_from_string("vec3\\(([^)]*)\\)").search_all(list):
		var parts := it.get_string(1).split_floats(",")
		colours.append(Color(parts[0], parts[1], parts[2]))
	assert_int(colours.size()).is_equal(NightSkyline.Light.size())
	assert_float(colours[NightSkyline.Light.AMBER].h).is_between(0.05, 0.12)
	assert_float(colours[NightSkyline.Light.AMBER].s).is_greater(0.7)
	assert_float(colours[NightSkyline.Light.CREAM].h).is_between(0.05, 0.15)
	assert_float(colours[NightSkyline.Light.CREAM].s).is_less(0.5)
	assert_float(colours[NightSkyline.Light.COLD].h).is_between(0.55, 0.65)
	assert_float(colours[NightSkyline.Light.COLD].v).is_greater(0.9)
	assert_float(colours[NightSkyline.Light.PINK].h).is_between(0.85, 0.95)
	assert_int(int(_in_the_shader("const int DARK = (\\d+);")[1])).is_equal(NightSkyline.Light.DARK)

func test_the_shader_reads_finishes_and_crowns_as_they_are_carried() -> void:
	assert_int(int(_in_the_shader("const int BANDS = (\\d+);")[1])).is_equal(NightSkyline.Finish.BANDS)
	assert_int(int(_in_the_shader("const int CROWN = (\\d+);")[1])).is_equal(NightSkyline.Finish.CROWN)
	var carried := _in_the_shader("fract\\(\\(v_extra\\.z - 1\\.0\\) \\* ([\\d.]+)\\) \\* ([\\d.]+);")
	assert_float(float(carried[1])).is_equal(float(NightSkyline.Light.size()))
	assert_float(float(carried[-1])).is_equal(float(NightSkyline.Finish.size()))
	assert_float(float(_in_the_shader("float high = own \\* ([\\d.]+);")[1])).is_equal(NightSkyline.HIGHEST)
	assert_float(float(_in_the_shader("return up < ([\\d.]+) \\?")[1])).is_equal_approx(1.0 - NightSkyline.CROWN, 0.001)

func test_the_shader_knows_which_signs_are_the_citys() -> void:
	var edges := _in_the_shader("v_world\\.z < (-[\\d.]+) \\|\\| v_world\\.x < (-[\\d.]+)")
	assert_float(float(edges[1])).is_equal(NightKit.CITY_NORTH)
	assert_float(float(edges[-1])).is_equal(NightKit.CITY_WEST)
