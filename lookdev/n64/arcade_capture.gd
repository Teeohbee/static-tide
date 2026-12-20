extends Node

const N64Preview := preload("res://lookdev/n64/n64_preview.gd")
const SHOTS := preload("res://lookdev/n64/arcade_shots.gd")
const WARD := preload("res://world/ward.tscn")
const PREVIEW := preload("res://lookdev/n64/arcade_preview.tscn")
const PAN_FRAMES := 48

var _out := "/tmp/static-tide-arcade"
var _mode := ""
var _stills_only := false
var _camera: Camera3D
var _preview: N64Preview
var _output: SubViewport

func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg == "--stills-only":
			_stills_only = true
		elif arg.begins_with("--mode="):
			_mode = arg.trim_prefix("--mode=")
	if _mode not in ["current", "retro", "trial", "320", "native", "320-dither", "native-dither"]:
		push_error("Set --mode=current|retro|trial|320|native|320-dither|native-dither.")
		get_tree().quit(1)
		return
	_run.call_deferred()

func _run() -> void:
	_output = SubViewport.new()
	_output.size = Vector2i(960, 720)
	_output.own_world_3d = true
	_output.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_output)
	var directory := _out.path_join(_mode)
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		push_error("Could not create " + directory)
		get_tree().quit(1)
		return
	if _mode in ["current", "retro", "trial"]:
		_prepare_ward()
	else:
		_prepare_preview()

	for view: String in SHOTS.VIEWS:
		_frame(view)
		if not await _save_frame(directory.path_join(view.to_lower() + ".png"), 20):
			return
	if _stills_only:
		get_tree().quit()
		return
	_frame("Arcade")
	var centre := _camera.rotation.y
	for index in PAN_FRAMES:
		var fraction := float(index) / float(PAN_FRAMES - 1)
		_camera.rotation.y = centre + lerpf(-0.30, 0.30, fraction)
		if not await _save_frame(directory.path_join("pan-%03d.png" % index)):
			return
	get_tree().quit()

func _prepare_ward() -> void:
	Ward.cold_open = false
	Ward.settings_path = "user://arcade_capture_settings.cfg"
	GameState.save_file_path = "user://arcade_capture_save.json"
	var ward := WARD.instantiate() as Ward
	_output.add_child(ward)
	ward.focus_pause.allowed = func() -> bool: return false
	ward._start_game(true)
	GameState.hour = 21.0
	ward.settings.quality = GameSettings.QUALITY_DECK
	ward.settings.arcade_trial = _mode == "trial"
	ward.settings.retro_filter = _mode == "retro"
	ward._apply_time_of_day(true)
	ward.apply_weather_look("drizzle")
	ward.barge.position = Vector3(-19, 0, 40)
	ward.barge.heading = PI
	ward.barge.drive(Vector2.ZERO, 0.0)
	ward.snap_camera()
	ward.apply_settings()
	ward.hud.toast("", 0.0)
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	ward.set_process(false)
	_camera = ward.camera

func _prepare_preview() -> void:
	_preview = PREVIEW.instantiate() as N64Preview
	_output.add_child(_preview)
	if _mode.begins_with("native"):
		var toggle := InputEventAction.new()
		toggle.action = &"act"
		toggle.pressed = true
		_output.push_input(toggle)
	if _mode.ends_with("-dither"):
		var toggle := InputEventKey.new()
		toggle.keycode = KEY_D
		toggle.pressed = true
		_output.push_input(toggle)

func _frame(view: String) -> void:
	if _preview:
		_camera = _preview.select_view(SHOTS.VIEWS.keys().find(view))
	else:
		SHOTS.frame(_camera, view)

func _save_frame(path: String, frames := 1) -> bool:
	for index in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := _output.get_texture().get_image()
	var result := image.save_png(path)
	if result != OK:
		push_error("Could not save " + path)
		get_tree().quit(1)
	return result == OK
