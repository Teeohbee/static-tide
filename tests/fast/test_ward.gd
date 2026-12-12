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

func test_gifts_bait_and_orders_through_the_menus() -> void:
	ward._start_game(true)
	GameState.talked_to["rui"] = true
	GameState.day = 2
	GameState.credits = 100
	GameState.record_catch("chrome_carp", 2.0)
	ward.talk_to("rui")
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_bool(GameState.order.is_empty()).is_false()
	# Bait
	ward._on_menu_chosen("bait")
	assert_str(ward._menu_kind).is_equal("bait")
	ward._on_menu_chosen("buy_shrimp")
	assert_int(GameState.bait.shrimp).is_equal(10)
	assert_str(GameState.current_bait).is_equal("shrimp")
	ward._close_menu()
	assert_str(ward._menu_kind).is_equal("rui")
	# A gift
	ward._on_menu_chosen("gift")
	assert_str(ward._menu_kind).is_equal("gift_rui")
	ward._on_menu_chosen("give_0")
	assert_int(GameState.friendship.rui).is_equal(Locals.LOVE)
	assert_int(GameState.cooler.size()).is_equal(0)

func test_the_bait_is_chosen_while_charging_and_used_by_the_cast() -> void:
	ward._start_game(true)
	GameState.add_bait("shrimp", 2)
	GameState.current_bait = "shrimp"
	ward.barge.position = WardBuilder.SPOTS.canal
	GameState.current_bait = "worm"
	ward.start_fishing("canal")
	assert_bool(ward.session.fish.is_empty()).is_false()
	GameState.cycle_bait(1)
	# Charge, then let go: the cast picks again for the shrimp and uses one
	ward._fish(0.3, true, true)
	ward._fish(1.0 / 60.0, false, false)
	assert_int(ward.session.state).is_equal(FishingSession.State.WAITING)
	assert_str(ward._cast_bait).is_equal("shrimp")
	assert_int(GameState.bait.shrimp).is_equal(1)

func test_the_weather_sets_the_rain() -> void:
	GameState.day = 1
	ward._apply_weather()
	assert_float(ward.weather.rain).is_equal(Calendar.RAIN["drizzle"])
func test_upgrades_are_bought_at_the_shops_and_show_on_the_barge() -> void:
	ward._start_game(true)
	GameState.credits = 5000
	# Rui: stall menu, then her gear
	GameState.talked_to["rui"] = true
	ward.talk_to("rui")
	while ward.mode == Ward.Mode.DIALOGUE:  # She may post an order first
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	ward._on_menu_chosen("gear")
	assert_str(ward._menu_kind).is_equal("shop_rui")
	ward._on_menu_chosen("buy:reel")
	assert_int(GameState.reel_tier).is_equal(2)
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)  # Rui says something about it
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_str(ward._menu_kind).is_equal("shop_rui")
	ward._close_menu()  # Back goes to Rui's stall, not the water
	assert_str(ward._menu_kind).is_equal("rui")
	# Hex: her lines, then the workshop
	ward._close_menu()
	ward.talk_to("hex")
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_str(ward._menu_kind).is_equal("hex")
	ward._on_menu_chosen("work")
	ward._on_menu_chosen("buy:engine")
	ward._on_menu_chosen("buy:tank")
	ward.dialogue.visible = false
	assert_float(ward.barge.max_speed).is_greater(Barge.MAX_SPEED)
	assert_int(ward.barge.dressing.get_child_count()).is_greater(2)
	# The cabin: stock the tank from the cooler, and order decor
	ward._close_menu()
	GameState.record_catch("chrome_carp", 3.0)
	ward._open_cabin()
	assert_str(ward._menu_kind).is_equal("cabin")
	ward._on_menu_chosen("tank")
	ward._on_menu_chosen("stock:0")
	assert_int(GameState.tank.size()).is_equal(1)
	assert_int(ward.barge.dressing._fish.size()).is_equal(1)
	ward._close_menu()
	ward._on_menu_chosen("catalogue")
	ward._on_menu_chosen("buy:koi_sign")
	assert_bool(GameState.owns("koi_sign")).is_true()
	ward._close_menu()
	assert_str(ward._menu_kind).is_equal("cabin")
	ward._on_menu_chosen("rest")
	GameState.load_from_disk()
	assert_bool(GameState.owns("koi_sign")).is_true()
	assert_int(GameState.tank.size()).is_equal(1)

func test_the_fishing_session_gets_the_rod_and_sonar() -> void:
	ward._start_game(true)
	GameState.upgrades = {"rod": 2, "sonar": 1, "hammock": 1}
	ward.start_fishing("canal")
	assert_float(ward.session.bite_window).is_equal(Upgrades.bite_window(GameState.upgrades))
	assert_float(ward.session.wait_scale).is_less(0.75)
	assert_int(ward.overlay.sonar).is_equal(1)
	assert_str(ward.sonar_report("market")).starts_with("SONAR")
