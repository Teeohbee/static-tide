class_name HaulPad
extends PretendPad
# A simulated player's hands for a whole night, sent as real pad events. It knows where things are, so it can't say whether looking is fun.

const AHEAD := 4  # Cells of the way it steers for
const STOPS_IN := 13.0  # Metres off, it starts to ease down
const NEAR := 5.0
const TAPS := 0.15  # Seconds

var takes := HaulNight.HOLD  # How many it brings up before going home
var leaves_first := false  # Walks away from the first thing it finds
var _way := PackedVector2Array()
var _bound_for := Vector2.INF
var _since_tap := 0.0
var _left := false
var _left_at := Vector2.INF
var _sent := {}

func play(sail: Node3D, delta: float) -> void:
	var night: HaulNight = sail.night
	_since_tap += delta
	match night.stage:
		HaulNight.Stage.SAILING:
			_sail(sail, night, delta)
		HaulNight.Stage.HAULING:
			_trigger(0.0)
			if leaves_first and not _left:
				_left = true
				_left_at = night.current.at
				_since_tap = -1.5  # Has a look first
				_stick(0.0)
			elif _left_at == night.current.at:
				_tap(JOY_BUTTON_B)
			else:
				_work(night, delta)
		_:
			_stick(0.0)
			_tap(JOY_BUTTON_A, READS_FOR)

func _work(night: HaulNight, delta: float) -> void:
	if night.current.haul != _haul:
		_haul = night.current.haul
		_player = SteerPlayer.new(_haul, _skill, _rng)
	_player.think(delta)
	button(JOY_BUTTON_A, _player.hold)
	_stick(_player.move)

func _sail(sail: Node3D, night: HaulNight, _delta: float) -> void:
	var at: Vector2 = sail.at()
	var to := _next(night, at)
	if to != _bound_for:
		_bound_for = to
		_way = (sail.places as HaulPlaces).way(at, to)
	var left := at.distance_to(to)
	if left < NEAR:
		_stick(0.0)
		_trigger(-1.0 if sail.speed() > 0.9 else 0.0)
		if sail.speed() <= 0.9:
			_tap(JOY_BUTTON_A)
		return
	_tap_up()
	while _way.size() > AHEAD and at.distance_to(_way[0]) < at.distance_to(_way[AHEAD]) + 3.0 and at.distance_to(_way[0]) < 14.0:
		_way.remove_at(0)
	var aim := to if _way.size() <= AHEAD else _way[mini(AHEAD, _way.size() - 1)]
	var off := angle_difference(sail.barge.heading, atan2(-(aim - at).x, -(aim - at).y))
	_stick(clampf(-off * 2.5, -1.0, 1.0) if absf(off) > 0.04 else 0.0)
	_trigger(0.3 if absf(off) > 0.7 or left < STOPS_IN else 1.0)

func _next(night: HaulNight, at: Vector2) -> Vector2:
	if night.results.size() >= takes:
		return Vector2(0, 4)
	var found := Vector2.ZERO
	for it in night.lying:
		if it.at != _left_at and (found == Vector2.ZERO or it.at.distance_to(at) < found.distance_to(at)):
			found = it.at
	return found

# Presses it once, after waiting this long
func _tap(which: JoyButton, after := 0.4) -> void:
	if _since_tap > after:
		_since_tap = 0.0
		_send(which, true)
	elif _since_tap > TAPS:
		_send(which, false)

func _tap_up() -> void:
	_send(JOY_BUTTON_A, false)
	_send(JOY_BUTTON_B, false)

func button(which: JoyButton, down: bool) -> void:
	_send(which, down)

func _send(which: JoyButton, down: bool) -> void:
	if _sent.get(which, false) == down:
		return
	_sent[which] = down
	var event := InputEventJoypadButton.new()
	event.button_index = which
	event.pressed = down
	event.pressure = 1.0 if down else 0.0
	Input.parse_input_event(event)

# Ahead on the right trigger, astern on the left
func _trigger(pull: float) -> void:
	for side: Array in [[JOY_AXIS_TRIGGER_RIGHT, maxf(pull, 0.0)], [JOY_AXIS_TRIGGER_LEFT, maxf(-pull, 0.0)]]:
		var event := InputEventJoypadMotion.new()
		event.axis = side[0]
		event.axis_value = side[1]
		Input.parse_input_event(event)
