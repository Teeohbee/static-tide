class_name HomeSignsMode
extends ZoneMode
# As dusk falls, the camera goes to each newly mended sign as it lights, one after another. A skips to the next.

const DARK_FOR := 0.7  # Seconds on the dead sign
const STUTTERS := 0.55
const LIT_FOR := 1.9
const OFF: Array[Vector2] = [Vector2(0.12, 0.22), Vector2(0.34, 0.4)]  # Stretches of the stutter when it's out

var due: Array[String] = []
var elapsed := 0.0
var _caught := false
var _moving_on := false
var _home: Home

func _init(home: Home) -> void:
	super(home)
	_home = home

func enter() -> void:
	zone.camera_rig.hold = true
	_look_at_the_next()

func exit() -> void:
	zone.camera_rig.hold = false
	for id in due:
		_home.signs.light(id, true)
	due.clear()
	_home.look.lamps_moved()

func _look_at_the_next() -> void:
	elapsed = 0.0
	_caught = false
	_moving_on = false
	zone.camera.global_transform = Home.sign_view(due[0])

func process(delta: float, input: WardInput) -> void:
	if _moving_on:
		return
	elapsed += delta
	var on := is_on(elapsed - DARK_FOR)
	if on != _home.signs.is_lit(due[0]):
		_home.signs.light(due[0], on)
		_home.look.lamps_moved()
	if on and not _caught:
		_caught = true
		Audio.play_cue("sign_lights")
		Haptics.play("sign_lights")
	var is_lit := elapsed > DARK_FOR + STUTTERS
	if elapsed > DARK_FOR + STUTTERS + LIT_FOR or (is_lit and input.act_pressed):
		_moving_on = true
		zone.blink_to(_move_on)

func _move_on() -> void:
	due.pop_front()
	if due.is_empty():
		_home.back_on_the_roof()
	else:
		_look_at_the_next()

static func is_on(since: float) -> bool:
	return since >= 0.0 and not OFF.any(func(out: Vector2) -> bool: return since >= out.x and since < out.y)
