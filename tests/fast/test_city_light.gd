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
