extends HeardSuite
# The buoy's bell, with each flash and from where the buoy is

func before_test() -> void:
	await super()
	out.barge.set_process(false)
	_stand(Vector2(-100, 60))

# Still on the water here, the clock just short of a flash, and nothing else to hear
func _stand(at: Vector2) -> void:
	for it in out.night.lying:
		it.at = Vector2(5000, 5000)
	out.barge.position = Vector3(at.x, 0, at.y)
	out.barge.velocity = Vector3.ZERO

func _until_a_stroke() -> void:
	_forget()
	for frame in 400:
		await _wait(STEP)
		if "buoy_bell" in heard:
			return
	fail("It never rang")

func test_it_rings_once_with_every_flash() -> void:
	await _until_a_stroke()
	assert_bool(out._buoy_lamp.visible).is_true()
	assert_float(fposmod(out.look.time, NightOut.FLASH.x)).is_less(0.05)
	await _wait(NightOut.FLASH.x * 3.0 - 0.1)
	assert_int(heard.count("buoy_bell")).is_equal(3)

func test_it_comes_from_the_side_the_buoy_is_on() -> void:
	for turned: float in [PI / 2.0, -PI / 2.0]:
		var to := NightMap.BUOY - out.barge.at()
		out.barge.heading = atan2(-to.x, -to.y) + turned  # The buoy's to starboard, then to port
		out.rig.snap(CameraRig.Shot.SAIL)
		out._sail_view = out.rig.camera.global_transform
		await _until_a_stroke()
		assert_float(Audio.side_of("buoy_bell") * signf(turned)).override_failure_message(str(turned)).is_greater(0.5)

func test_its_quieter_and_duller_further_off_and_gone_past_250_metres() -> void:
	var last := INF
	var dulled := INF
	for metres: float in [10.0, 50.0, 120.0, 200.0, 249.0]:
		assert_float(BuoySound.loud_db(metres, true)).is_less(last)
		assert_float(BuoySound.dulled_above(metres)).is_less(dulled)
		last = BuoySound.loud_db(metres, true)
		dulled = BuoySound.dulled_above(metres)
	assert_float(BuoySound.loud_db(251.0, true)).is_equal(Audio.SILENT_DB)
	_stand(NightMap.BUOY + Vector2(-248, 0))
	await _until_a_stroke()
	_stand(NightMap.BUOY + Vector2(-252, 0))
	_forget()
	await _wait(NightOut.FLASH.x * 2.0)
	assert_array(heard).not_contains(["buoy_bell"])

func test_its_louder_once_youve_turned_for_home() -> void:
	assert_float(BuoySound.loud_db(100.0, true) - BuoySound.loud_db(100.0, false)).is_equal_approx(9.0, 0.001)

func test_beside_the_buoy_it_hardly_leans_to_a_side() -> void:
	assert_float(BuoySound.side(Vector2(3, 0), Vector2.RIGHT)).is_less(0.2)
	assert_float(BuoySound.side(Vector2(60, 0), Vector2.RIGHT)).is_equal_approx(BuoySound.SIDE, 0.001)

func test_it_rings_twice_when_a_will_take_you_home() -> void:
	out.night.sail_to(Vector2(-100, 60))
	_stand(Vector2(-10, 10))
	await _until_a_stroke()
	await _wait(1.0)
	assert_int(heard.count("buoy_bell")).is_equal(2)
	assert_array(out.hud.prompts.prompts).contains([["A", "Head home"]])

func test_it_rings_on_while_you_haul() -> void:
	_to_the_console()
	_stand(Vector2(-100, 60))
	await _until_a_stroke()

func test_a_pause_or_the_game_going_away_stops_it_where_it_is_and_giving_up_ends_it() -> void:
	_never_end(["buoy_bell"])
	await _until_a_stroke()
	out.open_menu(out.pause_menu())
	await _wait(0.1)
	assert_bool(Audio.is_cue_playing("buoy_bell")).is_false()
	_forget()
	await _wait(NightOut.FLASH.x * 2.0)
	assert_array(heard).not_contains(["buoy_bell"])
	out.close_menu_and_resume()
	await _until_a_stroke()
	out.focus_pause.hold()
	_forget()
	await _wait(NightOut.FLASH.x * 2.0)
	assert_array(heard).not_contains(["buoy_bell"])
	assert_bool(Audio.is_cue_playing("buoy_bell")).is_false()
	get_tree().paused = false
	await _until_a_stroke()
	out.queue_free()
	await _wait(0.5)
	assert_bool(Audio.is_cue_playing("buoy_bell")).is_false()
	assert_array(Audio.cue_players.filter(func(player: AudioStreamPlayer) -> bool: return player.stream_paused)).is_empty()
