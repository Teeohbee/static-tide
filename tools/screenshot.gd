extends Node
# Saves screenshots of the ward for checking the look without a controller.
#   xvfb-run godot --path . res://tools/screenshot.tscn -- --out=/tmp/shots --hour=21 [--only=rpg]
# Takes one picture each of the title, roaming at the start, the market dock, the storm drain, and a cast.

var out_dir := "/tmp/shots"
var hour := 21.0
var only := ""  # --only=rpg takes just the RPG shots

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		elif arg.begins_with("--hour="):
			hour = float(arg.trim_prefix("--hour="))
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()

func _shot(name: String, frames := 40) -> void:
	for i in frames:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [out_dir, name])
	print("saved ", name)

func _run() -> void:
	var game_state = GameState
	game_state.save_file_path = "user://screenshot_save.json"
	game_state.reset()
	game_state.hour = hour
	var ward: Ward = load("res://world/ward.tscn").instantiate()
	add_child(ward)
	if only == "rpg":
		ward._start_game(true)
		await _rpg_shots(ward, game_state)
		get_tree().quit()
		return
	await _shot("title_press", 60)
	ward.title.press()
	await _shot("title", 10)
	ward._start_game(true)
	game_state.hour = hour
	ward.barge.heading = PI / 2
	ward._snap_camera()
	ward.hud.toast("The Saltlight Ward. Rain again. Auntie Rui's stall is at the west end.", 6.0)
	await _shot("roam")
	ward.barge.position = Vector3(-40, 0, -2)
	ward.barge.heading = PI / 2
	ward._snap_camera()
	await _shot("market")
	ward.barge.position = Vector3(27, 0, -40)
	ward.barge.heading = 0
	ward._snap_camera()
	await _shot("drain")
	ward.barge.position = Vector3(-4, 0, -1.5)
	ward.barge.heading = PI / 2
	ward.start_fishing("canal")
	ward.session.power = 0.6
	ward.session.cast()
	ward.barge.show_line(ward.barge.cast_point(ward.session.cast_distance))
	ward.session.state = FishingSession.State.REELING
	ward.session.tension = 0.82
	ward.session.fish_dir = 1
	ward._snap_camera()
	await _shot("fishing")
	ward.session.state = FishingSession.State.CHARGING
	ward.session.power = 0.7
	await _shot("casting", 5)
	ward.land(FishDb.get_fish("chrome_carp"))
	await _shot("catch", 50)
	ward.card.visible = false
	ward.land(FishDb.get_fish("shard_1"))
	await _shot("catch_data", 50)
	ward.card.visible = false
	ward.stop_fishing()
	game_state.record_catch("glowfin_minnow", 0.3)
	game_state.record_catch("static_eel", 1.4)
	ward.fish_log.selected = 2
	ward.fish_log.open()
	ward._set_mode(Ward.Mode.LOG)
	await _shot("fish_log", 30)
	ward.fish_log.visible = false
	ward._set_mode(Ward.Mode.ROAM)
	ward.talk_to("rui")
	await _shot("dialogue", 150)
	ward.dialogue.visible = false
	ward._open_rui_menu()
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
	ward._snap_camera()
	await _shot("day")
	await _rpg_shots(ward, game_state)
	get_tree().quit()

# The RPG layer: a record catch with stars, the bait chip, Rui's order and bait shop, a gift, the angler card
# and a foggy night
func _rpg_shots(ward: Ward, game_state) -> void:
	game_state.hour = hour
	game_state.day = 4
	game_state.xp = 140
	game_state.credits = 180
	game_state.talked_to["rui"] = true
	game_state.add_friendship("rui", 130)
	ward._apply_time_of_day(true)
	ward.barge.position = Vector3(-4, 0, -1.5)
	ward.barge.heading = PI / 2
	ward.start_fishing("canal")
	game_state.add_bait("shrimp", 7)
	game_state.current_bait = "shrimp"
	ward.session.power = 0.0  # Still charging: the bait chip shows under the gauge
	ward._snap_camera()
	await _shot("rpg_bait", 20)
	game_state.record_catch("chrome_carp", 2.1)
	ward.land(FishDb.get_fish("chrome_carp"), "shrimp")
	ward.card.show_catch(FishDb.get_fish("chrome_carp"), 4.31, false, game_state.land_catch("chrome_carp", 4.31))
	await _shot("rpg_record", 50)
	ward.card.visible = false
	ward.stop_fishing()
	game_state.refresh_order()
	var order_fish := FishDb.get_fish(game_state.order.fish)
	game_state.record_catch(order_fish.id, order_fish.weight[1])
	game_state.record_catch("petal_ray", 2.2)
	ward._open_rui_menu()
	await _shot("rpg_rui", 30)
	ward._open_bait_menu()
	ward.menu.move(1)
	await _shot("rpg_bait_shop", 30)
	ward._open_gift_menu("rui")
	await _shot("rpg_gift", 30)
	ward._close_menu()
	ward._close_menu()
	ward._open_pause()
	ward.menu.move(2)
	await _shot("rpg_pause", 30)
	ward._close_menu()
	# A sea fog night in Smog Season
	for d in range(15, 22):
		if Calendar.weather(d) == "fog":
			game_state.day = d
			break
	game_state.hour = 22.0
	ward._apply_time_of_day(true)
	ward.barge.position = Vector3(30, 0, 0)
	ward.barge.heading = PI / 2
	ward._snap_camera()
	await _shot("rpg_fog", 60)
