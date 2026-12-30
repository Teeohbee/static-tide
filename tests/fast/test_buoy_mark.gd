extends HeardSuite
# Which way the buoy is, on screen, for anyone who can't hear its bell

func before_test() -> void:
	await super()
	out.barge.set_process(false)
	out.look.clock_running = false
	out.night.is_homeward = true
	for it in out.night.lying:
		it.at = Vector2(5000, 5000)
	_face_the_buoy(PI, 100.0)

func after_test() -> void:
	out.look.clock_running = true
	out.buoy_mark.is_calm = false
	super()

# This far off it and turned this far to port of it, with the buoy lit
func _face_the_buoy(turned: float, metres: float, is_lit := true) -> void:
	var at := NightMap.BUOY + Vector2(-metres, 0)
	out.barge.position = Vector3(at.x, 0, at.y)
	out.barge.velocity = Vector3.ZERO
	out.barge.heading = -PI / 2.0 + turned
	out.barge.rotation.y = out.barge.heading
	out.rig.snap(CameraRig.Shot.SAIL)
	out._sail_view = out.rig.camera.global_transform
	out.look.time = 0.4 if is_lit else 2.0

func test_out_of_sight_it_says_which_side_the_buoy_is_on() -> void:
	for side: float in [1.0, -1.0]:
		_face_the_buoy(side * PI / 2.0, 100.0)
		await _wait(0.05)
		assert_bool(out.buoy_mark.visible).is_true()
		assert_float(out.buoy_mark.way).is_equal(side)

func test_theres_no_mark_when_the_buoys_in_view_or_too_far_to_hear() -> void:
	for spot: Array in [[0.0, 100.0], [PI / 2.0, 260.0]]:
		_face_the_buoy(spot[0], spot[1])
		await _wait(0.05)
		assert_bool(out.buoy_mark.visible).override_failure_message(str(spot)).is_false()

func test_theres_no_mark_on_the_way_out_or_under_a_menu() -> void:
	await _wait(0.05)
	assert_bool(out.buoy_mark.visible).is_true()
	out.open_menu(out.pause_menu())
	await _wait(0.05)
	assert_bool(out.buoy_mark.visible).is_false()
	out.menu.close()
	out.night.is_homeward = false
	await _wait(0.05)
	assert_bool(out.buoy_mark.visible).is_false()

func test_it_lights_with_the_flash_or_stays_lit_with_screen_effects_turned_down() -> void:
	_face_the_buoy(PI / 2.0, 100.0, false)
	await _wait(0.05)
	assert_bool(out.buoy_mark.visible).is_false()
	out.settings.screen_effects = GameSettings.EFFECTS_REDUCED
	out.apply_settings()
	await _wait(0.05)
	assert_bool(out.buoy_mark.visible).is_true()
	out.settings.screen_effects = GameSettings.EFFECTS_FULL
	out.apply_settings()
