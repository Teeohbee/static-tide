class_name HomePilot
extends Node
# Takes the rough Home's pictures, or plays it with real pad events

const SETTLES := 6  # Frames
const GIVES_UP := 75.0
const TAPS := 0.12
const PAUSES := 0.35
const OUT := Vector2(8, 24)
# Name, light, eye and what it looks at. Up to y the deck's frame, from the ward's when the last says so.
const PICTURES := [
	["1-from-the-boat", 0, Vector3(6.5, 3.6, 17), Vector3(4.5, 2.6, 0), false],
	["2-deck", 0, Vector3(8.8, 2.6, 8.6), Vector3(2.5, 1.6, -1), false],
	["3-bar", 0, Vector3(6.2, 2.1, 5.6), Vector3(3.8, 1.5, -1), false],
	["4-workshop", 0, Vector3(8.7, 2.2, 0.6), Vector3(5.4, 1.4, -4), false],
	["5-terrace", 0, Vector3(1.4, 5.4, -7.4), Vector3(5, 3.4, 4), false],
	["6-view-from-terrace", 0, Vector3(3.6, 5.2, -1.6), Vector3(5.6, 1.6, 12), false],
	["7-skyline-from-the-south", 0, Vector3(4, 7, 58), Vector3(-2, 7, -10), true],
	["8-skyline-from-the-east", 0, Vector3(62, 9, 22), Vector3(0, 6, -14), true],
	["9-skyline-from-above", 3, Vector3(48, 62, 74), Vector3(0, 0, -8), true],
	["10-deck-by-day", 3, Vector3(9.4, 4.4, 14), Vector3(3, 1.6, -1), false],
	["11-deck-by-night", 1, Vector3(9.4, 4.4, 14), Vector3(3, 1.6, -1), false],
]

var home: Node3D
var folder := ""
var plays := false
var measures := false  # Plays it as the ward's own probe does: a clear night, the Deck preset, 800p
var failed := false
var _visits: Array[String] = []
var _stroller := HomeStroller.new()
var _bound_for := ""
var _routes := {}  # Found before it sets off: a search takes up to 100 ms, which would count as a slow frame
var _sent := {}
var _since := 0.0
var _seconds := 0.0
var _sailed := false
var _stuck := 0.0
var _was := Vector3.ZERO

static func asked_for(rough: Node3D) -> HomePilot:
	var pilot := HomePilot.new()
	pilot.home = rough
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stills="):
			pilot.folder = arg.trim_prefix("--stills=")
		elif arg.begins_with("--layout="):
			rough.lay_out(arg.trim_prefix("--layout=").to_int() - 1)
		pilot.measures = pilot.measures or arg == "--measure"
		pilot.plays = pilot.plays or pilot.measures or arg == "--play"
	if pilot.folder == "" and not pilot.plays:
		pilot.free()
		return null
	return pilot

func _ready() -> void:
	process_priority = -10
	_visits.assign(HomePlan.PEOPLE.keys())
	if plays:
		_find_routes()
	if folder != "":
		_take_pictures()
	elif measures:
		_set_up_to_measure()

func _find_routes() -> void:
	var step := HomePlan.at(HomePlan.STEP, HomePlan.DECK_Y)
	var from := step
	for id in _visits:
		_routes[id] = HomeStroller.find(home.decks, from, home.plan.talks_from(id))
		from = home.plan.talks_from(id)
	_routes["boat"] = HomeStroller.find(home.decks, from, step)

func _set_up_to_measure() -> void:
	plays = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	home.look.light_touch = true
	home.set_light(1)
	for attempt in 6:
		for frame in 90:
			await get_tree().process_frame
		if _is_800p():
			break
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(1280, 800)
	home.frames = HomeFrames.new()
	plays = true

func _is_800p() -> bool:
	return get_window().mode == Window.MODE_WINDOWED and get_viewport().get_texture().get_image().get_size() == Vector2i(1280, 800)

func _take_pictures() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	home.set_process(false)
	home.animate_the_ward()
	for layout in HomePlan.LAYOUTS.size():
		home.lay_out(layout)
		for picture: Array in PICTURES:
			if layout > 0 and not (picture[0] as String).contains("skyline-from-the-e") and not (picture[0] as String).begins_with("1-"):
				continue
			home.set_light(picture[1])
			var eye: Vector3 = picture[2]
			var to: Vector3 = picture[3]
			if not picture[4]:
				eye = HomePlan.at(Vector2(eye.x, eye.z), eye.y)
				to = HomePlan.at(Vector2(to.x, to.z), to.y)
			home.rig.camera.global_transform = Transform3D(Basis.looking_at(to - eye), eye)
			for frame in SETTLES:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(folder.path_join("layout%d-%s.png" % [layout + 1, picture[0]]))
	get_tree().quit()

# --- Playing it ---

func _process(delta: float) -> void:
	if not plays:
		return
	_seconds += delta
	_since += delta
	if _seconds > GIVES_UP:
		_finish("gave up in stage %d with %s left, %d steps to go" % [home.stage, _visits, _stroller.way.size()])
		return
	match home.stage:
		home.Stage.ASHORE:
			_ashore(delta)
		home.Stage.TALKING:
			_stick(Vector2.ZERO)
			_tap(JOY_BUTTON_A)
		home.Stage.AFLOAT:
			_afloat()
		_:
			_stick(Vector2.ZERO)
			_send(JOY_BUTTON_A, false)

func _ashore(delta: float) -> void:
	if _sailed:
		_finish("")
		return
	while not _visits.is_empty() and home.talked_to.has(_visits[0]):
		print("talked to %s at %.1f s" % [_visits[0], _seconds])
		_visits.remove_at(0)
	var next: String = "boat" if _visits.is_empty() else _visits[0]
	if next != _bound_for:
		_bound_for = next
		_stroller.way = _routes[next]
	var push := _stroller.push(home.walker.position)
	_stick(push.rotated(home.rig.yaw))
	if push == Vector2.ZERO:
		_tap(JOY_BUTTON_A)
		return
	_stuck = _stuck + delta if home.walker.position.distance_to(_was) < 0.2 * delta else 0.0
	_was = home.walker.position
	if _stuck > 1.0:
		_finish("stuck on the way to %s at %s" % [next, HomePlan.from_ward(Vector2(_was.x, _was.z))])

func _afloat() -> void:
	var to := Vector2(home.moored_at().x, home.moored_at().z) if _sailed else OUT
	var at := Vector2(home.barge.position.x, home.barge.position.z)
	var off := angle_difference(home.barge.heading, atan2(-(to - at).x, -(to - at).y))
	var left := at.distance_to(to)
	_sailed = _sailed or left < 5.0
	_stick(Vector2(clampf(-off * 2.0, -1.0, 1.0), 0))
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0 if _sailed and left < 6.0 else 0.35 if absf(off) > 0.6 or left < 10.0 else 0.8)
	if _sailed and home.can_moor():
		_tap(JOY_BUTTON_A)
	else:
		_send(JOY_BUTTON_A, false)

func _finish(wrong: String) -> void:
	plays = false
	if measures and not _is_800p():
		wrong = "not drawn at 800p"
	print("PLAYED in %.1f s: %s" % [_seconds, "everyone, out and back" if wrong == "" else wrong])
	home.frames.save()
	for part: String in home.frames.parts():
		print("%s: %.1f average, %.1f slowest 1%%" % [part, home.frames.average_fps(part), home.frames.low_fps(part)])
	get_tree().quit(int(wrong != ""))

func _tap(which: JoyButton) -> void:
	if _since > PAUSES:
		_since = 0.0
		_send(which, true)
	elif _since > TAPS:
		_send(which, false)

func _send(which: JoyButton, down: bool) -> void:
	if _sent.get(which, false) == down:
		return
	_sent[which] = down
	var event := InputEventJoypadButton.new()
	event.button_index = which
	event.pressed = down
	event.pressure = 1.0 if down else 0.0
	Input.parse_input_event(event)

func _stick(push: Vector2) -> void:
	_axis(JOY_AXIS_LEFT_X, push.x)
	_axis(JOY_AXIS_LEFT_Y, push.y)

func _axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
