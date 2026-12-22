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
	for spot: String in WardBuilder.SPOTS:
		assert_bool(WardBuilder.in_water(WardBuilder.SPOTS[spot])).override_failure_message(spot).is_true()
	ward._start_game(true)
	for local: String in WardBuilder.LOCALS:
		# Somewhere on the water within talking distance
		var p: Vector3 = WardBuilder.LOCALS[local]
		var found := false
		for dx in range(-8, 9):
			for dz in range(-8, 9):
				var q := p + Vector3(dx, 0, dz)
				if WardBuilder.in_water(q) and Vector2(q.x, q.z).distance_to(Vector2(p.x, p.z)) < Ward.LOCAL_RADIUS - 0.5:
					found = true
		assert_bool(found).override_failure_message(local).is_true()

func test_fish_land_sell_and_meet_hex() -> void:
	ward._start_game(true)
	ward.barge.position = WardBuilder.SPOTS.canal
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
	ward.settings.arcade_look = false
	ward.apply_settings()
	var start: bool = ward.retro_filter
	ward.open_menu(SettingsMenu.new(ward))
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
	assert_bool(ward.menu.is_open()).is_true()
	ward._on_menu_chosen("chat")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	assert_bool(ward.menu.is_open()).is_false()
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	assert_bool(ward.menu.is_open()).is_true()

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
	ward.barge.heading = PI  # Bow down the cut: pulling the stick back from facing north would back up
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

func test_floodgate_hazard_bands_face_the_approach_on_both_sides() -> void:
	var faces := {}
	for detail: MeshInstance3D in ward.get_node("Detail").find_children("*", "MeshInstance3D", true, false):
		if detail.material_override != ward.builder.kit.paint:
			continue
		var arrays := detail.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in points.size():
			var point := points[i]
			var colour := colours[i]
			if absf(colour.r - 0.85) > 0.01 or absf(colour.g - 0.65) > 0.01 or absf(colour.b - 0.1) > 0.01:
				continue
			if absf(point.x - WardBuilder.SEAWALL_X) > 10.0:
				continue
			var face := signf(point.x - WardBuilder.SEAWALL_X - 4.0)
			if absf(point.x - WardBuilder.SEAWALL_X - 4.0) > 4.5 and normals[i].x * face > 0.99:
				faces[Vector2(face, signf(point.z))] = true
	assert_int(faces.size()).is_equal(4)

func test_the_seawall_holds_either_side_of_the_floodgate() -> void:
	for z: float in [-30.0, -12.0, 12.0, 40.0]:
		assert_bool(WardBuilder.in_water(Vector3(WardBuilder.SEAWALL_X + 4.0, 0, z))).override_failure_message(str(z)).is_false()
	assert_bool(WardBuilder.in_water(Vector3(WardBuilder.SEAWALL_X + 4.0, 0, 0))).is_true()

func test_the_estuary_light_blocks_the_barge() -> void:
	var light: Vector3 = WardBuilder.OBSTACLES[0][0]
	assert_bool(WardBuilder.in_water(light)).is_false()
	assert_bool(WardBuilder.in_water(WardBuilder.SPOTS.estuary)).is_true()

func test_sailing_into_a_new_part_of_the_map_names_it() -> void:
	ward._start_game(true)
	ward.barge.position = Vector3(140, 0, 30)
	ward.mode_controllers[Ward.Mode.ROAM].process(1.0 / 60.0, WardInput.for_frame(false, false))
	assert_str(ward.hud.place_name).is_equal("Halcyon Estuary")

func test_the_skyline_dims_its_windows_by_day() -> void:
	GameState.hour = 23.0
	ward._apply_time_of_day(true)
	assert_float(ward.builder.outer.skyline_material.get_shader_parameter("day")).is_less(0.05)
	GameState.hour = 13.0
	ward._apply_time_of_day(true)
	assert_float(ward.builder.outer.skyline_material.get_shader_parameter("day")).is_greater(0.9)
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
	assert_str(ward.shore.nearest_dock()).is_equal("jetty")
	ward.shore.go("jetty")
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	assert_bool(ward.walker.visible).is_true()
	assert_bool(ward.barge.fisher.visible).is_false()
	assert_bool(ward.walking.at_gangplank()).is_true()
	# Off the jetty to Rui at her stall: it's dusk, so she's out front
	_walk_to(Vector2(-40.0, -9.3))
	_walk_to(Vector2(-45.4, -9.1))
	assert_str(ward.walking.nearest_talker()).is_equal("rui")
	ward.walking.talk_on_foot("rui")
	_talk_through()
	assert_int(ward.mode).is_equal(Ward.Mode.MENU)
	ward._on_menu_chosen("leave")
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	# Round the stall to her door
	for p: Vector2 in [Vector2(-43.6, -8.95), Vector2(-40.0, -9.3), Vector2(-42.4, -11.9), Vector2(-42.4, -14.1)]:
		_walk_to(p)
	assert_bool(ward.walking.at_door()).override_failure_message("stuck at %s" % ward.walker.position).is_true()
	ward.shore.enter_shop()
	assert_bool(ward.shore.inside).is_true()
	assert_bool(ward.weather.get_node("Rain").visible).is_false()
	# Rui's still out at her stall, so the counter's empty
	var counter := RuiShop.at(Vector3(0.9, 0, -1.0))
	_walk_to(Vector2(counter.x, counter.z))
	assert_str(ward.walking.nearest_talker()).is_not_equal("rui")
	assert_float(ward.builder.locals.rui.global_position.distance_to(ward.shore.rui_stall)).is_less(0.01)
	# Out, back down the jetty and aboard
	var door := RuiShop.at(RuiShop.DOOR)
	_walk_to(Vector2(door.x, door.z))
	assert_bool(ward.walking.at_door()).is_true()
	ward.shore.leave_shop()
	assert_bool(ward.shore.inside).is_false()
	assert_bool(ward.weather.get_node("Rain").visible).is_true()
	var step: Vector3 = WardBuilder.DOCKS.jetty.step
	for p: Vector2 in [Vector2(-42.4, -11.9), Vector2(-40.0, -9.3), Vector2(step.x, step.z)]:
		_walk_to(p)
	assert_bool(ward.walking.at_gangplank()).is_true()
	ward.shore.board()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.barge.can_move).is_true()
	assert_bool(ward.barge.fisher.visible).is_true()

func test_tying_up_holds_the_barge_at_the_mooring_and_runs_the_gangplank_to_the_quay() -> void:
	ward._start_game(true)
	var d: Dictionary = WardBuilder.DOCKS.drain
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

func test_the_fisher_stays_on_the_quay() -> void:
	ward._start_game(true)
	ward.shore.go("home")
	for dir: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]:
		for i in 400:
			ward.walker.walk(dir, 1.0 / 60.0)
		var p := Vector2(ward.walker.position.x, ward.walker.position.z)
		assert_bool(ward.builder.walk_map.can_stand(p, Walker.RADIUS)).override_failure_message(str(p)).is_true()
		assert_float(p.y).is_greater(WardBuilder.CANAL_HALF)  # Never into the canal
		assert_float(p.y).is_less(WardBuilder.FRONT)  # Never into the towers

func test_hex_and_the_locals_talk_on_foot() -> void:
	ward._start_game(true)
	ward.shore.go("drain")
	_walk_to(Vector2(30.0, -51.4))
	assert_str(ward.walking.nearest_talker()).is_equal("hex")
	ward.walking.talk_on_foot("hex")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	_talk_through()
	assert_str(ward.menu.title_label.text).is_equal("HEX // REPAIR")  # Her workshop menu, then back to walking
	ward._on_menu_chosen("leave")
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	assert_bool(GameState.talked_to.get("hex", false)).is_true()
	ward.shore.board()
	ward.shore.go("home")
	_walk_to(Vector2(5.0, 10.8))
	assert_str(ward.walking.nearest_talker()).is_equal("bo")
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
	ward.barge.position = WardBuilder.SPOTS.canal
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
	ward.barge.position = WardBuilder.SPOTS.canal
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
	ward.barge.position = WardBuilder.SPOTS.canal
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

# The builder and the outer ward used to hold each other, so neither was ever freed, and every ward leaked its
# kits, materials and random number generators
func test_freeing_the_ward_frees_its_builder() -> void:
	var spare: Ward = load("res://world/ward.tscn").instantiate()
	add_child(spare)
	var builder_ref: WeakRef = weakref(spare.builder)
	var outer_ref: WeakRef = weakref(spare.builder.outer)
	var kit_ref: WeakRef = weakref(spare.builder.kit)
	spare.free()
	assert_object(builder_ref.get_ref()).is_null()
	assert_object(outer_ref.get_ref()).is_null()
	assert_object(kit_ref.get_ref()).is_null()

func test_starting_to_fish_under_way_brings_the_barge_up_short_at_the_spot() -> void:
	ward._start_game(true)
	ward.barge.position = WardBuilder.SPOTS.canal
	ward.barge.heading = -PI / 2
	ward.barge.velocity = Vector3(Barge.MAX_SPEED, 0, 0)
	ward.start_fishing()
	for frame in 120:
		ward.barge.drive(Vector2.ZERO, 1.0 / 60.0)
	assert_float(ward.barge.position.distance_to(WardBuilder.SPOTS.canal)).is_less(0.01)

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
	assert_float(ward.builder.locals.rui.global_position.distance_to(RuiShop.at(RuiShop.RUI_SPOT))).is_less(0.01)
	GameState.night_site = ""
	ward._process(1.0 / 60.0)
	assert_float(ward.builder.locals.rui.global_position.distance_to(ward.shore.rui_stall)).is_less(0.01)

func test_at_night_rui_is_not_hailed_from_the_canal_but_talks_across_her_counter() -> void:
	ward._start_game(true)
	GameState.night_site = "neon_canal"
	ward._process(1.0 / 60.0)
	ward.barge.position = WardBuilder.LOCALS.rui
	assert_str(ward.nearest_local()).is_equal("")
	ward.shore.go("jetty")
	ward.shore.enter_shop()
	var counter := RuiShop.at(Vector3(0.9, 0, -1.0))
	_walk_to(Vector2(counter.x, counter.z))
	assert_str(ward.walking.nearest_talker()).is_equal("rui")
	ward.shore.leave_shop()


