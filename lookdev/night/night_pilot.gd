class_name NightPilot
extends Node
# Sails the trip by itself, to time it, photograph it or measure it, and checks what the tug can reach

const NEAR := 9.0
const GRID := 3.0
const MEASURES_FOR := 45.0
const SETTLES := 25  # Frames
# Name, where, bearing in degrees (0 north, 90 east), hour
const PICTURES := [["out-1-home", Vector2.ZERO, 228.0, 19.15], ["out-2-lantern-from-home", Vector2(-60, 38), 253.0, 19.4],
	["out-3-road", Vector2(-330, 215), 190.0, 20.4], ["out-4-jam", Vector2(28, 235), 170.0, 21.0], ["out-5-washline", Vector2(-470, 137), 238.0, 21.8],
	["out-6-over-roofs", Vector2(-420, 112), 200.0, 21.8], ["home-1-turned", Vector2(-515, 168), 60.0, 27.7], ["home-2-shrine", Vector2(430, -40), 25.0, 23.0],
	["home-3-dawn", Vector2(-330, 80), 100.0, 29.6], ["home-4-sign", Vector2(-110, 40), 70.0, 30.0], ["home-5-pontoon", Vector2(3, -2), 10.0, 21.5],
	["home-6-in", Vector2(-25, 30), 60.0, 30.4]]

var sail: Node3D
var pictures := ""
var measures := false
var _way: Array[Vector2] = []
var _next := 1
var _seconds := 0.0
var _out_seconds := 0.0
var _bumps := 0
var _frames: Array[float] = []

static func asked_for(for_sail: Node3D) -> NightPilot:
	var pilot := NightPilot.new()
	pilot.sail = for_sail
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stills="):
			pilot.pictures = arg.trim_prefix("--stills=")
		pilot.measures = pilot.measures or arg == "--fps"
	if OS.get_cmdline_user_args().is_empty():
		pilot.free()
		return null
	return pilot

func _ready() -> void:
	for p: Array in sail.map.data.route:
		_way.push_front(NightMap.point(p))
	sail.barge.bumped.connect(func(_impact: float, _at: Vector3) -> void: _bumps += 1)
	if measures:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	elif pictures != "":
		_take_pictures.call_deferred()
	else:
		_check_the_barrier()

func steer(delta: float) -> void:
	_seconds += delta
	if measures and _seconds > 2.0:
		_frames.append(delta)
		if _seconds > MEASURES_FOR:
			_report_frames()
			get_tree().quit()
	var at := Vector2(sail.barge.position.x, sail.barge.position.z)
	var to_go := _way[_next] - at
	var is_last := _next == _way.size() - 1
	if is_last and to_go.length() < NEAR:
		sail.barge.drive(0.0, -1.0 if sail.barge.velocity.dot(sail.barge.forward()) > 0.3 else 0.0, delta)
		if sail.barge.velocity.length() < 0.5:
			_arrive()
	else:
		if to_go.length() < NEAR:
			_next += 1
		var off := angle_difference(sail.barge.heading, atan2(-to_go.x, -to_go.y))
		if absf(off) > 0.6:
			sail.barge.drive(-signf(off), 0.25, delta)
		else:
			Helmsman.sail(sail.barge, to_go.normalized(), delta)

func _arrive() -> void:
	if _out_seconds == 0.0:
		if not sail.has_turned:
			return
		_out_seconds = _seconds
		_way.reverse()
		_next = 1
		return
	print("Out %.0f s, home %.0f s, %d knocks, hour on arrival %.2f" % [_out_seconds, _seconds - _out_seconds, _bumps, sail.look.hour])
	get_tree().quit()

func _report_frames() -> void:
	_frames.sort()
	var total := 0.0
	for frame in _frames:
		total += frame
	print("%.0f fps average, %.0f fps at the slowest 1%%" % [_frames.size() / total, 1.0 / _frames[int(_frames.size() * 0.99)]])

func _take_pictures() -> void:
	sail.set_process(false)
	for picture: Array in PICTURES:
		sail.barge.position = Vector3(picture[1].x, 0, picture[1].y)
		sail.barge.heading = -deg_to_rad(picture[2])
		sail.show_hour(picture[3])
		sail._move_the_city()
		sail.rig.snap(CameraRig.Shot.SAIL)
		for frame in SETTLES:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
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
