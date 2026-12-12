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
	assert_float(ward.barge.position.z).is_greater(-7.0)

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

# --- Ashore ---

func _walk_to(target: Vector2, frames := 900) -> void:
	for i in frames:
		var here := Vector2(ward.walker.position.x, ward.walker.position.z)
		var to := target - here
		if to.length() < 0.15:
			return
		ward.walker.walk(to.normalized() * minf(1.0, to.length() * 2.0), 1.0 / 60.0)

func _talk_through() -> void:
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()

func test_dock_walk_into_ruis_shop_talk_and_sail_away() -> void:
	ward._start_game(true)
	ward.barge.position = WardBuilder.DOCKS.jetty.barge + Vector3(1.5, 0, 0)
	assert_str(ward.nearest_dock()).is_equal("jetty")
	ward.go_ashore("jetty")
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	assert_bool(ward.walker.visible).is_true()
	assert_bool(ward.barge.fisher.visible).is_false()
	assert_bool(ward.at_gangplank()).is_true()
	# Off the jetty, round the stall, to Rui's door
	for p in [Vector2(-40.0, -6.8), Vector2(-42.4, -9.4), Vector2(-42.4, -11.6)]:
		_walk_to(p)
	assert_bool(ward.at_door()).override_failure_message("stuck at %s" % ward.walker.position).is_true()
	ward.enter_shop()
	assert_bool(ward.inside).is_true()
	assert_bool(ward.weather.get_node("Rain").visible).is_false()
	# Up to the counter, where Rui is now
	var counter := RuiShop.at(Vector3(0.9, 0, -1.0))
	_walk_to(Vector2(counter.x, counter.z))
	assert_str(ward.nearest_talker()).is_equal("rui")
	ward.talk_on_foot("rui")
	_talk_through()
	assert_int(ward.mode).is_equal(Ward.Mode.MENU)
	ward._on_menu_chosen("leave")
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	# Out, back down the jetty and aboard
	var door := RuiShop.at(RuiShop.DOOR)
	_walk_to(Vector2(door.x, door.z))
	assert_bool(ward.at_door()).is_true()
	ward.leave_shop()
	assert_bool(ward.inside).is_false()
	assert_bool(ward.weather.get_node("Rain").visible).is_true()
	assert_float(ward.builder.locals.rui.global_position.distance_to(ward._rui_stall)).is_less(0.01)
	var step: Vector3 = WardBuilder.DOCKS.jetty.step
	for p in [Vector2(-42.4, -9.4), Vector2(-40.0, -6.8), Vector2(step.x, step.z)]:
		_walk_to(p)
	assert_bool(ward.at_gangplank()).is_true()
	ward.board()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.barge.can_move).is_true()
	assert_bool(ward.barge.fisher.visible).is_true()

func test_the_fisher_stays_on_the_quay() -> void:
	ward._start_game(true)
	ward.go_ashore("home")
	for dir in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]:
		for i in 400:
			ward.walker.walk(dir, 1.0 / 60.0)
		var p := Vector2(ward.walker.position.x, ward.walker.position.z)
		assert_bool(ward.builder.walk_map.can_stand(p, Walker.RADIUS)).override_failure_message(str(p)).is_true()
		assert_float(p.y).is_greater(6.5)  # Never into the canal
		assert_float(p.y).is_less(12.5)  # Never into the towers

func test_hex_and_the_locals_talk_on_foot() -> void:
	ward._start_game(true)
	ward.go_ashore("drain")
	_walk_to(Vector2(30.0, -51.4))
	assert_str(ward.nearest_talker()).is_equal("hex")
	ward.talk_on_foot("hex")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	_talk_through()
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	assert_bool(GameState.talked_to.get("hex", false)).is_true()
	ward.board()
	ward.go_ashore("home")
	_walk_to(Vector2(5.0, 8.3))
	assert_str(ward.nearest_talker()).is_equal("bo")
	ward.talk_on_foot("bo")
	_talk_through()
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	# The fish log comes back to walking too
	ward.fish_log.open()
	ward._set_mode(Ward.Mode.LOG)
	ward._resume_free()
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)

func test_going_to_the_title_brings_the_fisher_aboard() -> void:
	ward._start_game(true)
	ward.go_ashore("jetty")
	ward.enter_shop()
	ward._reset_ashore()
	assert_str(ward.ashore).is_equal("")
	assert_bool(ward.inside).is_false()
	assert_bool(ward.walker.visible).is_false()
