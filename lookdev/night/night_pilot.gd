class_name NightPilot
extends Node
# Sails the trip by itself, to time it, photograph it or measure it, and checks what the tug can reach. After `--`:
# --start=<0 to 1> begins that far along, --home begins it already turned, --view=side|low|front watches from the water,
# --abuse tries to break it, --wedge jams it among the roofs, --strike=<seconds> calls down lightning, --only=<text> takes just the stills with that in their names.

const NEAR := 9.0
const GRID := 3.0
const MEASURES_FOR := 13.0
const SETTLES := 12  # Frames
const LATE := 0.45  # Seconds between a slow player's looks at where they're going
const GIVES_UP := 420.0
const VIEWS := {"side": Vector3(15.0, 1.6, 0.0), "low": Vector3(9.0, 1.2, 9.0), "front": Vector3(4.0, 2.4, -17.0)}  # From the tug: starboard, up, aft
# Name, where, bearing in degrees (0 north, 90 east), hour
const PICTURES := [["out-1-home", Vector2.ZERO, 228.0, 19.15], ["out-2-lantern-from-home", Vector2(-60, 38), 253.0, 19.4],
	["out-3-road", Vector2(-330, 215), 190.0, 20.4], ["out-4-jam", Vector2(28, 235), 170.0, 21.0], ["out-5-washline", Vector2(-470, 137), 238.0, 21.8],
	["out-6-over-roofs", Vector2(-420, 112), 200.0, 21.8], ["home-1-turned", Vector2(-515, 168), 60.0, 27.7], ["home-2-shrine", Vector2(430, -40), 25.0, 23.0],
	["home-3-dawn", Vector2(-330, 80), 100.0, 29.6], ["home-4-sign", Vector2(-110, 40), 70.0, 30.0], ["home-5-pontoon", Vector2(3, -2), 10.0, 21.5],
	["home-6-in", Vector2(-25, 30), 60.0, 30.4]]

var sail: Node3D
var pictures := ""
var measures := false
var hands := false
var abuses := false
var wedges := false
var only := ""
var view := ""
var start := 0.0
var starts_home := false
var strikes_at := INF
var _way: Array[Vector2] = []
var _next := 1
var _seconds := 0.0
var _out_seconds := 0.0
var _bumps := 0
var _frames: Array[float] = []
var _gpu := 0.0
var _cpu := 0.0
var _until_look := 0.0
var _tap_left := 0.0
var _off := 0.0  # Radians the bow is off the way it should go
var _seen_off := 0.0
var _worst_at := ""
var _waterline: Array[float] = [0.0, 0.0, 0.0]
var _worst: Array[float] = [0.0, 0.0, 0.0]
var _watched := 0
var _heaviest := 0.0
var _steepest := 0.0
var _widest := 0.0
var _furthest_set := 0.0
var _slams := 0

static func asked_for(for_sail: Node3D) -> NightPilot:
	var pilot := NightPilot.new()
	pilot.sail = for_sail
	var asked := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stills="):
			pilot.pictures = arg.trim_prefix("--stills=")
		if arg.begins_with("--only="):
			pilot.only = arg.trim_prefix("--only=")
		if arg.begins_with("--strike="):
			pilot.strikes_at = arg.trim_prefix("--strike=").to_float()
		if arg.begins_with("--view="):
			pilot.view = arg.trim_prefix("--view=")
		if arg.begins_with("--start="):
			pilot.start = arg.trim_prefix("--start=").to_float()
		pilot.starts_home = pilot.starts_home or arg == "--home"
		pilot.hands = pilot.hands or arg == "--hands"
		pilot.abuses = pilot.abuses or arg == "--abuse"
		pilot.wedges = pilot.wedges or arg == "--wedge"
		pilot.measures = pilot.measures or arg == "--fps"
		asked = asked or arg == "--sail" or arg == "--fps" or arg == "--hands" or arg == "--abuse" or arg == "--wedge" or arg.begins_with("--stills=")
	if not asked:
		pilot.free()
		return null
	pilot.abuses = pilot.abuses or pilot.wedges
	pilot.hands = pilot.hands or pilot.abuses
	return pilot

func _ready() -> void:
	for p: Array in sail.map.data.route:
		_way.push_front(NightMap.point(p))
	sail.barge.bumped.connect(func(_impact: float, _at: Vector3) -> void: _bumps += 1)
	sail.barge.slammed.connect(func(_force: float) -> void: _slams += 1)
	process_priority = 50  # After the tug has moved
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if starts_home:
		_way.reverse()
		_out_seconds = 0.001
		sail.has_turned = true
		sail.hour = sail.SMALL_HOURS
	if start > 0.0 or starts_home:
		_begin_along()
	if measures:
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
		Engine.max_fps = 0
	elif pictures != "":
		_take_pictures.call_deferred()
	elif wedges:
		_wedge.call_deferred()
	elif abuses:
		_abuse.call_deferred()
	elif start == 0.0 and not starts_home:
		_check_the_barrier()

func _begin_along() -> void:
	var length := 0.0
	for i in _way.size() - 1:
		length += _way[i].distance_to(_way[i + 1])
	var left := length * start
	while left > _way[_next - 1].distance_to(_way[_next]):
		left -= _way[_next - 1].distance_to(_way[_next])
		_next += 1
	var along := (_way[_next] - _way[_next - 1]).normalized()
	var at := _way[_next - 1] + along * left
	sail.barge.position = Vector3(at.x, 0, at.y)
	sail.barge.heading = atan2(-along.x, -along.y)
	sail.barge.velocity = Vector3(along.x, 0, along.y) * 6.0
	if not starts_home:
		sail.hour = lerpf(sail.DUSK, sail.NIGHT, clampf(start / sail.NIGHT_BY, 0.0, 1.0))
	sail.sea.time = 40.0
	sail._blow(0.0, true)
	sail.rig.snap(CameraRig.Shot.SAIL)

func _process(_delta: float) -> void:
	_watch_the_waterline()
	if _seconds > strikes_at:
		strikes_at = INF
		sail.strike(1.0)
	if view == "":
		return
	var from: Vector3 = VIEWS[view]
	var tug: Vector3 = sail.barge.position
	var eye := tug + Basis(Vector3.UP, sail.barge.heading) * from
	eye.y = maxf(from.y, sail.sea.height(Vector2(eye.x, eye.z)) + 0.7)
	sail.rig.hold = true
	sail.rig.camera.look_at_from_position(eye, tug + Vector3(0, 1.4, 0))

# How far the hull's own waterline is from the wave, at the bow, middle and stern
func _watch_the_waterline() -> void:
	var tug: NightBarge = sail.barge
	for i in 3:
		if i == 1 and absf(tug.off_the_water(0.0)) > _worst[1]:
			_worst_at = "%.0f s, turning %.1f a second" % [_seconds, tug._yaw_rate]
		var off := tug.off_the_water([NightBarge.BOW_AT, 0.0, -NightBarge.BOW_AT][i])
		_waterline[i] += absf(off)
		_worst[i] = maxf(_worst[i], absf(off))
	_watched += 1
	_heaviest = maxf(_heaviest, absf(tug.heave))
	_steepest = maxf(_steepest, absf(rad_to_deg(tug.pitch)))
	_widest = maxf(_widest, absf(rad_to_deg(tug.roll)))
	var aside: float = absf(tug.velocity.dot(tug.global_basis.x))
	_furthest_set = maxf(_furthest_set, aside)

# A player who looks up every so often, answers what they saw the time before, and taps the stick all the way over
func press(delta: float) -> void:
	if abuses:
		return
	_until_look -= delta
	_tap_left -= delta
	var controls := _controls(delta)
	if _tap_left <= 0.0:
		Input.action_release("move_left")
		Input.action_release("move_right")
	if _until_look > 0.0:
		return
	_until_look = LATE
	var off := _seen_off
	_seen_off = _off
	_tap_left = minf(LATE, absf(off) / BargeMotion.TURN_AT_SPEED)
	if absf(off) > 0.05:
		Input.action_press("move_left" if off > 0.0 else "move_right")
	Input.action_press("throttle") if controls.y > 0.05 else Input.action_release("throttle")
	Input.action_press("astern") if controls.y < -0.05 else Input.action_release("astern")

# What a careless player does, and whether the boat, the camera and the numbers survive it
func _abuse() -> void:
	const HOLDS := [["throttle", 12.0], ["astern", 5.0], ["move_right", 6.0], ["throttle", 12.0], ["look_up", 4.0], ["look_down", 4.0], ["look_left", 5.0], ["", 6.0]]
	const TAPS := ["next_target", "next_target", "next_target", "next_target", "rest"]
	var lowest := INF
	var deepest := INF
	for hold: Array in HOLDS:
		if hold[0] != "":
			Input.action_press(hold[0])
		for frame in int(hold[1] * 30.0):
			await get_tree().process_frame
			lowest = minf(lowest, sail.rig.camera.global_position.y - sail.sea.height(Vector2(sail.rig.camera.global_position.x, sail.rig.camera.global_position.z)))
			deepest = minf(deepest, sail.map.clearance(Vector2(sail.barge.position.x, sail.barge.position.z)))
			assert(sail.barge.hull.global_transform.is_finite() and sail.rig.camera.global_transform.is_finite())
		if hold[0] != "":
			Input.action_release(hold[0])
		print("%s: at %s, %d knocks" % [hold[0], sail.barge.position.snappedf(0.1), _bumps])
	for i in TAPS.size() + NightWeather.IDEAS.size() + 1:
		var tap: String = TAPS[i] if i < TAPS.size() else "fish_log"
		Input.action_press(tap)
		await get_tree().process_frame
		Input.action_release(tap)
		for frame in 12:
			await get_tree().process_frame
	print("Camera never nearer the water than %.2f m, hull never nearer a wall than %.2f m, ended in %s with %s off, back at %s" % [lowest, deepest,
		sail.weather.name, sail.weather.off.keys(), sail.barge.position.snappedf(0.1)])
	get_tree().quit()

# Jams the tug in the tightest gaps far out, pointing each way, and says whether going ahead or astern gets it out
func _wedge() -> void:
	var gaps: Array[Vector3] = []  # x, z, how open it is
	for x in range(-600, -260, 3):
		for z in range(0, 300, 3):
			var at := Vector2(x, z)
			var room: float = sail.map.clearance(at)
			if room < WardPlaces.HULL_RADIUS or room > WardPlaces.HULL_RADIUS + 1.0:
				continue
			var open := 0.0
			for i in 8:
				open += clampf(sail.map.clearance(at + Vector2.from_angle(i * TAU / 8.0) * 7.0), 0.0, 6.0)
			gaps.append(Vector3(x, z, open))
	gaps.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
	for i in 6:
		var gap: Vector3 = gaps[i * 5]
		var got: Array[String] = []
		for quarter in 4:
			var from := Vector3(gap.x, 0, gap.y)
			sail.barge.position = from
			sail.barge.heading = quarter * TAU / 4.0
			sail.barge.velocity = Vector3.ZERO
			var best := 0.0
			for turn in 6:
				var pull := "throttle" if turn % 2 == 0 else "astern"
				var rudder := "move_left" if turn % 4 < 2 else "move_right"
				Input.action_press(pull)
				Input.action_press(rudder)
				for frame in 90:
					await get_tree().process_frame
					best = maxf(best, sail.barge.position.distance_to(from))
				Input.action_release(pull)
				Input.action_release(rudder)
			got.append("%.0f" % best)
		print("Gap at (%.0f, %.0f), openness %.0f of 48: got %s m away, now %.2f m from a wall, %d knocks" % [gap.x, gap.y, gap.z, got,
			sail.map.clearance(Vector2(sail.barge.position.x, sail.barge.position.z)), _bumps])
	get_tree().quit()

func steer(delta: float) -> void:
	var controls := _controls(delta)
	sail.barge.drive(controls.x, controls.y, delta)

func _controls(delta: float) -> Vector2:
	_seconds += delta
	if measures and _seconds > 2.0:
		_frames.append(delta)
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		if _seconds > MEASURES_FOR:
			_report_frames()
			get_tree().quit()
	var at := Vector2(sail.barge.position.x, sail.barge.position.z)
	var to_go := _way[_next] - at
	var is_last := _next == _way.size() - 1
	if _seconds > GIVES_UP:
		print("Gave up at %s after %.0f s" % [at, _seconds])
		get_tree().quit()
	if is_last and to_go.length() < NEAR:
		if sail.barge.velocity.length() < 0.8:
			_arrive()
		return Vector2(0.0, -1.0 if sail.barge.velocity.dot(sail.barge.forward()) > 0.3 else 0.0)
	if to_go.length() < NEAR:
		_next += 1
	_off = angle_difference(sail.barge.heading, atan2(-to_go.x, -to_go.y))
	if absf(_off) > 0.6:
		return Vector2(-signf(_off), 0.25)
	return Helmsman.helm(sail.barge, to_go.normalized())

func _arrive() -> void:
	if _out_seconds == 0.0:
		if not sail.has_turned:
			return
		_out_seconds = _seconds
		_way.reverse()
		_next = 1
		return
	print("%s: waterline off by %s m on average, %s at worst (bow, middle, stern); rose %.2f m, pitched %.1f, rolled %.1f, set %.1f m/s, %d slams, worst at %s" % [sail.weather.name,
		_waterline.map(func(sum: float) -> String: return "%.2f" % (sum / _watched)), _worst.map(func(most: float) -> String: return "%.2f" % most), _heaviest, _steepest, _widest, _furthest_set, _slams, _worst_at])
	print("Out %.0f s, home %.0f s, %d knocks, hour on arrival %.2f" % [_out_seconds, _seconds - _out_seconds, _bumps, sail.look.hour])
	get_tree().quit()

func _report_frames() -> void:
	_frames.sort()
	var total := 0.0
	for frame in _frames:
		total += frame
	print("%.0f fps average, %.0f fps at the slowest 1%%; main view %.1f ms on the GPU, scripts %.1f ms, at %s" % [_frames.size() / total, 1.0 / _frames[int(_frames.size() * 0.99)],
		_gpu / _frames.size(), _cpu / _frames.size(), get_window().size])

func _take_pictures() -> void:
	sail.set_process(false)
	for picture: Array in PICTURES:
		if only != "" and not only in picture[0]:
			continue
		sail.barge.position = Vector3(picture[1].x, 0, picture[1].y)
		sail.barge.heading = -deg_to_rad(picture[2])
		sail.show_hour(picture[3])
		sail._move_the_city()
		sail.sea.time = 40.0
		sail._blow(0.0, true)
		sail.rig.snap(CameraRig.Shot.SAIL)
		if strikes_at < INF:
			sail.strike(1.0)
		for frame in SETTLES:
			await get_tree().process_frame
		sail.rig.snap(CameraRig.Shot.SAIL)
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(pictures.path_join(picture[0] + ".png"))
	get_tree().quit()

# Floods the open water from home and says how far south it gets, and whether the lantern can be reached
func _check_the_barrier() -> void:
	var seen := {Vector2i.ZERO: true}
	var todo: Array[Vector2i] = [Vector2i.ZERO]
	var furthest_south := 0.0
	var gets_past := 0
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to := cell + step
			var at := Vector2(to) * GRID
			if seen.has(to) or sail.map.clearance(at) < WardPlaces.HULL_RADIUS * 0.9:
				continue
			seen[to] = true
			todo.append(to)
			furthest_south = maxf(furthest_south, at.y)
			if at.y > _road_at(at.x) + 12.0:
				gets_past += 1
	var lantern := Vector2i((_way[-1] / GRID).round())
	print("Reached %d cells, furthest south %.0f m, %d past the expressway, lantern %s" % [seen.size(), furthest_south, gets_past,
		"reached" if seen.has(lantern) else "NOT reached"])

# How far south the expressway runs at x
func _road_at(x: float) -> float:
	var road := INF
	var nearest := INF
	for p: Array in sail.map.data.fly:
		if absf(p[0] - x) < nearest:
			nearest = absf(p[0] - x)
			road = p[1]
	return road
