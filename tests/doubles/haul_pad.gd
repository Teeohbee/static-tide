class_name HaulPad
extends RefCounted
# A simulated player's hands for a whole night out, sent as real pad events. It knows where things are.

const AHEAD := 4  # Cells of the way it steers for
const STOPS_IN := 13.0  # Metres off, it starts to ease down
const NEAR := 5.0
const TAPS := 0.15  # Seconds
const READS_FOR := 1.5
const BY_THE_BUOY := Vector2.ZERO

var late := 0.0  # Seconds it goes between looking up from the helm
var takes := HaulNight.HOLD  # How many it brings up before going home
var _way := PackedVector2Array()
var _bound_for := Vector2.INF
var _since_tap := 0.0
var _since_helm := INF
var _sent := {}
var _haul: SteerHaul
var _player: SteerPlayer
var _skill: SteerPlayer.Skill
var _rng: RandomNumberGenerator

func _init(skill: SteerPlayer.Skill, rng: RandomNumberGenerator) -> void:
	_skill = skill
	_rng = rng

func play(out: NightOut, delta: float) -> void:
	_since_tap += delta
	_since_helm += delta
	match out.night.stage:
		HaulNight.Stage.SAILING:
			_sail(out)
		HaulNight.Stage.HAULING:
			_trigger(0.0)
			if out.drop.is_down():
				_work(out.night, delta)
			else:
				_press(false)
		_:
			_stick(0.0)
			_tap(READS_FOR)

func let_go() -> void:
	_stick(0.0)
	_trigger(0.0)
	_press(false)

func _work(night: HaulNight, delta: float) -> void:
	if night.current.haul != _haul:
		_haul = night.current.haul
		_player = SteerPlayer.new(_haul, _skill, _rng)
	_player.think(delta)
	_press(_player.hold)
	_stick(_player.move)

func _sail(out: NightOut) -> void:
	var at := out.barge.at()
	var to := _next(out.night, at)
	if to != _bound_for:
		_bound_for = to
		_way = _way_to(out.places, at, to)
	var left := at.distance_to(to)
	if left < NEAR:
		var is_slow := out.barge.velocity.length() <= 0.9
		_stick(0.0)
		_trigger(0.0 if is_slow else -1.0)
		if is_slow:
			_tap()
		return
	_press(false)
	while _way.size() > AHEAD and at.distance_to(_way[0]) < at.distance_to(_way[AHEAD]) + 3.0 and at.distance_to(_way[0]) < 14.0:
		_way.remove_at(0)
	while _way.size() > AHEAD and at.distance_to(_way[AHEAD]) < NEAR:
		_way.remove_at(0)
	var aim := to if _way.size() <= AHEAD else _way[AHEAD]
	var off := angle_difference(out.barge.heading, atan2(-(aim - at).x, -(aim - at).y))
	if _since_helm < late:
		return
	_since_helm = 0.0
	_stick(clampf(-off * (1.5 if late > 0.0 else 2.5), -1.0, 1.0) if absf(off) > 0.04 else 0.0)
	_trigger(0.3 if absf(off) > 0.7 or left < STOPS_IN else 1.0)

func _next(night: HaulNight, at: Vector2) -> Vector2:
	if night.results.size() >= takes:
		return BY_THE_BUOY
	var found := Vector2.INF
	for it in night.lying:
		if found == Vector2.INF or it.at.distance_to(at) < found.distance_to(at):
			found = it.at
	return found

func _way_to(places: HaulPlaces, from: Vector2, to: Vector2) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i((HaulPlaces.REGION.position / HaulPlaces.CELL).floor(), (HaulPlaces.REGION.size / HaulPlaces.CELL).ceil())
	grid.cell_size = Vector2.ONE * HaulPlaces.CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(grid.region.position.x, grid.region.end.x):
		for y in range(grid.region.position.y, grid.region.end.y):
			var cell := Vector2i(x, y)
			grid.set_point_solid(cell, not places.can_sail_to(Vector2(cell) * HaulPlaces.CELL))
	return grid.get_point_path(_cell(from), _cell(to))

static func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at / HaulPlaces.CELL).round())

func _tap(after := 0.4) -> void:
	if _since_tap > after:
		_since_tap = 0.0
		_press(true)
	elif _since_tap > TAPS:
		_press(false)

func _press(down: bool) -> void:
	if _sent.get(JOY_BUTTON_A, false) == down:
		return
	_sent[JOY_BUTTON_A] = down
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = down
	event.pressure = 1.0 if down else 0.0
	Input.parse_input_event(event)

func _stick(over: float) -> void:
	_push(JOY_AXIS_LEFT_X, signf(over) * lerpf(InputMap.action_get_deadzone("move_right"), 1.0, absf(over)) if over != 0.0 else 0.0)

# Ahead on the right trigger, astern on the left
func _trigger(pull: float) -> void:
	_push(JOY_AXIS_TRIGGER_RIGHT, maxf(pull, 0.0))
	_push(JOY_AXIS_TRIGGER_LEFT, maxf(-pull, 0.0))

func _push(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
