extends GdUnitTestSuite
# The ward's signs say things a ward would say: checked Japanese, its own script, its own shop names

func test_every_ward_script_word_has_its_glyphs() -> void:
	for word: String in SignWords.WARD:
		assert_str(WardScript.missing(word)).override_failure_message(word).is_empty()

func test_ward_script_draws_tubes() -> void:
	var mesh := WardScript.mesh("velo", 0.4)
	assert_float(mesh.get_aabb().size.x).is_greater(1.0)
	assert_float(mesh.get_aabb().size.y).is_between(0.2, 0.6)

func test_ward_script_stacks_a_vertical_sign_downwards() -> void:
	var mesh := WardScript.mesh("v\ne\nl\no", 0.4)
	assert_float(mesh.get_aabb().size.y).is_greater(mesh.get_aabb().size.x * 2.0)

func test_no_two_ward_glyphs_are_drawn_the_same() -> void:
	var seen := {}
	for letter: String in WardScript.GLYPHS:
		var key := str(WardScript.GLYPHS[letter])
		assert_bool(seen.has(key)).override_failure_message("%s draws like %s" % [letter, seen.get(key)]).is_false()
		seen[key] = letter

func test_the_street_list_mixes_japanese_ward_script_and_shop_names() -> void:
	var japanese := SignWords.STREET.filter(func(w: String) -> bool: return SignWords.JAPANESE.has(w))
	var ward := SignWords.STREET.filter(func(w: String) -> bool: return w.begins_with(SignWords.WARD_MARK))
	assert_int(japanese.size()).is_greater_equal(5)
	assert_int(ward.size()).is_greater_equal(4)
	assert_int(SignWords.STREET.size() - japanese.size() - ward.size()).is_greater_equal(5)
	for stock: String in ["BAR", "SOBA", "TAROT", "VHS"]:
		assert_bool(SignWords.STREET.has(stock)).override_failure_message(stock).is_false()

func test_the_sign_font_has_latin_and_japanese() -> void:
	assert_bool(NeonSign.covers("KOI & COIL 9")).is_true()
	assert_bool(NeonSign.covers("営業中")).is_true()

func test_a_broken_vertical_sign_loses_one_letter_and_only_that_letter_s_light() -> void:
	var sign: NeonSign = auto_free(NeonSign.new())
	sign.flicker = NeonSign.Flicker.BROKEN
	sign.text = "M\nO\nT\nH"
	add_child(sign)
	sign._apply_energy(0.0)
	assert_float(sign._dead_mat.emission_energy_multiplier).is_equal(0.0)
	assert_float(sign._text_mat.emission_energy_multiplier).is_greater(0.0)
	assert_float(sign._light.light_energy).is_equal_approx(sign.light_energy * 0.75, 0.01)
