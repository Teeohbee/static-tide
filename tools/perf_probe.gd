extends Node
# A scripted tour for frame time, on the Deck preset at 800p unless told otherwise:
#   tools/render.sh perf_probe --out=/tmp/perf [--quality=deck|high] [--seconds=15] [--settle=30] [--weather=downpour]
# Every frame is drawn here and never shown, so macOS can't hold a window that's behind others to 60 or 120 fps. A frame drawn
# at any size but 800p is left out and the window put back; if a leg loses more than a tenth of its frames that
# way, or the run ends at the wrong size, summary.csv says INVALID and it exits with 1.
# At Home, with four finds on the tug and everything returned, lit and bought: walk the deck, look at the tug, look out from the garden, talk at Rui's bar, then out hauling: under way,
# at the console and with the sonar filling the screen. Each records every frame's time, draw calls, VRAM, triangles
# and the CPU's and GPU's time drawing it to frames.csv and a still from halfway to <leg>.png, then writes summary.csv (one row per leg and one for the whole tour) and prints it.
# --weather is one of Calendar.WEATHERS, at Home and at sea alike.
# --settle drops each leg's first frames, where the camera cuts and the leg's materials first draw.

const RESOLUTION := Vector2i(1280, 800)

var out_dir := "/tmp/perf"
var quality := GameSettings.QUALITY_DECK
var seconds_per_leg := 15.0
var settle_frames := 30
var weather_name := "downpour"

var home: Home
var _leg := ""
var _legs := {}
var _frames_csv: FileAccess
var _settle_left := 0
var _views: Array[Viewport] = []
var _steer := Callable()
var _resized_frames := {}  # Leg -> frames drawn at the wrong size and left out
const OUT_AT_SEA := Vector3(-270, 0, 45)
const MOST_RESIZED := 0.1  # A leg that loses more than this share of its frames to resizing doesn't count

func _ready() -> void:
	Zone.cold_open = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--quality="):
			quality = arg.trim_prefix("--quality=")
		elif arg.begins_with("--seconds="):
			seconds_per_leg = float(arg.trim_prefix("--seconds="))
		elif arg.begins_with("--weather="):
			weather_name = arg.trim_prefix("--weather=")
		elif arg.begins_with("--settle="):
			settle_frames = int(arg.trim_prefix("--settle="))
	if not weather_name in Calendar.WEATHERS:
		push_error("There's no weather called " + weather_name)
		Shots.finish(get_tree(), 1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # Measure the frame's cost, not the screen's refresh
	RenderingServer.render_loop_enabled = false
	get_tree().node_added.connect(_time)
	_time(get_window())
	_run.call_deferred()

func _time(node: Node) -> void:
	if node is Viewport:
		var view := node as Viewport
		RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
		_views.append(view)
		node.tree_exiting.connect(func() -> void: _views.erase(view))

func _drawing_ms() -> Vector2:
	var spent := Vector2(RenderingServer.get_frame_setup_time_cpu(), 0.0)
	for view in _views:
		if PerfStats.draws_every_frame(view):
			var rid := view.get_viewport_rid()
			spent += Vector2(RenderingServer.viewport_get_measured_render_time_cpu(rid), RenderingServer.viewport_get_measured_render_time_gpu(rid))
	return spent

func _process(delta: float) -> void:
	Shots.draw(delta)
	if _leg == "":
		return
	if _steer.is_valid():
		_steer.call(delta)
	if Vector2i(get_viewport().get_texture().get_size()) != RESOLUTION:
		# Something outside the game resized the window (seen on macOS): put it back and leave these frames out
		_resized_frames[_leg] = _resized_frames.get(_leg, 0) + 1
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = RESOLUTION
		_settle_left = maxi(_settle_left, 2)
		return
	if _settle_left > 0:
		_settle_left -= 1
		return
	var calls := Shots.draws()
	var drawn := Shots.triangles()
	var spent := _drawing_ms()
	var vram := int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	(_legs[_leg] as PerfStats).add(delta, calls, vram, drawn, spent.x, spent.y)
	_frames_csv.store_line("%s,%.3f,%d,%d,%d,%.3f,%.3f" % [_leg, delta * 1000.0, calls, vram, drawn, spent.x, spent.y])

func _run() -> void:
	await _size_window()
	GameState.save_file_path = "user://perf_probe_save.json"
	Zone.settings_path = "user://perf_probe_settings.cfg"
	GameState.reset()
	home = (load(Home.SCENE) as PackedScene).instantiate()
	add_child(home)
	home.focus_pause.allowed = func() -> bool: return false
	home.settings.quality = quality
	home.apply_settings()
	Engine.max_fps = 0  # Measure the frame's cost, not the player's cap
	home._start_game(true)
	GameState.haul = SalvageThing.records().slice(0, 4).map(func(record: Dictionary) -> Dictionary:
		return {"name": record.name, "worth": int(record.worth), "fetched": int(record.worth), "condition": 1.0})
	GameState.changed.emit()
	for id in Treasures.ids(Treasures.ITEM) + Treasures.ids(Treasures.SIGN):
		GameState.hand_over(id)
	for entry: Dictionary in Upgrades.all():
		GameState.upgrades[entry.id] = Upgrades.max_level(entry.id)
	GameState.day = Shots.first_day_of(weather_name)
	GameState.hour = 21.0
	home._apply_time_of_day(true)
	home.hud.toast("", 0.0)
	_frames_csv = FileAccess.open("%s/frames.csv" % out_dir, FileAccess.WRITE)
	_frames_csv.store_line("leg,frame_ms,draw_calls,vram_bytes,triangles,cpu_ms,gpu_ms")
	await _home()
	await _night_out()
	_frames_csv.close()
	Shots.finish(get_tree(), 0 if _write_summary() else 1)

# The game starts fullscreen, which ignores a size, and leaving fullscreen takes a moment on macOS
func _size_window() -> void:
	get_window().mode = Window.MODE_WINDOWED
	for frame in 180:
		if get_window().mode == Window.MODE_WINDOWED:
			break
		await get_tree().process_frame
	get_window().size = RESOLUTION
	for frame in 10:
		await get_tree().process_frame

func _record(leg: String, steer := Callable()) -> void:
	_legs[leg] = PerfStats.new()
	_steer = steer
	_settle_left = settle_frames
	_leg = leg
	await get_tree().create_timer(seconds_per_leg / 2.0).timeout
	Shots.take(get_viewport(), "%s/%s.png" % [out_dir, leg])
	_settle_left = 2  # Saving the still stalls the next frame or two; that's the probe's cost, not the game's
	await get_tree().create_timer(seconds_per_leg / 2.0).timeout
	_leg = ""
	_steer = Callable()
	for action: String in ["move_left", "move_right", "move_up", "move_down", "throttle", "astern"]:
		Input.action_release(action)

func _push_stick(stick: Vector2) -> void:
	Input.action_press("move_right", maxf(stick.x, 0.0))
	Input.action_press("move_left", maxf(-stick.x, 0.0))
	Input.action_press("move_down", maxf(stick.y, 0.0))
	Input.action_press("move_up", maxf(-stick.y, 0.0))

func _home() -> void:
	const ROUND_THE_DECK := [Vector2(3.4, 5.6), Vector2(5.6, 3.0), Vector2(3.4, 0.2), Vector2(-4.9, 0.4)]
	var next := [0]
	await _record("home_deck", func(_delta: float) -> void:
		var here := Vector2(home.walker.position.x, home.walker.position.z)
		if here.distance_to(ROUND_THE_DECK[next[0]]) < 0.5:
			next[0] = (next[0] + 1) % ROUND_THE_DECK.size()
		var stick: Vector2 = (ROUND_THE_DECK[next[0]] - here).normalized().rotated(home.camera_rig.yaw)
		_push_stick(stick))
	print("walked to ", home.walker.position)
	home.walker.place(home.walk_map, RooftopPlan.STARTS_AT, PI)
	home.camera_rig.yaw = PI
	home.snap_camera()
	await _record("home_tug")
	home.walker.place(home.walk_map, Vector3(-3.0, RooftopPlan.GARDEN_Y, -4.4), 0.0)
	home.camera_rig.yaw = 0.0
	home.snap_camera()
	await _record("home_garden", func(delta: float) -> void: home.camera_rig.yaw += delta * TAU / seconds_per_leg)
	var rui: Vector3 = RooftopPlan.PEOPLE.rui[0]
	home.walker.place(home.walk_map, rui + Vector3(0, 0, 1.9), 0.0)
	home.walking.talk_on_foot("rui")
	home.snap_camera()
	await _record("home_talk")

func _night_out() -> void:
	home.settings.save()
	home.queue_free()
	await get_tree().process_frame
	var out: NightOut = (load(NightOut.SCENE) as PackedScene).instantiate()
	add_child(out)
	out.cast_off(weather_name)
	out.focus_pause.allowed = func() -> bool: return false
	while out.fx.is_busy():
		await get_tree().process_frame
	out.settle_astern()
	out.hour = NightOut.NIGHT
	out.barge.position = OUT_AT_SEA
	out.barge.heading = atan2(OUT_AT_SEA.x, OUT_AT_SEA.z)
	await _record("night_sail", func(_delta: float) -> void: Input.action_press("throttle"))
	out.barge.velocity = Vector3.ZERO
	out.barge.position = Vector3(out.night.lying[0].at.x, 0, out.night.lying[0].at.y)
	out._go_to_the_console()
	out.drop.skip()
	await _record("night_console")
	out.wants_full = true
	await _record("night_sonar")

# Writes summary.csv and prints the verdict. False, with an INVALID line in both, when the run wasn't at 800p.
func _write_summary() -> bool:
	var problems := []
	var rendered := Vector2i(get_viewport().get_texture().get_size())
	if rendered != RESOLUTION:
		problems.append("ended rendering at %dx%d" % [rendered.x, rendered.y])
	for leg: String in _legs:
		var kept := (_legs[leg] as PerfStats).frame_count()
		var resized: int = _resized_frames.get(leg, 0)
		if kept == 0 or resized > kept * MOST_RESIZED:
			problems.append("%s lost %d frames to resizing, kept %d" % [leg, resized, kept])
	var rows := [PerfStats.SUMMARY_HEADER]
	for leg: String in _legs:
		rows.append((_legs[leg] as PerfStats).summary_row(leg))
	var tour := PerfStats.combined(_legs.values())
	rows.append(tour.summary_row("tour"))
	if not problems.is_empty():
		rows.append("INVALID: %s; not at %dx%d" % ["; ".join(problems), RESOLUTION.x, RESOLUTION.y])
	var file := FileAccess.open("%s/summary.csv" % out_dir, FileAccess.WRITE)
	for row: String in rows:
		file.store_line(row)
		print(row)
	file.close()
	if not problems.is_empty():
		return false
	var budget_name := "Deck" if quality == GameSettings.QUALITY_DECK else "Steam Machine"
	var budget := PerfStats.DECK_BUDGET if quality == GameSettings.QUALITY_DECK else PerfStats.STEAM_MACHINE_BUDGET
	print("%s preset at %dx%d, %s budget: %s" % [quality, rendered.x, rendered.y, budget_name, "met" if tour.meets(budget) else "MISSED"])
	return true
