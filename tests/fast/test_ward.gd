extends GameSuite
# The ward builds, and the main loop works end to end without a controller: start a game, fish, land a catch,
# sell it to Rui and talk to Hex.

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)

func test_it_opens_on_the_title() -> void:
	assert_int(ward.mode).is_equal(Ward.Mode.TITLE)
	assert_bool(ward.title.visible).is_true()

func test_the_barge_stays_on_the_water() -> void:
	ward._start_game(true)
	for i in 600:
		ward.barge.drive(Vector2(0, -1), 1.0 / 60.0)
	assert_bool(WardBuilder.in_water(ward.barge.position)).is_true()
	assert_float(ward.barge.position.z).is_greater(-WardBuilder.CANAL_HALF)

func test_every_spot_and_local_is_reachable_from_the_water() -> void:
	for spot in WardBuilder.SPOTS:
		assert_bool(WardBuilder.in_water(WardBuilder.SPOTS[spot])).override_failure_message(spot).is_true()
	ward._start_game(true)
	for local in WardBuilder.LOCALS:
		# Somewhere on the water within talking distance
		var p: Vector3 = WardBuilder.LOCALS[local]
		var found := false
		for dx in range(-8, 9):
			for dz in range(-8, 9):
				var q := p + Vector3(dx, 0, dz)
				if WardBuilder.in_water(q) and Vector2(q.x, q.z).distance_to(Vector2(p.x, p.z)) < Ward.LOCAL_RADIUS - 0.5:
					found = true
		assert_bool(found).override_failure_message(local).is_true()

func test_fish_land_sell_and_decode() -> void:
	ward._start_game(true)
	ward.barge.position = WardBuilder.SPOTS.canal
	assert_str(ward.nearest_spot()).is_equal("canal")
	ward.start_fishing("canal")
	assert_int(ward.mode).is_equal(Ward.Mode.FISHING)
	ward.land(FishDb.get_fish("glowfin_minnow"))
	assert_int(ward.mode).is_equal(Ward.Mode.CARD)
	assert_bool(ward.card.visible).is_true()
	ward._resume_fishing()
	ward.land(FishDb.get_fish("shard_1"))
	ward.stop_fishing()
	assert_int(GameState.cooler.size()).is_equal(1)
	# Rui: the first visit is her introduction, then the stall menu
	ward.talk_to("rui")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_int(ward.mode).is_equal(Ward.Mode.MENU)
	ward._on_menu_chosen("sell")
	assert_int(GameState.cooler.size()).is_equal(0)
	assert_int(GameState.credits).is_greater(0)
	# Hex decodes the drive
	ward.dialogue.visible = false
	ward.talk_to("hex")
	assert_array(GameState.decoded).is_equal(["shard_1"])
	# And it was all saved
	GameState.load_from_disk()
	assert_array(GameState.decoded).is_equal(["shard_1"])

func test_the_retro_filter_toggles_from_the_pause_menu() -> void:
	ward._start_game(true)
	var start: bool = ward.retro_filter
	ward._open_pause()
	ward._on_menu_chosen("retro")
	assert_bool(ward.retro_filter).is_equal(not start)
	assert_int(int((ward.grade.material as ShaderMaterial).get_shader_parameter("mode"))).is_equal(1 if not start else 0)
	assert_int(ward.mode).is_equal(Ward.Mode.MENU)
	ward._on_menu_chosen("retro")
	assert_bool(ward.retro_filter).is_equal(start)

func test_the_barge_can_sail_up_the_side_canal_to_the_drain() -> void:
	ward._start_game(true)
	ward.barge.position = Vector3(27, 0, 0)
	for i in 900:
		ward.barge.drive(Vector2(0, -1), 1.0 / 60.0)
	assert_float(ward.barge.position.z).is_less(-40.0)
	ward.barge.position = WardBuilder.SPOTS.drain
	assert_str(ward.nearest_spot()).is_equal("drain")

func test_rui_menu_closes_while_she_talks() -> void:
	ward._start_game(true)
	GameState.talked_to["rui"] = true
	ward.talk_to("rui")
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_bool(ward.menu.visible).is_true()
	ward._on_menu_chosen("chat")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	assert_bool(ward.menu.visible).is_false()
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_bool(ward.menu.visible).is_true()

func test_moored_boats_block_the_barge() -> void:
	ward._start_game(true)
	var boat: Vector3 = WardBuilder.MOORED[-1][0]
	ward.barge.position = Vector3(boat.x, 0, 0)
	for i in 300:
		ward.barge.drive(Vector2(0, 1), 1.0 / 60.0)
	assert_float(ward.barge.position.z).is_less(boat.z - 2.0)

func test_signs_and_windows_turn_down_by_day() -> void:
	GameState.hour = 23.0
	ward._apply_time_of_day(true)
	var night: float = ward.builder.kit.glow.get_shader_parameter("energy")
	assert_bool(ward._neon_signs.is_empty()).is_false()
	GameState.hour = 13.0
	ward._apply_time_of_day(true)
	assert_float(ward.builder.kit.glow.get_shader_parameter("energy")).is_less(night)
	assert_float(ward._neon_signs[0].dim).is_less(1.0)

func test_the_barge_can_sail_down_the_washline_cut_to_the_arcade() -> void:
	ward._start_game(true)
	ward.barge.position = Vector3(-17, 0, 0)
	for i in 900:
		ward.barge.drive(Vector2(0, 1), 1.0 / 60.0)
	assert_float(ward.barge.position.z).is_greater(60.0)
	assert_str(WardBuilder.region_at(ward.barge.position)).is_equal("washline")
	ward.barge.position = WardBuilder.SPOTS.arcade
	assert_str(ward.nearest_spot()).is_equal("arcade")

func test_the_barge_can_sail_out_through_the_floodgate_into_the_estuary() -> void:
	ward._start_game(true)
	ward.barge.position = Vector3(60, 0, 0)
	for i in 900:
		ward.barge.drive(Vector2(1, 0), 1.0 / 60.0)
	assert_float(ward.barge.position.x).is_greater(WardBuilder.SEAWALL_X + 20.0)
	assert_str(WardBuilder.region_at(ward.barge.position)).is_equal("halcyon")
	# And no further than Upper Halcyon's harbour boom
	for i in 3000:
		ward.barge.drive(Vector2(1, 0), 1.0 / 60.0)
	assert_float(ward.barge.position.x).is_less(OuterWard.BOOM_X)

func test_the_seawall_holds_either_side_of_the_floodgate() -> void:
	for z in [-30.0, -12.0, 12.0, 40.0]:
		assert_bool(WardBuilder.in_water(Vector3(WardBuilder.SEAWALL_X + 4.0, 0, z))).override_failure_message(str(z)).is_false()
	assert_bool(WardBuilder.in_water(Vector3(WardBuilder.SEAWALL_X + 4.0, 0, 0))).is_true()

func test_the_estuary_light_blocks_the_barge() -> void:
	var light: Vector3 = WardBuilder.OBSTACLES[0][0]
	assert_bool(WardBuilder.in_water(light)).is_false()
	assert_bool(WardBuilder.in_water(WardBuilder.SPOTS.estuary)).is_true()

func test_sailing_into_a_new_part_of_the_map_names_it() -> void:
	ward._start_game(true)
	ward.barge.position = Vector3(140, 0, 30)
	ward._roam(1.0 / 60.0, false)
	assert_str(ward.hud.place_name).is_equal("Halcyon Estuary")

func test_the_skyline_dims_its_windows_by_day() -> void:
	GameState.hour = 23.0
	ward._apply_time_of_day(true)
	assert_float(ward.builder.outer.skyline_material.get_shader_parameter("day")).is_less(0.05)
	GameState.hour = 13.0
	ward._apply_time_of_day(true)
	assert_float(ward.builder.outer.skyline_material.get_shader_parameter("day")).is_greater(0.9)
