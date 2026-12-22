extends GdUnitTestSuite
# A neon sign near the canal smears its colour across the water below it

func _sign(at: Vector3) -> NeonSign:
	var sign: NeonSign = auto_free(NeonSign.new())
	add_child(sign)
	sign.global_position = at
	return sign

func test_a_sign_on_the_quay_reflects_on_the_nearest_water() -> void:
	var spot: Variant = NeonReflection.water_spot(Vector3(0, 6, WardBuilder.CANAL_HALF + 3.0))
	assert_object(spot).is_not_null()
	assert_bool(WardBuilder.WATER_RECTS[0].has_point(Vector2(spot.x, spot.z))).is_true()
	assert_float(spot.z).is_less(WardBuilder.CANAL_HALF)
	assert_float(spot.y).is_equal_approx(NeonReflection.WATER_Y, 0.001)

func test_a_sign_back_from_the_water_has_no_reflection() -> void:
	assert_object(NeonReflection.water_spot(Vector3(0, 6, WardBuilder.CANAL_HALF + NeonReflection.REACH + 2.0))).is_null()

func test_the_reflection_survives_the_sign_being_rebuilt() -> void:
	var sign := _sign(Vector3(0, 6, 12))
	sign.reflect_at(Vector3(0, NeonReflection.WATER_Y, 8))
	sign.text = "SOBA"
	assert_int(_reflections(sign).size()).is_equal(1)
	assert_vector(_reflections(sign)[0].global_position).is_equal_approx(Vector3(0, NeonReflection.WATER_Y, 8), Vector3.ONE * 0.001)

func test_the_reflection_dims_with_the_sign() -> void:
	var sign := _sign(Vector3(0, 6, 12))
	sign.reflect_at(Vector3(0, NeonReflection.WATER_Y, 8))
	sign.flicker = NeonSign.Flicker.NONE
	var bright: float = _reflections(sign)[0].energy()
	sign.dim = lerpf(DuskWave.DAY_DIM, 1.0, 0.5)
	assert_float(_reflections(sign)[0].energy()).is_equal_approx(bright * 0.5, 0.001)

func test_the_reflection_is_gone_by_day_and_back_when_the_sign_lights() -> void:
	var sign := _sign(Vector3(0, 6, 12))
	sign.reflect_at(Vector3(0, NeonReflection.WATER_Y, 8))
	sign.dim = DuskWave.sign_dim(1.0, 0.0)
	assert_bool(_reflections(sign)[0].visible).is_false()
	sign.dim = DuskWave.sign_dim(0.3, 1.0)
	assert_bool(_reflections(sign)[0].visible).is_true()

func test_the_reflection_takes_the_signs_colour_and_fades_out_far_away() -> void:
	var sign := _sign(Vector3(0, 6, 12))
	sign.color = Color(0.1, 0.9, 1.0)
	sign.reflect_at(Vector3(0, NeonReflection.WATER_Y, 8))
	var reflection: NeonReflection = _reflections(sign)[0]
	assert_object(reflection.tint()).is_equal(Color(0.1, 0.9, 1.0))
	assert_float(reflection.visibility_range_end).is_greater(0.0)
	assert_int(reflection.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

func _reflections(sign: NeonSign) -> Array:
	return sign.get_children().filter(func(c: Node) -> bool: return c is NeonReflection)

func test_only_big_signs_low_on_a_facade_reflect() -> void:
	var big := _sign(Vector3(0, 6, 12))
	assert_bool(NeonReflection.worth_reflecting(big)).is_true()
	var clutter := _sign(Vector3(0, 6, 12))
	clutter.cast_light = false
	assert_bool(NeonReflection.worth_reflecting(clutter)).is_false()
	var rooftop := _sign(Vector3(0, NeonReflection.HIGHEST_SIGN + 4.0, 12))
	assert_bool(NeonReflection.worth_reflecting(rooftop)).is_false()
