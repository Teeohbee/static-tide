extends Node
# Saves screenshots of the ward for checking the look without a controller.
#   xvfb-run godot --path . res://tools/screenshot.tscn -- --out=/tmp/shots --hour=21
# Takes one picture each of the title, roaming at the start, the market dock, the storm drain, and a cast.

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
	await _shot("title", 60)
	ward._start_game(true)
	game_state.hour = hour
	ward.barge.heading = PI / 2
	ward._snap_camera()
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
	ward.barge.heading = 0
	ward.start_fishing("canal")
	ward.session.power = 0.6
	ward.session.cast()
	ward.barge.show_line(ward.barge.cast_point(ward.session.cast_distance))
	ward.session.state = FishingSession.State.REELING
	ward.session.tension = 0.55
	ward.session.fish_dir = 1
	ward._snap_camera()
	await _shot("fishing")
	ward.talk_to("rui")
	await _shot("dialogue", 120)
	ward.dialogue.visible = false
	ward.stop_fishing()
	game_state.hour = 13.0
	ward.barge.position = Vector3(30, 0, 0)
	ward.barge.heading = PI / 2
	ward._snap_camera()
	await _shot("day")
	get_tree().quit()
