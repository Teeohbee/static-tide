extends Node
# Saves screenshots of the ward for checking the look without a controller.
#   xvfb-run godot --path . res://tools/screenshot.tscn -- --out=/tmp/shots --hour=21
# Takes one picture each of the title, roaming at the start, the market dock, the storm drain, and a cast.
# --set=foot takes only the on-foot pictures: the jetty, Rui's door, inside her shop, Hex's, a local.

var out_dir := "/tmp/shots"
var hour := 21.0
var only := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--hour="):
			hour = float(arg.trim_prefix("--hour="))
		elif arg.begins_with("--set="):
			only = arg.trim_prefix("--set=")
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
	if only == "foot":
		await _foot_shots(ward)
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
	GameState.hour = hour
	ward.go_ashore("jetty")
	ward.hud.toast("", 0.0)
	await _shot("foot_jetty")
	_walk(ward, Vector2(-40.0, -6.8))
	_walk(ward, Vector2(-42.4, -9.6))
	ward.walker.heading = 0.0
	ward.camera_yaw = 0.35
	ward._snap_camera()
	ward.walker.velocity = Vector3(0, 0, -3)
	await _shot("foot_rui_door")
	ward.enter_shop()
	_walk(ward, Vector2(RuiShop.ORIGIN.x - 0.6, RuiShop.ORIGIN.z + 0.6))
	ward._snap_camera()
	await _shot("foot_shop", 60)
	_walk(ward, Vector2(RuiShop.ORIGIN.x + 0.9, RuiShop.ORIGIN.z - 1.0))
	ward.talk_on_foot("rui")
	ward._snap_camera()
	await _shot("foot_shop_talk", 150)
	ward.dialogue.visible = false
	ward._open_rui_menu()
	await _shot("foot_shop_menu", 30)
	ward._close_menu()
	ward.board()
	ward.go_ashore("drain")
	_walk(ward, Vector2(29.5, -51.3))
	ward.camera_yaw = 0.3
	ward._snap_camera()
	await _shot("foot_hex")
	ward.board()
	ward.go_ashore("home")
	_walk(ward, Vector2(6.0, 8.4))
	ward.camera_yaw = PI * 1.25
	ward._snap_camera()
	ward.talk_on_foot("bo")
	await _shot("foot_local", 150)
	ward.dialogue.visible = false
	ward._resume_free()
	GameState.hour = 13.0
	_walk(ward, Vector2(-6.0, 9.0))
	ward.camera_yaw = -PI * 0.5
	ward._snap_camera()
	await _shot("foot_day")
