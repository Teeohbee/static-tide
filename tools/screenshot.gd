extends Node
# Saves screenshots of the ward for checking the look without a controller.
#   xvfb-run godot --path . res://tools/screenshot.tscn -- --out=/tmp/shots --hour=21
# Takes one picture each of the title, roaming at the start, the market dock, the storm drain, the Washline Cut,
# the Sunken Arcade, the Floodgate, the estuary and Upper Halcyon by night and day, and a cast.

var out_dir := "/tmp/shots"
var hour := 21.0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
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
	for spec in [["washline", Vector3(-17, 0, 14), PI], ["arcade", Vector3(-19, 0, 62), PI], ["floodgate", Vector3(64, 0, 1), -PI / 2],
			["estuary", Vector3(120, 0, 0), -PI / 2]]:
		ward.barge.position = spec[1]
		ward.barge.heading = spec[2]
		ward._snap_camera()
		await _shot(spec[0])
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
	ward.barge.position = Vector3(120, 0, 0)
	ward.barge.heading = -PI / 2
	ward._snap_camera()
	await _shot("estuary_day")
	get_tree().quit()
