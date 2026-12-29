extends Node
# A scripted tour for frame time, on the Deck preset at 800p unless told otherwise:
#   godot --windowed --resolution 1280x800 --path . res://tools/perf_probe.tscn -- --out=/tmp/perf [--quality=deck|high]
#     [--seconds=15] [--settle=30] [--weather=downpour] [--place=home|ward]
# Start it windowed: the game starts fullscreen, and leaving fullscreen on macOS doesn't always stick. A frame drawn
# at any size but 800p is left out and the window put back; if a leg loses more than a tenth of its frames that
# way, or the run ends at the wrong size, summary.csv says INVALID and it exits with 1.
# Home by default, with four finds on the tug and everything returned, lit and bought: walk the deck, look at the tug, look out from the garden, talk at Rui's bar, then out hauling.
# --place=ward has seven legs on a downpour night (--weather=clear or any other for another): sail between the towers and round the ward, fight a fish at the Neon
# Canal, haul at the canal on the terminal, walk from the landing up through the towers to Rui's door and into her shop, then out hauling: under way,
# at the console and with the sonar filling the screen. Each records every frame's time, draw calls and
# VRAM to frames.csv and a still from halfway to <leg>.png, then writes summary.csv (one row per leg and one for the whole tour) and prints it.
# --settle drops each leg's first frames, where the camera cuts and the leg's materials first draw.

const RESOLUTION := Vector2i(1280, 800)

var out_dir := "/tmp/perf"
var quality := GameSettings.QUALITY_DECK
var seconds_per_leg := 15.0
var settle_frames := 30
var weather_name := "downpour"

var place := "home"
var home: Home
var ward: Ward
var _leg := ""
var _legs := {}
var _frames_csv: FileAccess
var _settle_left := 0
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
		elif arg.begins_with("--place="):
			place = arg.trim_prefix("--place=")
		elif arg.begins_with("--settle="):
			settle_frames = int(arg.trim_prefix("--settle="))
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # Measure the frame's cost, not the screen's refresh
	_run.call_deferred()

func _process(delta: float) -> void:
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
	var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var vram := int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	(_legs[_leg] as PerfStats).add(delta, calls, vram)
	_frames_csv.store_line("%s,%.3f,%d,%d" % [_leg, delta * 1000.0, calls, vram])

func _run() -> void:
	await _size_window()
	GameState.save_file_path = "user://perf_probe_save.json"
	Zone.settings_path = "user://perf_probe_settings.cfg"
	GameState.reset()
	var zone: Zone = load("res://world/ward.tscn" if place == "ward" else Home.SCENE).instantiate()
	ward = zone as Ward
	home = zone as Home
	add_child(zone)
	zone.focus_pause.allowed = func() -> bool: return false
	zone.settings.quality = quality
	zone.settings.retro_filter = false
	zone.apply_settings()
	Engine.max_fps = 0  # Measure the frame's cost, not the player's cap
	zone._start_game(true)
	GameState.haul = SalvageThing.records().slice(0, 4).map(func(record: Dictionary) -> Dictionary:
		return {"name": record.name, "worth": int(record.worth), "fetched": int(record.worth), "condition": 1.0})
	GameState.changed.emit()
	for id in Treasures.ids(Treasures.ITEM) + Treasures.ids(Treasures.SIGN):
		GameState.hand_over(id)
	for entry: Dictionary in Upgrades.all():
		if entry.id not in Parked.GEAR:
			GameState.upgrades[entry.id] = Upgrades.max_level(entry.id)
	GameState.day = _first_day_of(weather_name)
	GameState.hour = 21.0
	zone._apply_time_of_day(true)
	zone.hud.toast("", 0.0)
	_frames_csv = FileAccess.open("%s/frames.csv" % out_dir, FileAccess.WRITE)
	_frames_csv.store_line("leg,frame_ms,draw_calls,vram_bytes")
	if home:
		await _home()
	else:
		await _sail()
		await _fish()
		await _haul()
		await _walk()
	await _night_out(zone)
	_frames_csv.close()
	get_tree().quit(0 if _write_summary() else 1)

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

func _first_day_of(weather: String) -> int:
	for day in range(2, 200):
		if Calendar.weather(day) == weather:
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
	for action: String in ["move_left", "move_right", "move_up", "move_down", "throttle", "astern"]:
		Input.action_release(action)

# Holds the stick toward a direction on the ground, as a player would: the modes turn it by the camera's yaw
func _push_stick_toward(direction: Vector2) -> void:
	_push_stick(direction.normalized().rotated(ward.camera_rig.yaw))

func _push_stick(stick: Vector2) -> void:
	Input.action_press("move_right", maxf(stick.x, 0.0))
	Input.action_press("move_left", maxf(-stick.x, 0.0))
	Input.action_press("move_down", maxf(stick.y, 0.0))
	Input.action_press("move_up", maxf(-stick.y, 0.0))

func _steer_barge_toward(direction: Vector2) -> void:
	var controls := Helmsman.helm(ward.barge, direction.normalized())
	Input.action_press("move_right", maxf(controls.x, 0.0))
	Input.action_press("move_left", maxf(-controls.x, 0.0))
	Input.action_press("throttle", maxf(controls.y, 0.0))
	Input.action_press("astern", maxf(-controls.y, 0.0))

func _sail() -> void:
	ward.barge.position = WardPlaces.BARGE_START
	ward.barge.heading = 0.0
	ward.snap_camera()
	var at := Vector2(WardPlaces.BARGE_START.x, WardPlaces.BARGE_START.z)
	var way: Array[Vector2] = []
	for spot: String in ["floodgate", "estuary", "market", "canal"]:
		var to := Vector2(WardPlaces.SPOTS[spot].x, WardPlaces.SPOTS[spot].z)
		way.append_array(WardRoute.by_water(at, to))
		way.append(to)
		at = to
	await _record("sail", func(_delta: float) -> void:
		var here := Vector2(ward.barge.position.x, ward.barge.position.z)
		if way.size() > 1 and here.distance_to(way[0]) < 3.0:
			way.pop_front()
		_steer_barge_toward(way[0] - here))
	print("sailed to ", ward.barge.position)

func _fish() -> void:
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.barge.heading = 0.0
	ward.barge.velocity = Vector3.ZERO
	GameState.hour = 21.0
	ward.start_fishing()
	var session: FishingSession = (ward.mode_controllers[Ward.Mode.FISH] as FishMode).reel.session
	session.fish = FishDb.get_fish("skyline_mackerel")  # A jumper: runs and jumps both play
	session.power = 0.6
	session.cast()
	ward.barge.show_line(ward.barge.cast_point(session.cast_distance))
	session.state = FishingSession.State.BITE
	session.bite_left = session.bite_window
	session._hook()
	ward.snap_camera()
	# Held mid-fight: never landed, snapped, slipped or tired out
	await _record("fish", func(_delta: float) -> void:
		session.distance = session.cast_distance * 0.5
		session.tension = minf(session.tension, 0.8)
		session.stamina_left = maxf(session.stamina_left, 1.0))
	ward.stop_fishing()

func _haul() -> void:
	GameState.upgrades["winch"] = 1
	ward.barge.position = WardPlaces.SPOTS.canal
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
	ward.shore.go("jetty")
	ward.hud.toast("", 0.0)
	ward.snap_camera()
	var way := WardRoute.on_foot(ward.builder.walk_map, ward.walker.position, WardPlaces.rui_door(), 1.0)
	await _record("walk", func(_delta: float) -> void:
		if ward.shore.inside:
			_push_stick_toward(Vector2(0, -1))
			return
		if ward.fx.is_busy():
			return
		if way.is_empty():
			ward.shore.enter_shop()
			return
		if not way[0].link.is_empty():
			ward.walking.take(way.pop_front().link)
			return
		var away := Vector2(way[0].at.x - ward.walker.position.x, way[0].at.z - ward.walker.position.z)
		if away.length() < 0.3:
			way.pop_front()
			return
		_push_stick_toward(away))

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

func _night_out(zone: Zone) -> void:
	zone.settings.save()
	zone.queue_free()
	await get_tree().process_frame
	var out: NightOut = (load(NightOut.SCENE) as PackedScene).instantiate()
	add_child(out)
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
