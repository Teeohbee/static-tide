extends GdUnitTestSuite
# The float and rod on the barge: a fish dragging the float fast leaves a wake, and the strike snaps the rod up.

var barge: Barge

func before_test() -> void:
	barge = auto_free(Barge.new())
	add_child(barge)
	await get_tree().process_frame
	barge.show_line(barge.cast_point(15.0))

func test_the_shortest_cast_lands_in_open_water_past_the_bow() -> void:
	var ahead := (barge.cast_point(0.0) - barge.global_position).dot(barge.forward())
	assert_float(ahead).is_greater(Barge.LINE_HOME + 0.5)
	assert_float(Barge.LINE_HOME).is_greater(Barge.BOW_TIP)

func test_a_float_dragged_fast_trails_a_wake_and_a_still_one_doesnt() -> void:
	for frame in 30:
		barge._trail_the_float(1.0 / 60.0)
	assert_bool(barge._wake.visible).is_false()
	for frame in 20:
		barge.bobber.global_position += barge.basis.x * 0.08  # 4.8 m a second
		barge._trail_the_float(1.0 / 60.0)
	assert_bool(barge._wake.visible).is_true()
	# Behind the float, not ahead of it
	assert_float((barge._wake.global_position - barge.bobber.global_position).dot(barge.basis.x)).is_less(0.0)

func test_a_jumper_clears_the_water_and_falls_back_in() -> void:
	barge.leap(FishDb.get_fish("petal_ray"), 1.0, 0.6)
	assert_bool(barge.is_leaping()).is_true()
	var highest := -INF
	for frame in 40:
		barge._fly_the_leaper(1.0 / 60.0)
		if barge.is_leaping():
			highest = maxf(highest, barge._leaper.global_position.y)
	assert_float(highest).is_greater(0.6)
	assert_bool(barge.is_leaping()).is_false()

func test_a_catch_comes_up_out_of_the_water_and_lands_on_the_deck() -> void:
	barge.lift_catch(FishDb.get_fish("chrome_carp"), 1.2)
	assert_bool(barge.has_catch()).is_true()
	var highest := -INF
	var flops := 0
	for frame in 80:
		barge._lift_the_catch(1.0 / 60.0)
		highest = maxf(highest, barge.catch_position().y)
		flops += int(barge.take_catch_hit_deck())
	assert_float(highest).is_greater(barge._deck_spot().y)  # Over the rail, not through it
	assert_float(barge.catch_position().distance_to(barge._deck_spot())).is_less(0.01)
	assert_int(flops).is_equal(1)
	barge.clear_catch()
	assert_bool(barge.has_catch()).is_false()

func test_skipping_the_lift_drops_the_fish_on_deck_at_once() -> void:
	barge.lift_catch(FishDb.get_fish("chrome_carp"), 1.2)
	barge.finish_lift()
	assert_float(barge.catch_position().distance_to(barge._deck_spot())).is_less(0.01)
	assert_bool(barge.take_catch_hit_deck()).is_true()

func test_the_strike_snaps_the_rod_up_and_it_settles_bowed_by_the_tension() -> void:
	barge.set_hook()
	var struck := barge.rod.rotation.x
	assert_float(struck).is_greater(Barge.ROD_FIGHT)
	for frame in 90:
		barge.strain(0.9, 1.0, 1.0 / 60.0)
	assert_float(barge.rod.rotation.x).is_less(Barge.ROD_FIGHT - 0.25)
	assert_float(barge.rod.rotation.z).is_less(0.0)  # Swung toward the running fish
	barge.hide_line()
	assert_float(barge.rod.rotation.z).is_equal(0.0)

# --- The rod's tier dresses the float, the reel's the line ---

func test_each_rod_tier_has_its_own_float() -> void:
	var kinds: Array = []
	for level in 3:
		barge.dress({"rod": level}, [])
		kinds.append(barge.float_kind)
	assert_array(kinds).is_equal(["quill", "bite_light", "camera"])

func test_the_bite_light_blinks_on_a_nibble_and_burns_on_the_bite() -> void:
	barge.dress({"rod": 1}, [])
	barge.float_signal = ""
	barge._light_the_float(0.1)
	var idle := barge.float_light_energy()
	barge.float_signal = "nibble"
	var seen := {}
	for frame in 30:
		barge._light_the_float(1.0 / 60.0)
		seen[snappedf(barge.float_light_energy(), 0.01)] = true
	assert_int(seen.size()).is_greater(1)  # Blinking, not steady
	barge.float_signal = "bite"
	barge._light_the_float(0.1)
	assert_float(barge.float_light_energy()).is_greater(idle * 3.0)

func test_the_plain_float_has_no_light_to_signal_with() -> void:
	barge.dress({"rod": 0}, [])
	barge.float_signal = "bite"
	barge._light_the_float(0.1)
	assert_float(barge.float_light_energy()).is_equal(0.0)

func test_a_better_reel_lights_the_line() -> void:
	var glows: Array = []
	for level in 3:
		barge.dress({"reel": level}, [])
		glows.append(barge.line_material.albedo_color.a)
	assert_float(glows[1]).is_greater(glows[0])
	assert_float(glows[2]).is_greater(glows[1])
