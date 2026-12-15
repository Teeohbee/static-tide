extends GdUnitTestSuite
# The quays read wet in the rain, and their kerb doesn't glow as a bright strip by day

func test_wet_pavers_go_glossy_in_the_rain() -> void:
	var pavers: ShaderMaterial = load("res://world/look/surfaces/wet_pavers.tres")
	assert_float(pavers.get_shader_parameter("wet_roughness")).is_less_equal(0.2)
	assert_float(pavers.get_shader_parameter("puddle_coverage")).is_greater_equal(0.5)

func test_the_kerb_is_no_brighter_than_the_paving_beside_it() -> void:
	assert_float(DistrictKit.KERB_COLOR.get_luminance()).is_less_equal(0.35)
