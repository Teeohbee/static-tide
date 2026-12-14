extends Node
# A scripted tour for frame time, on the Deck preset at 800p unless told otherwise:
#   godot --path . res://tools/perf_probe.tscn -- --out=/tmp/perf [--quality=deck|high] [--seconds=15] [--settle=30]
# Four legs on a downpour night: sail the main canal east, fight a fish at the Neon Canal, haul at the canal on the
# terminal, walk from the jetty to Rui's door and into her shop. Each records every frame's time, draw calls and
# VRAM to frames.csv and a still from halfway to <leg>.png, then writes summary.csv (one row per leg and one for the whole tour) and prints it.
# --settle drops each leg's first frames, where the camera cuts and the leg's materials first draw.

var out_dir := "/tmp/perf"
var quality := GameSettings.QUALITY_DECK
var seconds_per_leg := 15.0
var settle_frames := 30

var ward: Ward
var _leg := ""
var _legs := {}
var _frames_csv: FileAccess
var _settle_left := 0
var _steer := Callable()

func _ready() -> void:
	process_priority = 100  # After the ward's modes, so the tour's steering is the last word each frame
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--quality="):
			quality = arg.trim_prefix("--quality=")
		elif arg.begins_with("--seconds="):
			seconds_per_leg = float(arg.trim_prefix("--seconds="))
		elif arg.begins_with("--settle="):
			settle_frames = int(arg.trim_prefix("--settle="))
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_window().size = Vector2i(1280, 800)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # Measure the frame's cost, not the screen's refresh
	_run.call_deferred()

func _process(delta: float) -> void:
	if _leg == "":
		return
	if _steer.is_valid():
		_steer.call(delta)
	if _settle_left > 0:
		_settle_left -= 1
		return
	var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var vram := int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	(_legs[_leg] as PerfStats).add(delta, calls, vram)
	_frames_csv.store_line("%s,%.3f,%d,%d" % [_leg, delta * 1000.0, calls, vram])

func _run() -> void:
	GameState.save_file_path = "user://perf_probe_save.json"
	Ward.settings_path = "user://perf_probe_settings.cfg"
	GameState.reset()
	ward = load("res://world/ward.tscn").instantiate()
	add_child(ward)
	ward.settings.quality = quality
	ward.apply_settings()
	ward._start_game(true)
	GameState.day = _first_downpour_day()
	GameState.hour = 21.0
	ward._apply_time_of_day(true)
	ward.hud.toast("", 0.0)
	_frames_csv = FileAccess.open("%s/frames.csv" % out_dir, FileAccess.WRITE)
	_frames_csv.store_line("leg,frame_ms,draw_calls,vram_bytes")
	await _sail()
	await _fish()
	await _haul()
	await _walk()
	_frames_csv.close()
	_write_summary()
	get_tree().quit()

func _first_downpour_day() -> int:
	for day in range(2, 200):
		if Calendar.weather(day) == "downpour":
			return day
	return 2

func _record(leg: String, steer := Callable()) -> void:
	_legs[leg] = PerfStats.new()
	_steer = steer
	_settle_left = settle_frames
	_leg = leg
	await get_tree().create_timer(seconds_per_leg / 2.0).timeout
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, leg])
	_settle_left = 2  # Saving the still stalls the next frame or two; that's the probe's cost, not the game's
	await get_tree().create_timer(seconds_per_leg / 2.0).timeout
	_leg = ""
	_steer = Callable()

func _sail() -> void:
	ward.barge.position = Vector3(-30, 0, 0)
	ward.barge.heading = -PI / 2
	ward.snap_camera()
	await _record("sail", func(delta: float): ward.barge.drive(Vector2(1, 0), delta))

func _fish() -> void:
	ward.barge.position = WardBuilder.SPOTS.canal
	ward.barge.heading = PI / 2
	ward.barge.velocity = Vector3.ZERO
	GameState.hour = 21.0
	ward.start_fishing()
	var session: FishingSession = (ward.mode_controllers[Ward.Mode.FISH] as FishMode).reel.session
	session.power = 0.6
	session.cast()
	ward.barge.show_line(ward.barge.cast_point(session.cast_distance))
	ward.snap_camera()
	await _record("fish", func(_delta: float) -> void:
		session.state = FishingSession.State.REELING
		session.tension = 0.7
		session.fish_dir = 1
		session._dir_left = 999.0)
	ward.stop_fishing()

func _haul() -> void:
	GameState.upgrades["winch"] = 1
	ward.barge.position = WardBuilder.SPOTS.canal
	ward.barge.dress(GameState.upgrades, GameState.tank)
	GameState.start_night("canal")
	ward._apply_time_of_day(true)
	ward.open_terminal("trace")
	await get_tree().create_timer(1.5).timeout
	var app := ward.terminal.trace_app
	app.tick(1.0 / 60.0, true, true)
	var haul := app.dive.haul
	await _record("haul", func(_delta: float) -> void:
		haul.next_hit = 999.0
		haul.line_load = haul.red_zone - 2.0
		haul.depth = haul.start_depth * 0.5)
	ward._set_mode(Ward.Mode.ROAM)

func _walk() -> void:
	ward.go_ashore("jetty")
	ward.hud.toast("", 0.0)
	ward.snap_camera()
	var to_door := Vector2(WardBuilder.RUI_DOOR.x, WardBuilder.RUI_DOOR.z + 1.0)
	await _record("walk", func(delta: float) -> void:
		if ward.inside:
			return
		var here := Vector2(ward.walker.position.x, ward.walker.position.z)
		if here.distance_to(to_door) < 0.6:
			ward.enter_shop()
			return
		ward.walker.walk((to_door - here).normalized(), delta))

func _write_summary() -> void:
	var rows := [PerfStats.SUMMARY_HEADER]
	for leg in _legs:
		rows.append((_legs[leg] as PerfStats).summary_row(leg))
	var tour := PerfStats.combined(_legs.values())
	rows.append(tour.summary_row("tour"))
	var file := FileAccess.open("%s/summary.csv" % out_dir, FileAccess.WRITE)
	for row in rows:
		file.store_line(row)
		print(row)
	file.close()
	var budget_name := "Deck" if quality == GameSettings.QUALITY_DECK else "Steam Machine"
	var budget := PerfStats.DECK_BUDGET if quality == GameSettings.QUALITY_DECK else PerfStats.STEAM_MACHINE_BUDGET
	print("%s preset, %s budget: %s" % [quality, budget_name, "met" if tour.meets(budget) else "MISSED"])
