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
		Helmsman.sail(ward.barge, Vector2(0, -1), 1.0 / 60.0)
	assert_bool(WardPlaces.in_water(ward.barge.position)).is_true()

func test_every_spot_mooring_and_local_can_be_reached_by_tug() -> void:
	var start := Vector2(WardPlaces.BARGE_START.x, WardPlaces.BARGE_START.z)
	var targets := WardPlaces.SPOTS.duplicate()
	for dock: String in WardPlaces.DOCKS:
		targets[dock] = WardPlaces.DOCKS[dock].barge
	for local: String in WardPlaces.LOCALS:
		targets[local] = WardRoute.hailing_place(WardPlaces.local(local), Ward.LOCAL_RADIUS, Ward.SPOT_RADIUS)
	for target: String in targets:
		var to := Vector2(targets[target].x, targets[target].z)
		ward._start_game(true)
		for waypoint: Vector2 in WardRoute.by_water(start, to):
			_sail_to(waypoint)
		var near := Ashore.DOCK_RADIUS - 1.0 if WardPlaces.DOCKS.has(target) else 1.0
		_sail_to(to, near)
		var away := Vector2(ward.barge.position.x, ward.barge.position.z).distance_to(to)
		assert_float(away).override_failure_message("%s: %.1f m short" % [target, away]).is_less(near + 0.5)

func _sail_to(to: Vector2, near := 1.0) -> void:
	for frame in 1500:
		var away := to - Vector2(ward.barge.position.x, ward.barge.position.z)
		if away.length() < near:
			return
		Helmsman.sail(ward.barge, away.normalized() * clampf(away.length() / 5.0, 0.3, 0.8), 1.0 / 60.0)

func test_the_tug_never_sails_through_anything() -> void:
	ward._start_game(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for leg in 60:
		var stick := Vector2.RIGHT.rotated(rng.randf() * TAU)
		for frame in 120:
			Helmsman.sail(ward.barge, stick, 1.0 / 60.0)
			assert_float(WardPlaces.hull_clearance(ward.barge.position, ward.barge.heading)).is_greater(-0.35)

func test_a_tug_driven_into_any_corner_can_back_out() -> void:
	ward._start_game(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for attempt in 40:
		ward.barge.position = WardPlaces.SPOTS.values()[attempt % 6]
		ward.barge.velocity = Vector3.ZERO
		ward.barge.heading = rng.randf() * TAU
		for push in 4:
			var stick := Vector2.RIGHT.rotated(rng.randf() * TAU)
			for frame in 90:
				Helmsman.sail(ward.barge, stick, 1.0 / 60.0)
		var wedged_at := ward.barge.position
		var astern := Vector2(sin(ward.barge.heading), cos(ward.barge.heading))
		var furthest := 0.0
		for stick: Vector2 in [astern, -astern, astern.orthogonal(), -astern.orthogonal()]:
			for frame in 120:
				Helmsman.sail(ward.barge, stick, 1.0 / 60.0)
				furthest = maxf(furthest, ward.barge.position.distance_to(wedged_at))
		assert_float(furthest).override_failure_message("wedged at %s, heading %.2f" % [wedged_at, ward.barge.heading]).is_greater(1.5)

func test_the_city_stays_out_of_reach() -> void:
	ward._start_game(true)
	ward.barge.position = Vector3(26, 0, -50)
	for frame in 1500:
		Helmsman.sail(ward.barge, Vector2(0, -1), 1.0 / 60.0)
	assert_float(ward.barge.position.z).is_greater(WardPlaces.LIMIT.position.y)

func test_continuing_an_old_save_starts_afloat_where_the_ward_is_open() -> void:
	ward._start_game(true)
	GameState.save()
	ward.barge.position = Vector3(140, 0, 30)
	ward._start_game(false)
	assert_vector(ward.barge.position).is_equal(WardPlaces.BARGE_START)
	assert_float(WardPlaces.hull_clearance(ward.barge.position, ward.barge.heading)).is_greater(2.0)

func test_fish_land_sell_and_meet_hex() -> void:
	ward._start_game(true)
	ward.barge.position = WardPlaces.SPOTS.canal
	assert_str(ward.nearest_spot()).is_equal("canal")
	ward.start_fishing()
	var reel: ReelApp = ward.active_reel()
	reel.session.fish = FishDb.get_fish("glowfin_minnow")
	reel.session.state = FishingSession.State.CAUGHT
	reel.tick(0.016, false, false)
	assert_int(reel.screen).is_equal(ReelApp.Screen.LANDED)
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
	# Hex introduces herself
	ward.dialogue.visible = false
	ward.talk_to("hex")
	assert_bool(GameState.talked_to.get("hex", false)).is_true()
	# And it was all saved
	GameState.load_from_disk()
	assert_bool(GameState.talked_to.get("hex", false)).is_true()
	assert_int(GameState.cooler.size()).is_equal(0)

func test_the_retro_filter_toggles_from_the_settings_menu() -> void:
	ward._start_game(true)
	var start: bool = ward.retro_filter
	ward.open_menu(SettingsMenu.new(ward))
	ward._on_menu_chosen("retro")
	assert_bool(ward.retro_filter).is_equal(not start)
	assert_int(int((ward.grade.material as ShaderMaterial).get_shader_parameter("mode"))).is_equal(1 if not start else 0)
	assert_int(ward.mode).is_equal(Ward.Mode.MENU)
	ward._on_menu_chosen("retro")
	assert_bool(ward.retro_filter).is_equal(start)

func test_rui_menu_closes_while_she_talks() -> void:
	ward._start_game(true)
	GameState.talked_to["rui"] = true
	ward.talk_to("rui")
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_bool(ward.menu.is_open()).is_true()
	ward._on_menu_chosen("chat")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	assert_bool(ward.menu.is_open()).is_false()
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_bool(ward.menu.is_open()).is_true()

func test_sailing_into_a_new_part_of_the_map_names_it() -> void:
	ward._start_game(true)
	ward.barge.position = Vector3(40, 0, 10)
	ward.mode_controllers[Ward.Mode.ROAM].process(1.0 / 60.0, WardInput.for_frame(false, false))
	assert_str(ward.hud.place_name).is_equal("Halcyon Estuary")

# --- Ashore ---

func _walk_straight(target: Vector3) -> void:
	for frame in 900:
		var to := Vector2(target.x - ward.walker.position.x, target.z - ward.walker.position.z)
		if to.length() < 0.15:
			return
		ward.walker.walk(to.normalized() * minf(1.0, to.length() * 2.0), 1.0 / 60.0)

func _walk_to(target: Vector3, reach := 0.3) -> void:
	var steps := WardRoute.on_foot(ward.builder.walk_map, ward.walker.position, target, reach)
	assert_bool(steps.is_empty()).override_failure_message("no way to %s" % target).is_false()
	for step in steps:
		if step.link.is_empty():
			_walk_straight(step.at)
		else:
			assert_str(ward.walking.target_now().get("text", "")).override_failure_message("at %s, wanting %s" % [ward.walker.position, step.link]).is_equal(step.link.text)
			ward.walker.place(ward.builder.walk_map, step.link.to, step.link.facing)
	ward.walker.velocity = Vector3.ZERO

func test_dock_walk_into_ruis_shop_talk_and_sail_away() -> void:
	ward._start_game(true)
	ward.barge.position = WardPlaces.DOCKS.jetty.barge + Vector3(1.5, 0, 0)
	(ward.mode_controllers[Ward.Mode.ROAM] as RoamMode).process(0.0, WardInput.for_frame(false, false))
	assert_str(ward.hud.prompt_bar.prompts[0][1]).is_equal("Step ashore at Fuel Landing")
	ward.shore.go("jetty")
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	assert_bool(ward.walker.visible).is_true()
	assert_bool(ward.barge.fisher.visible).is_false()
	assert_str(ward.walking.target_now().id).is_equal("gangplank")
	# Up through the towers and over the bridge to Rui at her stall: it's dusk, so she's out front
	_walk_to(WardPlaces.on_front_b(7.5, 1.95, WardPlaces.GALLERY_B_Y))
	assert_str(ward.walking.target_now().get("id", "")).is_equal("rui")
	ward.walking.talk_on_foot("rui")
	_talk_through()
	assert_int(ward.mode).is_equal(Ward.Mode.MENU)
	ward._on_menu_chosen("leave")
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	_walk_to(WardPlaces.rui_door(), 1.2)
	assert_str(ward.walking.target_now().get("id", "")).override_failure_message("stuck at %s" % ward.walker.position).is_equal("door")
	ward.shore.enter_shop()
	assert_bool(ward.shore.inside).is_true()
	assert_bool(ward.look.indoors).is_true()
	# Rui's still out at her stall, so the counter's empty
	_walk_straight(WardShop.at(Vector3(0.9, 0, -1.0)))
	assert_str(ward.walking.target_now().get("id", "")).is_not_equal("rui")
	assert_float(ward.builder.locals.rui.global_position.distance_to(ward.shore.rui_stall)).is_less(0.01)
	# Out, back down to the landing and aboard
	_walk_straight(WardShop.at(WardShop.DOOR))
	assert_str(ward.walking.target_now().get("id", "")).is_equal("door")
	ward.shore.leave_shop()
	assert_bool(ward.shore.inside).is_false()
	assert_bool(ward.look.indoors).is_false()
	_walk_to(WardPlaces.DOCKS.jetty.step, 0.5)
	assert_str(ward.walking.target_now().id).is_equal("gangplank")
	ward.shore.board()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.barge.can_move).is_true()
	assert_bool(ward.barge.fisher.visible).is_true()

func test_the_fisher_stays_on_the_decks() -> void:
	ward._start_game(true)
	for dock: String in WardPlaces.DOCKS:
		ward.shore.go(dock)
		for dir: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]:
			for i in 400:
				ward.walker.walk(dir, 1.0 / 60.0)
			var p := Vector2(ward.walker.position.x, ward.walker.position.z)
			assert_bool(ward.builder.walk_map.can_stand(p, Walker.RADIUS)).override_failure_message("%s: %s" % [dock, p]).is_true()

func test_everywhere_you_can_walk_there_is_a_way_back() -> void:
	ward._start_game(true)
	var decks := ward.builder.walk_map
	var step: Vector3 = WardPlaces.DOCKS.jetty.step
	var seen := WardRoute.reachable(decks, step)
	assert_int(seen.size()).is_greater(500)
	for link: Dictionary in decks.links:
		assert_bool(WardRoute.on_foot(decks, link.to, step, 0.5).is_empty()).override_failure_message("stranded at %s" % link.to).is_false()

func test_everyone_ashore_can_be_walked_up_to() -> void:
	ward._start_game(true)
	var people := ward.walking.talker_spots()
	people.erase("regular")
	for id: String in people:
		var found := false
		for dock: String in ["jetty", "drain"]:
			found = found or not WardRoute.on_foot(ward.builder.walk_map, WardPlaces.DOCKS[dock].step, people[id], WalkMode.TALK_RADIUS - 0.1).is_empty()
		assert_bool(found).override_failure_message(id).is_true()

func _talk_through() -> void:
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()

func test_tying_up_holds_the_barge_at_the_mooring_and_runs_the_gangplank_to_the_quay() -> void:
	ward._start_game(true)
	var d: Dictionary = WardPlaces.DOCKS.drain
	ward.barge.position = d.barge + Vector3(1.0, 0, 0.5)
	ward.barge.velocity = Vector3(2, 0, 0)
	ward.shore.go("drain")
	assert_str(ward.shore.dock).is_equal("drain")
	assert_vector(ward.barge.position).is_equal(d.barge)
	assert_float(ward.barge.heading).is_equal(d.heading)
	assert_vector(ward.barge.velocity).is_equal(Vector3.ZERO)
	assert_bool(ward.barge.can_move).is_false()
	assert_bool(ward.shore.gangplank.visible).is_true()
	var plank_end: Vector3 = ward.shore.gangplank.global_position + ward.shore.gangplank.global_basis.z * -((ward.shore.gangplank.mesh as BoxMesh).size.z / 2.0)
	assert_float(Vector2(plank_end.x, plank_end.z).distance_to(Vector2(d.step.x, d.step.z))).is_less(0.5)
	assert_float(ward.walker.global_position.distance_to(d.step)).is_less(0.05)
	assert_str(ward.hud.place_name).is_equal(d.name)
	ward.shore.board()
	assert_bool(ward.shore.gangplank.visible).is_false()
	assert_str(ward.shore.dock).is_equal("")

func test_hex_and_the_locals_talk_on_foot() -> void:
	ward._start_game(true)
	ward.shore.go("jetty")
	_walk_to(WardPlaces.local("hex"), 1.6)
	assert_str(ward.walking.target_now().get("id", "")).is_equal("hex")
	ward.walking.talk_on_foot("hex")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	_talk_through()
	assert_str(ward.menu.title_label.text).is_equal("HEX // REPAIR")  # Her workshop menu, then back to walking
	ward._on_menu_chosen("leave")
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	assert_bool(GameState.talked_to.get("hex", false)).is_true()
	ward.shore.board()
	ward.shore.go("drain")
	_walk_to(WardPlaces.passersby().bo[0], 1.6)
	assert_str(ward.walking.target_now().get("id", "")).is_equal("bo")
	ward.walking.talk_on_foot("bo")
	_talk_through()
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	# The ship log comes back to walking too
	ward.ship_log.open()
	ward._set_mode(Ward.Mode.LOG)
	ward._resume_free()
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)

func test_going_to_the_title_brings_the_fisher_aboard() -> void:
	ward._start_game(true)
	ward.shore.go("jetty")
	ward.shore.enter_shop()
	ward.shore.reset()
	assert_str(ward.shore.dock).is_equal("")
	assert_bool(ward.shore.inside).is_false()
	assert_bool(ward.walker.visible).is_false()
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
	# Bait
	ward._on_menu_chosen("bait")
	assert_str(ward.menu.title_label.text).is_equal("BAIT")
	ward._on_menu_chosen("buy_shrimp")
	assert_int(GameState.bait.shrimp).is_equal(10)
	assert_str(GameState.current_bait).is_equal("shrimp")
	ward._close_menu()
	assert_str(ward.menu.title_label.text).is_equal("BAIT & NOODLES")
	# A gift
	ward._on_menu_chosen("gift")
	assert_str(ward.menu.title_label.text).is_equal("GIVE A GIFT")
	ward._on_menu_chosen("give_0")
	assert_int(GameState.friendship.rui).is_equal(Locals.LOVE)
	assert_int(GameState.cooler.size()).is_equal(0)

func test_the_bait_is_chosen_while_charging_and_used_by_the_cast() -> void:
	ward._start_game(true)
	GameState.add_bait("shrimp", 2)
	GameState.current_bait = "shrimp"
	ward.barge.position = WardPlaces.SPOTS.canal
	GameState.current_bait = "worm"
	ward.start_fishing()
	var reel: ReelApp = ward.active_reel()
	assert_bool(reel.session.fish.is_empty()).is_false()
	GameState.cycle_bait(1)
	# Charge, then let go: the cast picks again for the shrimp and uses one
	reel.tick(0.3, true, true)
	reel.tick(1.0 / 60.0, false, false)
	assert_int(reel.session.state).is_equal(FishingSession.State.FLYING)
	assert_str(reel.cast_bait).is_equal("shrimp")
	assert_int(GameState.bait.shrimp).is_equal(1)

func test_upgrades_are_bought_at_the_shops_and_show_on_the_barge() -> void:
	ward._start_game(true)
	GameState.credits = 5000
	# Rui: stall menu, then her gear
	GameState.talked_to["rui"] = true
	ward.talk_to("rui")
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	ward._on_menu_chosen("gear")
	assert_str(ward.menu.title_label.text).is_equal("TACKLE AND GEAR")
	ward._on_menu_chosen("buy:reel")
	assert_int(GameState.reel_tier).is_equal(2)
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)  # Rui says something about it
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_str(ward.menu.title_label.text).is_equal("TACKLE AND GEAR")
	ward._close_menu()  # Back goes to Rui's stall, not the water
	assert_str(ward.menu.title_label.text).is_equal("BAIT & NOODLES")
	# Hex: her lines, then the workshop
	ward._close_menu()
	ward.talk_to("hex")
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_str(ward.menu.title_label.text).is_equal("HEX // REPAIR")
	ward._on_menu_chosen("work")
	ward._on_menu_chosen("buy:engine")
	ward._on_menu_chosen("buy:tank")
	ward.dialogue.visible = false
	assert_float(ward.barge.max_speed).is_greater(Barge.MAX_SPEED)
	assert_int(ward.barge.dressing.get_child_count()).is_greater(2)
	# The cabin: stock the tank from the cooler, and order decor
	ward._close_menu()
	GameState.record_catch("chrome_carp", 3.0)
	ward.open_menu(CabinMenu.new(ward))
	assert_str(ward.menu.title_label.text).is_equal("CABIN")
	ward._on_menu_chosen("tank")
	ward._on_menu_chosen("stock:0")
	assert_int(GameState.tank.size()).is_equal(1)
	assert_int(ward.barge.dressing._fish.size()).is_equal(1)
	ward._close_menu()
	ward._on_menu_chosen("catalogue")
	ward._on_menu_chosen("buy:koi_sign")
	assert_bool(GameState.owns("koi_sign")).is_true()
	ward._close_menu()
	assert_str(ward.menu.title_label.text).is_equal("CABIN")
	ward._on_menu_chosen("rest")
	GameState.load_from_disk()
	assert_bool(GameState.owns("koi_sign")).is_true()
	assert_int(GameState.tank.size()).is_equal(1)

func test_the_fishing_session_gets_the_rod_and_sonar() -> void:
	ward._start_game(true)
	GameState.upgrades = {"rod": 2, "sonar": 1, "hammock": 1}
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.start_fishing()
	var session: FishingSession = ward.active_reel().session
	assert_float(session.bite_window).is_equal(Upgrades.bite_window(GameState.upgrades))
	assert_float(session.wait_scale).is_less(0.75)
	ward.mode_controllers[Ward.Mode.FISH].process(1.0 / 60.0, WardInput.for_frame(false, false))
	assert_str(ward.fishing_hud.fish_name).is_equal(String(session.fish.name))  # The sonar names what's there
	assert_str(ward.sonar_report("market")).starts_with("SONAR")

func test_deep_sonar_counts_the_fish_the_season_and_weather_bring() -> void:
	ward._start_game(true)
	var checked := 0
	for day in range(1, Calendar.SEASON_DAYS * Calendar.SEASONS.size() + 1):
		GameState.day = day
		GameState.hour = 12.0
		for spot: String in FishDb.SPOTS:
			var biting := FishDb.candidates(spot, 12.0, {}, {}, Calendar.conditions(day)).filter(
				func(fish: Dictionary) -> bool: return fish.kind == "fish")
			assert_str(ward.sonar_report(spot)).override_failure_message("%s, day %d" % [spot, day]).contains("and %d you don't" % biting.size())
			checked += 1
	assert_int(checked).is_greater(100)

# The Signal trace shows CAM 02, a live camera on the rig at the stern. It only renders while the trace is open.
func test_the_trace_shows_a_live_camera_on_the_rig() -> void:
	ward._start_game(true)
	ward.barge.position = WardPlaces.SPOTS.canal
	assert_int(ward.feed.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	GameState.start_night("canal")
	ward.open_terminal("trace")
	ward._animate_world(0.016)
	assert_object(ward.terminal.trace_view.feed).is_same(ward.feed.get_texture())
	assert_int(ward.feed.render_target_update_mode).is_equal(SubViewport.UPDATE_ALWAYS)
	assert_bool(ward.feed_camera.global_transform.is_equal_approx(ward.rig_camera())).is_true()
	ward.terminal.close_app()
	ward._animate_world(0.016)
	assert_int(ward.feed.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)

func test_freeing_the_ward_frees_its_builder() -> void:
	var spare: Ward = load("res://world/ward.tscn").instantiate()
	add_child(spare)
	var builder_ref: WeakRef = weakref(spare.builder)
	var look_ref: WeakRef = weakref(spare.look)
	spare.free()
	assert_object(builder_ref.get_ref()).is_null()
	assert_object(look_ref.get_ref()).is_null()

func test_starting_to_fish_under_way_brings_the_barge_up_short_at_the_spot() -> void:
	ward._start_game(true)
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.barge.heading = -PI / 2
	ward.barge.velocity = Vector3(Barge.MAX_SPEED, 0, 0)
	ward.start_fishing()
	for frame in 120:
		ward.barge.drive(0.0, 0.0, 1.0 / 60.0)
	assert_float(ward.barge.position.distance_to(WardPlaces.SPOTS.canal)).is_less(0.01)

func test_rui_keeps_her_stall_by_day_and_dusk_and_her_shop_at_night() -> void:
	assert_bool(Locals.rui_in_shop(Clock.Phase.DAY)).is_false()
	assert_bool(Locals.rui_in_shop(Clock.Phase.DUSK)).is_false()
	assert_bool(Locals.rui_in_shop(Clock.Phase.NIGHT)).is_true()

func test_rui_goes_into_her_shop_when_night_falls_and_out_again_by_morning() -> void:
	ward._start_game(true)
	ward._process(1.0 / 60.0)
	assert_float(ward.builder.locals.rui.global_position.distance_to(ward.shore.rui_stall)).is_less(0.01)
	GameState.night_site = "neon_canal"
	ward._process(1.0 / 60.0)
	assert_float(ward.builder.locals.rui.global_position.distance_to(WardShop.at(WardShop.RUI_SPOT))).is_less(0.01)
	GameState.night_site = ""
	ward._process(1.0 / 60.0)
	assert_float(ward.builder.locals.rui.global_position.distance_to(ward.shore.rui_stall)).is_less(0.01)

func test_at_night_rui_is_not_hailed_from_the_canal_but_talks_across_her_counter() -> void:
	ward._start_game(true)
	GameState.night_site = "neon_canal"
	ward._process(1.0 / 60.0)
	ward.barge.position = WardPlaces.local("rui")
	assert_array(ward.locals_to_hail()).not_contains(["rui"])
	ward.shore.go("jetty")
	ward.shore.enter_shop()
	var counter := WardShop.at(Vector3(0.9, 0, -1.0))
	_walk_straight(counter)
	assert_str(ward.walking.target_now().get("id", "")).is_equal("rui")
	ward.shore.leave_shop()


