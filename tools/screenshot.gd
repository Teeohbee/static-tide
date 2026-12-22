extends Node
# Saves screenshots of the ward for checking the look without a controller.
#   xvfb-run godot --path . res://tools/screenshot.tscn -- --out=/tmp/shots --hour=21 [--only=rpg|barge|foot|skyline]
# Takes one picture each of the title, roaming at the start, the market dock, the storm drain, the Washline Cut,
# the Sunken Arcade, the Floodgate, the estuary and Upper Halcyon by night and day, and a cast, then the barge with
# every upgrade, the cabin and Hex's workshop, then the RPG layer. --only=barge or --only=rpg skips straight to
# those. --only=foot (or --set=foot) takes only the on-foot pictures: the jetty, Rui's door, inside her shop,
# Hex's, a local. --set=fish takes only fishing from the bow, one still per beat. --set=probes takes the canal's
# reflections before and after the hour changes, for checking the reflection probes follow the day. --set=sail
# drives the barge down the main canal on the stick: opening the throttle, at top speed, turning hard, coasting,
# then into the north quay. --set=weather takes the main canal from the barge under a drizzle, a clear sky and an
# amber sky, each at midday, dusk and night. --set=rest takes going to sleep at night and waking in the morning.
# --set=open takes a new game's cold open and Rui's hail. --set=hints takes each first-time hint card.
# --set=ending takes Rui's last words, the shrine koi and the credits. --set=beats takes the finale held on the seawall and the push-in on Rui as she hears it.
#   --pad shows pad glyphs, as a Steam Deck player sees them, without a pad attached.
#   --arcade-trial and --arcade-current select a look for matched captures.
#   --credits=N is the wallet in every shot that doesn't set its own (default 640, a mid-game purse).
# tools/review_shots.sh takes the look review's three sets (night, day, on foot) in one go, for before/after pairs.

var out_dir := "/tmp/shots"
var hour := 21.0
var only := ""
var pad := false
var credits := 640
var arcade_look := ""

func _ready() -> void:
	Ward.cold_open = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		elif arg.begins_with("--hour="):
			hour = float(arg.trim_prefix("--hour="))
		elif arg.begins_with("--set="):
			only = arg.trim_prefix("--set=")
		elif arg == "--arcade-trial":
			arcade_look = "trial"
		elif arg == "--arcade-current":
			arcade_look = "current"
		elif arg == "--pad":
			pad = true
		elif arg.begins_with("--credits="):
			credits = int(arg.trim_prefix("--credits="))
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()

func _shot(shot_name: String, frames := 40) -> void:
	for i in frames:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [out_dir, shot_name])
	print("saved ", shot_name)

func _run() -> void:
	var game_state: Node = GameState
	game_state.save_file_path = "user://screenshot_save.json"
	game_state.reset()
	game_state.hour = hour
	var ward: Ward = load("res://world/ward.tscn").instantiate()
	add_child(ward)
	if arcade_look != "":
		ward.settings.arcade_look = arcade_look == "trial"
		ward.apply_settings()
	if pad:
		InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	if only == "foot":
		await _foot_shots(ward)
		get_tree().quit()
		return
	if only == "fish":
		ward._start_game(true)
		GameState.credits = credits
		await _fish_shots(ward)
		get_tree().quit()
		return
	if only == "sail":
		await _sail_shots(ward)
		get_tree().quit()
		return
	if only == "probes":
		await _probe_shots(ward)
		get_tree().quit()
		return
	if only == "rpg":
		ward._start_game(true)
		GameState.credits = credits
		await _rpg_shots(ward, game_state)
		get_tree().quit()
		return
	if only == "weather":
		await _weather_shots(ward)
		get_tree().quit()
		return
	if only == "skyline":
		await _skyline_shots(ward)
		get_tree().quit()
		return
	if only == "ending":
		ward._start_game(true)
		GameState.hour = hour
		ward._apply_time_of_day(true)
		ward.hud.toast("", 0.0)
		GameState.talked_to["rui"] = true
		GameState.set_flag(Story.JOB_7_TOLD)
		GameState.set_flag("koi_released")
		GameState.record_catch("ghost_koi", 2.0)
		ward.barge.position = WardBuilder.LOCALS.rui + Vector3(0, 0, 5)
		ward.talk_to("rui")
		await _shot("ending_rui", 60)
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
		await _shot("ending_shrine_koi", 90)
		while ward.mode == Ward.Mode.DIALOGUE:
			ward.dialogue.text_label.visible_characters = -1
			ward.dialogue.advance()
			await get_tree().process_frame
		await _shot("ending_credits", 600)
		get_tree().quit()
		return
	if only == "beats":
		ward._start_game(true)
		GameState.hour = hour
		ward._apply_time_of_day(true)
		ward.hud.toast("", 0.0)
		ward.play_dialogue(JobBook.load_job("job_7").telling, ward._resume_free)
		await _shot("beat_finale_seawall", 40)
		ward.dialogue.visible = false
		ward._on_dialogue_finished()
		GameState.talked_to["rui"] = true
		GameState.set_flag(Story.JOB_7_TOLD)
		ward.shore.go("jetty")
		ward.walker.place(ward.builder.walk_map, Vector3(-44.2, 0, -9.0), PI / 2)
		ward.walking.talk_on_foot("rui")
		await _shot("beat_rui_push_in_early", 20)
		await _shot("beat_rui_push_in_late", 200)
		get_tree().quit()
		return
	if only == "hints":
		ward._start_game(true)
		ward.hud.toast("", 0.0)
		for moment: String in Onboarding.HINTS:
			GameState.hints_seen.erase(moment)
			ward.show_hint(moment)
			await _shot("hint_" + moment, 30)
			ward.mode_controllers[Ward.Mode.HINT].put_away()
		get_tree().quit()
		return
	if only == "open":
		await _open_shots(ward)
		get_tree().quit()
		return
	if only == "rest":
		await _rest_shots(ward)
		get_tree().quit()
		return
	if only == "log":
		ward._start_game(true)
		await _log_shots(ward)
		get_tree().quit()
		return
	if only == "haul":
		ward._start_game(true)
		await _haul_shots(ward)
		get_tree().quit()
		return
	if only == "barge":
		ward._start_game(true)
		GameState.credits = credits
		game_state.hour = hour
		await _barge(ward)
		get_tree().quit()
		return
	await _shot("title_press", 60)
	ward.title.press()
	await _shot("title", 10)
	ward._start_game(true)
	GameState.credits = credits
	game_state.hour = hour
	ward.barge.heading = PI / 2
	ward.snap_camera()
	ward.hud.toast("The Saltlight Ward. Rain again. Auntie Rui's stall is at the west end.", 6.0)
	await _shot("roam")
	ward.hud.toast("", 0.0)  # The roam toast would otherwise hang over every place shot after it
	ward.barge.position = Vector3(-40, 0, -2)
	ward.barge.heading = PI / 2
	ward.snap_camera()
	await _shot("market")
	ward.barge.position = Vector3(27, 0, -40)
	ward.barge.heading = 0
	ward.snap_camera()
	await _shot("drain")
	for spec: Array in [["washline", Vector3(-17, 0, 14), PI], ["arcade", Vector3(-19, 0, 62), PI], ["floodgate", Vector3(64, 0, 1), -PI / 2],
			["estuary", Vector3(120, 0, 0), -PI / 2]]:
		ward.barge.position = spec[1]
		ward.barge.heading = spec[2]
		ward.snap_camera()
		await _shot(spec[0])
	ward.barge.position = Vector3(-4, 0, -1.5)
	ward.barge.heading = PI / 2
	var reel := _open_reel(ward)
	reel.session.power = 0.6
	reel.session.cast()
	ward.barge.show_line(ward.barge.cast_point(reel.session.cast_distance))
	reel.session.state = FishingSession.State.REELING
	reel.session.tension = 0.82
	reel.session.fish_dir = 1
	await _shot("fishing", 20)
	reel.session.state = FishingSession.State.CHARGING
	reel.session.power = 0.7
	await _shot("casting", 5)
	reel.session.fish = FishDb.get_fish("chrome_carp")
	reel.session.state = FishingSession.State.CAUGHT
	ward.barge.hide_line()  # Landed: the float is out of the water
	reel.tick(0.016, false, false)
	await _shot("catch", 10)
	_close_reel(ward)
	await _fish_shots(ward)
	game_state.record_catch("glowfin_minnow", 0.3)
	game_state.record_catch("static_eel", 1.4)
	ward.ship_log.show_page(FishLog)
	ward.ship_log.move(2)
	ward._set_mode(Ward.Mode.LOG)
	await _shot("fish_log", 30)
	ward.ship_log.visible = false
	ward._set_mode(Ward.Mode.ROAM)
	GameState.hints_seen.erase(Onboarding.FIRST_NIGHT)
	ward.show_hint(Onboarding.FIRST_NIGHT)
	await _shot("hint_card", 30)
	ward.mode_controllers[Ward.Mode.HINT].put_away()
	ward.talk_to("rui")
	await _shot("dialogue", 150)
	ward.dialogue.visible = false
	ward.open_menu(RuiMenu.new(ward))
	ward.menu.move(1)
	await _shot("shop", 30)
	ward._close_menu()
	ward.talk_to("hex")
	for i in 3:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	await _shot("hex_log", 150)
	ward.dialogue.visible = false
	ward._set_mode(Ward.Mode.ROAM)
	game_state.hour = 13.0
	ward.barge.position = Vector3(30, 0, 0)
	ward.barge.heading = PI / 2
	ward.snap_camera()
	await _shot("day")
	ward.barge.position = Vector3(120, 0, 0)
	ward.barge.heading = -PI / 2
	ward.snap_camera()
	await _shot("estuary_day")
	game_state.hour = hour
	await _barge(ward)
	ward._close_menu()
	ward._close_menu()
	await _rpg_shots(ward, game_state)
	get_tree().quit()

# Walks the fisher somewhere in a straight line, a frame at a time, so the walk animation is mid-stride
func _walk(ward: Ward, to: Vector2, frames := 600) -> void:
	for i in frames:
		var here := Vector2(ward.walker.position.x, ward.walker.position.z)
		var d := to - here
		if d.length() < 0.2:
			return
		ward.walker.walk(d.normalized(), 1.0 / 60.0)

func _foot_shots(ward: Ward) -> void:
	ward._start_game(true)
	GameState.credits = credits
	GameState.hour = hour
	ward.shore.go("jetty")
	ward.hud.toast("", 0.0)
	await _shot("foot_jetty")
	_walk(ward, Vector2(-40.0, -9.3))
	_walk(ward, Vector2(-42.4, -13.4))  # On the step, inside the door's reach, as a player walking up to it stands
	ward.walker.heading = 0.0
	ward.camera_rig.yaw = 0.35
	ward.snap_camera()
	ward.walker.velocity = Vector3(0, 0, -3)
	await _shot("foot_rui_door")
	ward.shore.enter_shop()
	_walk(ward, Vector2(RuiShop.ORIGIN.x - 0.6, RuiShop.ORIGIN.z + 0.6))
	ward.snap_camera()
	await _shot("foot_shop", 60)
	_walk(ward, Vector2(RuiShop.ORIGIN.x + 0.9, RuiShop.ORIGIN.z - 1.0))
	ward.walking.talk_on_foot("rui")
	ward.snap_camera()
	await _shot("foot_shop_talk", 150)
	ward.dialogue.visible = false
	ward.open_menu(RuiMenu.new(ward))
	await _shot("foot_shop_menu", 30)
	ward._close_menu()
	ward.shore.board()
	ward.shore.go("drain")
	_walk(ward, Vector2(29.5, -51.3))
	ward.camera_rig.yaw = 0.3
	ward.snap_camera()
	await _shot("foot_hex")
	ward.shore.board()
	ward.shore.go("home")
	_walk(ward, Vector2(6.0, 10.9))
	ward.camera_rig.yaw = PI * 1.25
	ward.snap_camera()
	ward.walking.talk_on_foot("bo")
	await _shot("foot_local", 150)
	ward.dialogue.visible = false
	ward._resume_free()
	GameState.hour = 13.0
	_walk(ward, Vector2(-6.0, 11.5))
	ward.camera_rig.yaw = -PI * 0.5
	ward.snap_camera()
	await _shot("foot_day")

# The ship log part way through: the lead on the HUD, an empty page, jobs open and told, a scrambled record and the
# longest one, at the usual text size and the largest
func _log_shots(ward: Ward) -> void:
	GameState.hour = hour
	ward._apply_time_of_day(true)
	ward.hud.toast("", 0.0)
	await _shot("hud_lead_first_night", 60)
	ward.open_log()
	await _shot("log_empty", 20)
	ward.ship_log.visible = false
	ward._set_mode(Ward.Mode.ROAM)
	for job_id: String in ["job_1", "job_2"]:
		JobBook.close_job(GameState.jobs, job_id)
	GameState.set_flag("job_1_told")
	GameState.set_flag(Story.YUKI_READ_THE_LETTER)
	for job_id: String in ["job_3", "job_4"]:
		JobBook.open_job(GameState.jobs, job_id)
	GameState.dive_found = {
		"canal": {"job1_letter": [], "canal_noodle_board": [], "canal_dead_block": []},
		"market": {"job1_ticket": [], "job1_depot_log": [], "job4_standing_order": ["VENN"], "market_lost_notice": []},
		"drain": {"job1_filter_log": [], "job2_power_log": [], "drain_crew_chat": ["OVERTIME"]},
		"arcade": {"job2_score_log": [], "job2_prize_ledger": []}, "floodgate": {"job7_log_0414": []},
	}
	GameState.changed.emit()
	await _shot("hud_lead_job", 60)
	for text_scale: float in [GameSettings.TEXT_SCALES[0], GameSettings.TEXT_SCALES[-1]]:
		UiKit.text_scale = text_scale
		var suffix := "" if text_scale == 1.0 else "_big_text"
		ward.ship_log.show_page(JobsPage)
		ward._set_mode(Ward.Mode.LOG)
		ward.ship_log.page.select(0)
		await _shot("log_job_open" + suffix, 20)
		ward.ship_log.move(2)
		await _shot("log_job_told" + suffix, 20)
		ward.ship_log.show_page(RecordsPage)
		for record_id: String in ["job1_letter", "job4_standing_order", "job7_log_0414"]:
			ward.ship_log.page.select(ward.ship_log.page.entries.find_custom(func(entry: Dictionary) -> bool: return entry.id == record_id))
			await _shot("log_%s%s" % [record_id, suffix], 20)
	UiKit.text_scale = 1.0
	ward.ship_log.show_page(FishLog)
	await _shot("log_fish", 30)

# The barge before and after every upgrade, from the stern quarter and the side, then the cabin and Hex's shop
func _barge(ward: Ward) -> void:
	var game_state: Node = GameState
	ward.barge.position = Vector3(30, 0, 1.5)
	ward.barge.heading = PI / 2
	_look_at_barge(ward, Vector3(3.2, 3.6, 5.5))
	await _shot("barge_stock")
	game_state.credits = 99999
	for entry: Dictionary in Upgrades.all():
		while game_state.buy(entry.id):
			pass
	for id: String in ["chrome_carp", "static_eel", "pixel_guppy", "glowfin_minnow", "cablejaw_pike", "rustback_catfish", "smog_perch", "chrome_carp"]:
		game_state.record_catch(id, FishDb.get_fish(id).weight[1])
	while game_state.stock_tank(0):
		pass
	game_state.credits = credits  # Not the 99,999 that bought everything
	_look_at_barge(ward, Vector3(3.2, 3.6, 5.5))
	await _shot("barge_upgraded")
	_look_at_barge(ward, Vector3(-5.5, 2.6, 1.0))
	await _shot("barge_upgraded_side")
	_look_at_barge(ward, Vector3(1.5, 1.6, 6.5))
	await _shot("barge_upgraded_stern")
	ward.camera_rig.hold = false
	ward.snap_camera()
	ward.open_menu(CabinMenu.new(ward))
	await _shot("cabin", 30)
	ward._on_menu_chosen("tank")
	await _shot("tank", 30)
	ward._close_menu()
	ward._close_menu()
	game_state.upgrades = {"reel": 1}
	game_state.credits = 640
	ward.open_menu(HexMenu.new(ward))
	ward._on_menu_chosen("work")
	await _shot("shop_hex", 30)
	ward._close_menu()
	ward._close_menu()
	game_state.upgrades = {"lanterns": 1, "radio": 1}
	ward.open_menu(CabinMenu.new(ward))
	ward._on_menu_chosen("catalogue")
	await _shot("shop_catalogue", 30)

# Holds the camera at an offset in the barge's own frame, looking at the cabin
func _look_at_barge(ward: Ward, offset: Vector3) -> void:
	ward.camera_rig.hold = true
	ward.hud.visible = false
	ward.barge.rotation.y = ward.barge.heading
	var eye: Vector3 = ward.barge.position + ward.barge.basis * offset
	ward.camera.global_transform = Transform3D(Basis.looking_at(ward.barge.position + Vector3(0, 1.4, 0) - eye), eye)

# The RPG layer: a record catch with stars, the bait chip, Rui's stall and bait shop, a gift, the pause menu and
# settings (on its longest description), a foggy night and a storm, with and without its lightning
func _rpg_shots(ward: Ward, game_state: Node) -> void:
	game_state.hour = hour
	game_state.day = 4
	game_state.credits = 180
	game_state.talked_to["rui"] = true
	game_state.add_friendship("rui", 130)
	ward._apply_time_of_day(true)
	ward.barge.position = Vector3(-4, 0, -1.5)
	ward.barge.heading = PI / 2
	game_state.add_bait("shrimp", 7)
	game_state.current_bait = "shrimp"
	var reel := _open_reel(ward)  # Still charging: the bait shows on the power arc's chip
	await _shot("rpg_bait", 20)
	game_state.record_catch("chrome_carp", 2.1)
	reel.session.fish = FishDb.get_fish("chrome_carp")
	reel.session.state = FishingSession.State.CAUGHT
	reel.tick(0.016, false, false)
	await _shot("rpg_record", 10)
	_close_reel(ward)
	game_state.record_catch("petal_ray", 2.2)
	ward.open_menu(RuiMenu.new(ward))
	await _shot("rpg_rui", 30)
	ward.open_menu(BaitMenu.new(ward))
	ward.menu.move(1)
	await _shot("rpg_bait_shop", 30)
	ward.open_menu(GiftMenu.new(ward, "rui"))
	await _shot("rpg_gift", 30)
	ward._close_menu()
	ward._close_menu()
	ward.open_menu(PauseMenu.new(ward))
	ward.menu.move(2)
	await _shot("rpg_pause", 30)
	var settings_menu := SettingsMenu.new(ward)
	settings_menu.group = SettingsMenu.Group.ACCESSIBILITY
	ward.open_menu(settings_menu)
	ward.menu.select(ward.menu.options.find_custom(func(o: Dictionary) -> bool: return o.id == "easy_reel"))
	await _shot("rpg_settings", 30)
	UiKit.text_scale = GameSettings.TEXT_SCALES[-1]
	settings_menu.open(ward.menu.selected)
	await _shot("rpg_settings_big_text", 30)
	UiKit.text_scale = 1.0
	InputRemap.bind_pad("rest", JOY_BUTTON_Y)
	ward.open_menu(RemapMenu.new(ward))
	ward.menu.select(3)
	await _shot("rpg_controls", 30)
	InputRemap.reset()
	ward.close_menu_and_resume()
	# A sea fog night in Smog Season
	for d in range(15, 22):
		if Calendar.weather(d) == "fog":
			game_state.day = d
			break
	game_state.hour = 22.0
	ward._apply_time_of_day(true)
	ward.barge.position = Vector3(30, 0, 0)
	ward.barge.heading = PI / 2
	ward.snap_camera()
	await _shot("rpg_fog", 60)
	# A Neon Storm: rain blown sideways, the signs stuttering, and a lightning strike close by
	ward.apply_weather_look("storm")
	await _shot("rpg_storm", 60)
	ward.flash(1.0)
	await _shot("rpg_storm_flash", 1)

# A night haul at the canal on a davit winch: haul_terminal is the Signal trace with CAM 02 on the rig; haul_rig is
# that camera's picture full size, mid-haul with the load in the red (steam off the drum) and a hit just landed
# (sparks off the head, the cable shaking); haul_rig_rising is the grab's lights coming up under the water.
func _haul_shots(ward: Ward) -> void:
	GameState.upgrades["winch"] = 1
	ward.barge.position = WardBuilder.SPOTS.canal
	ward.barge.heading = PI / 2
	ward.barge.velocity = Vector3.ZERO
	ward.barge.dress(GameState.upgrades, GameState.tank)
	GameState.start_night("canal")
	ward._apply_time_of_day(true)
	ward.hud.toast("", 0.0)
	ward.open_terminal("trace")
	await _shot("haul_ready", 90)
	var app := ward.terminal.trace_app
	app.tick(1.0 / 60.0, true, true)
	var haul := app.dive.haul
	haul.depth = haul.start_depth * 0.55
	haul.next_hit = 999.0
	for frame in 20:
		haul.line_load = haul.red_zone + 4.0
		haul.strain = 0.0
		await get_tree().process_frame
	ward.barge.rig.hit(0.3)
	await _shot("haul_terminal", 4)
	ward.feed.size = Vector2i(1280, 800)
	for frame in 3:
		haul.line_load = haul.red_zone + 4.0
		haul.strain = 0.0
		await get_tree().process_frame
	ward.barge.rig.hit(0.3)
	for frame in 4:
		await get_tree().process_frame
	ward.feed.get_texture().get_image().save_png("%s/haul_rig.png" % out_dir)
	print("saved haul_rig")
	haul.depth = haul.start_depth * 0.12
	for frame in 30:
		haul.line_load = 40.0
		await get_tree().process_frame
	ward.feed.get_texture().get_image().save_png("%s/haul_rig_rising.png" % out_dir)
	print("saved haul_rig_rising")

# Fishing from the bow at the Neon Canal: one still for each beat's camera shot (fish_cast, fish_flight, fish_wait,
# fish_wait_tier2, fish_wait_tier3, fish_bite_tier3, fish_bite_light, fish_bite_heavy, fish_bite_rare, fish_fight, fish_run, fish_jump, fish_land,
# catch_card_new, catch_card_record, catch_card_repeat). The day or night comes from --hour.
func _fish_shots(ward: Ward) -> void:
	GameState.hour = hour
	ward.barge.position = WardBuilder.SPOTS.canal
	ward.barge.heading = PI / 2
	ward.barge.velocity = Vector3.ZERO
	ward.hud.toast("", 0.0)
	ward.start_fishing()
	var fishing: FishMode = ward.mode_controllers[Ward.Mode.FISH]
	var session := fishing.reel.session
	session.power = 0.6
	ward.snap_camera()
	await _shot("fish_cast", 30)
	session.cast()
	ward.barge.cast_float(ward.barge.cast_point(session.cast_distance), 1.2)  # Slowed, to catch it mid-arc
	session.flight_left = 999.0
	await _shot("fish_flight", 25)
	session.state = FishingSession.State.WAITING
	session.wait_left = 999.0
	ward.barge.show_line(ward.barge.cast_point(session.cast_distance))
	await _shot("fish_wait", 60)
	# The float and line by tier: the Glasswhip's bite-light float on a carbon-weave line, then the Signal rod's
	# camera float on the mag-drive's glowing line, its bite light burning on a bite
	for tier: int in [1, 2]:
		ward.barge.dress({"rod": tier, "reel": tier}, GameState.tank)
		await _shot("fish_wait_tier%d" % (tier + 1), 20)
	session.state = FishingSession.State.BITE
	session.bite_left = 999.0
	ward.barge.swirl.open("light", ward.barge.bobber_target)
	await _shot("fish_bite_tier3", 15)
	session.state = FishingSession.State.WAITING
	ward.barge.dress(GameState.upgrades, GameState.tank)
	session.state = FishingSession.State.BITE
	session.bite_left = 999.0
	for kind: String in BiteSwirl.KINDS:
		ward.barge.swirl.open(kind, ward.barge.bobber_target)
		await _shot("fish_bite_" + kind, 30)
	ward.barge.swirl.close()
	session.state = FishingSession.State.REELING
	session.tension = 0.7
	session.fish_dir = 1
	session._dir_left = 999.0
	await _shot("fish_fight", 60)
	# A run starting: the float dragged off to the side trailing its wake, the rod bowed toward it
	if session.has_fight():
		session.state_detail = "run"
		session._phase_left = 999.0
	session.fish_dir = -1
	session.tension = 0.85
	await _shot("fish_run", 12)
	# A jumper clearing the water, slowed to catch it at the top of its arc
	ward.barge.leap(FishDb.get_fish("skyline_mackerel"), 1.0, 8.0)
	ward.barge._leap_time = 3.5
	await _shot("fish_jump", 30)
	# The catch: lifted out on the line (held mid-swing), then its card for a new entry, a record and a repeat
	var reel := fishing.reel
	var carp := FishDb.get_fish("chrome_carp")
	session.fish = carp
	session.weight = float(carp.weight[1]) * 0.8
	session.state = FishingSession.State.CAUGHT
	await get_tree().process_frame
	reel._landed_for = -999.0
	ward.barge._lift_seconds = 20.0
	ward.barge._lift_time = 12.0
	await _shot("fish_land", 20)
	reel._landed_for = ReelApp.LIFT_SECONDS - 0.01
	await _shot("catch_card_new", 45)
	for landing: Array in [["catch_card_record", float(carp.weight[1]) * 0.98, 45], ["catch_card_repeat", float(carp.weight[0]) * 1.1, 8]]:
		reel._new_cast()
		session = reel.session
		if landing[0] == "catch_card_repeat":
			GameState.caught[carp.id].count = ReelApp.COMPACT_AFTER
		session.fish = carp
		session.weight = landing[1]
		session.state = FishingSession.State.CAUGHT
		await get_tree().process_frame
		reel._landed_for = ReelApp.LIFT_SECONDS - 0.01
		await _shot(landing[0], landing[2])
	ward.stop_fishing()
	ward.hud.toast("", 0.0)
	if only == "fish":
		# The log draws each kind from its shape: a sail-finned koi, a lure-lit lanternfish, a whip-tailed eel
		for id: String in ["ghost_koi", "smog_lantern", "static_eel", "typhoon_snapper"]:
			GameState.record_catch(id, FishDb.get_fish(id).weight[1])
		for selected: int in [0, 1]:
			ward.ship_log.show_page(FishLog)
			ward.ship_log.page.select(FishDb.all().find_custom(func(f: Dictionary) -> bool: return f.id == ["ghost_koi", "smog_lantern"][selected]))
			ward._set_mode(Ward.Mode.LOG)
			await _shot("fish_log_%s" % ["koi", "lantern"][selected], 30)
		ward.ship_log.visible = false
		ward._set_mode(Ward.Mode.ROAM)

# The canal's reflections at the start hour, then after the clock moves to the other end of the day (21:00 and
# 13:00 swap). Shot once from each start, probes_after_21 should match probes_start_13 and the other way round,
# unless the reflection probes kept the light they first captured.
# Upper Halcyon from the estuary, looking up at its spires: the sun-lamp ring, the billboards and the searchlight,
# by night and by day
func _skyline_shots(ward: Ward) -> void:
	ward._start_game(true)
	ward.hud.toast("", 0.0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(150, 30, -20)
	cam.fov = 60
	cam.look_at(Vector3(350, 130, -20))
	cam.make_current()
	for h: float in [21.0, 13.0]:
		GameState.hour = h
		ward._apply_time_of_day(true)
		await _shot("skyline_%02d" % int(h), 40)
	cam.queue_free()

func _weather_shots(ward: Ward) -> void:
	ward._start_game(true)
	ward.hud.toast("", 0.0)
	ward.barge.position = Vector3(13, 0, 0)
	ward.barge.heading = -PI / 2
	ward.snap_camera()
	for w: String in ["drizzle", "clear", "sunset"]:
		for h: float in [13.0, 18.5, 23.0]:
			GameState.hour = h
			ward._apply_time_of_day(true)
			ward.apply_weather_look(w)
			await _shot("weather_%s_%04.1f" % [w, h], 60)

func _probe_shots(ward: Ward) -> void:
	ward._start_game(true)
	GameState.hour = hour
	ward._apply_time_of_day(true)
	ward.barge.position = Vector3(13, 0, 0)
	ward.barge.heading = -PI / 2
	ward.hud.toast("", 0.0)
	ward.snap_camera()
	await _shot("probes_start_%02d" % int(hour), 60)
	GameState.hour = 13.0 if hour >= 18.0 or hour < 6.0 else 21.0
	ward._apply_time_of_day(true)
	await _shot("probes_after_%02d" % int(hour), 60)

# A new game's cold open: the drift with the log half typed, then Rui's hail at dusk
func _open_shots(ward: Ward) -> void:
	Ward.cold_open = true
	ward._start_game(true)
	await _shot("open_log", 60 * 11)
	await _shot("open_log_late", 60 * 14)
	while ward.mode != Ward.Mode.DIALOGUE:
		await get_tree().process_frame
	while ward.fx.is_busy():
		await get_tree().process_frame
	await _shot("open_rui_hail", 60)

# Going to sleep at night and waking: the cabin as the lamp dims, then the same shot in the morning light
func _rest_shots(ward: Ward) -> void:
	ward._start_game(true)
	GameState.hour = hour
	ward._apply_time_of_day(true)
	ward.hud.toast("", 0.0)
	ward.barge.position = Vector3(-30, 0, 0)
	ward.barge.heading = -PI / 2
	ward.snap_camera()
	await _shot("rest_before", 30)
	ward.rest()
	await _shot("rest_dimming", 40)
	while not ward.fx.past_cover():
		await get_tree().process_frame
	while ward.fx.is_busy():
		await get_tree().process_frame
	if ward.mode == Ward.Mode.HINT:
		ward.mode_controllers[Ward.Mode.HINT].put_away()
	await _shot("rest_waking", 10)

func _sail_shots(ward: Ward) -> void:
	ward._start_game(true)
	GameState.hour = hour
	ward._apply_time_of_day(true)
	ward.hud.toast("", 0.0)
	ward.barge.position = Vector3(-30, 0, 0)
	ward.barge.heading = -PI / 2
	ward.snap_camera()
	await _shot("sail_start", 30)
	Input.action_press("move_up")
	await _shot("sail_throttle", 25)
	await _shot("sail_top_speed", 90)
	Input.action_press("move_left")
	await _shot("sail_turn", 30)
	Input.action_release("move_left")
	Input.action_release("move_up")
	await _shot("sail_coast", 30)
	ward.barge.position = Vector3(-30, 0, -4.5)
	ward.barge.heading = 0.0
	ward.barge.velocity = Vector3(0, 0, -6.0)
	ward.snap_camera()
	await _shot("sail_bump", 24)

# Fishing from the bow at the canal (the review's REEL stills, since REEL left the terminal)
func _open_reel(ward: Ward) -> ReelApp:
	ward.barge.position = WardBuilder.SPOTS.canal
	ward.start_fishing()
	var fishing: FishMode = ward.mode_controllers[Ward.Mode.FISH]
	return fishing.reel

func _close_reel(ward: Ward) -> void:
	ward.stop_fishing()
