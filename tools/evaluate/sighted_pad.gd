class_name SightedPad
extends HaulPad
# A simulated player who only steers for still water they could have seen on screen, and heads for lights when there's none

const MAKES_OUT := {  # Lines of still water it takes to notice it
	SteerPlayer.Skill.PRACTISED: 2.0,
	SteerPlayer.Skill.AVERAGE: 3.0,
	SteerPlayer.Skill.FIRST_TIMER: 5.0,
	SteerPlayer.Skill.HOLDS_ON: 3.0,
}
const LOOKS_EVERY := 0.2  # Seconds
const BEEN_THERE := 22.0  # Metres from a light, near enough to have looked round it
const NEAR_A_LIGHT := 40.0
const GIVES_UP_LIFTING := 90.0
const SAME := 1.0  # Metres
const PINNED := 0.5  # Metres a second
const PINNED_FOR := 2.5  # Seconds of getting nowhere before backing off...
const BACKS_FOR := 3.0  # ...for this long

var seen: Array[Vector2] = []  # Still water noticed and still there
var ever_seen: Array[Vector2] = []
var given_up: Array[Vector2] = []
var sees_something := false  # Still water worth going to, or a light, in view now
var pad := Pad.new()
var _known_lights: Array[Vector2] = [NightMap.LANTERN]
var _visited: Array[Vector2] = []
var backed_off: Array = []  # Where it had to
var _since_look := INF
var _pinned_for := 0.0
var _backing := 0.0
var _beside := {}  # Light -> where to sail to look at it

func play(out: NightOut, delta: float) -> void:
	pad.tick(delta)
	_since_look += delta
	if out.night.stage == HaulNight.Stage.SAILING and _since_look > LOOKS_EVERY:
		_since_look = 0.0
		look_round(out)
	if not _backs_off(out, delta):
		super(out, delta)

func _backs_off(out: NightOut, delta: float) -> bool:
	if out.night.stage != HaulNight.Stage.SAILING:
		_pinned_for = 0.0
		return false
	var is_pushing := Input.get_action_strength("throttle") > 0.2 and out.barge.at().distance_to(_bound_for) > NEAR
	_pinned_for = _pinned_for + delta if is_pushing and out.barge.velocity.length() < PINNED else 0.0
	if _pinned_for > PINNED_FOR:
		_pinned_for = 0.0
		_backing = BACKS_FOR
		backed_off.append([out.barge.at().x, out.barge.at().y])
		_stick(-1.0 if _rng.randf() < 0.5 else 1.0)
	if _backing <= 0.0:
		return false
	_backing -= delta
	_trigger(-1.0)
	if _backing <= 0.0:
		_way = _way_to(out.places, out.barge.at(), _bound_for)
	return true

func let_go() -> void:
	super()
	pad.let_go()

func look_round(out: NightOut) -> void:
	sees_something = false
	var there: Array[Vector2] = []
	for sign_of_it in out.look.still:
		var at := Vector2(sign_of_it.x, sign_of_it.y)
		there.append(at)
		if Sight.lines_tall(out.rig.camera, out.map, at, sign_of_it.z) < MAKES_OUT[_skill]:
			continue
		if not _has(ever_seen, at):
			ever_seen.append(at)
		if not _has(seen, at):
			seen.append(at)
		sees_something = sees_something or not _has(given_up, at)
	seen.assign(seen.filter(func(at: Vector2) -> bool: return _has(there, at)))
	for light: Vector2 in NightLandmarks.ALL + [NightMap.LANTERN]:
		if Sight.sees_light(out.rig.camera, out.map, light):
			sees_something = true
			if light not in _known_lights:
				_known_lights.append(light)

static func _has(places: Array[Vector2], at: Vector2) -> bool:
	return places.any(func(other: Vector2) -> bool: return other.distance_to(at) < SAME)

func _next(night: HaulNight, at: Vector2) -> Vector2:
	if night.is_full():
		return BY_THE_BUOY
	var worth_it := seen.filter(func(place: Vector2) -> bool: return not _has(given_up, place))
	if not worth_it.is_empty():
		return _nearest(worth_it, at)
	for light in _known_lights:
		if light not in _visited and _beside.get(light, light).distance_to(at) < BEEN_THERE:
			_visited.append(light)
	var unvisited := _known_lights.filter(func(light: Vector2) -> bool: return light not in _visited)
	return BY_THE_BUOY if unvisited.is_empty() else _beside.get(_nearest(unvisited, at), _nearest(unvisited, at))

static func _nearest(places: Array, at: Vector2) -> Vector2:
	return places.reduce(func(best: Vector2, place: Vector2) -> Vector2: return place if place.distance_to(at) < best.distance_to(at) else best)

# A light stands on something, so it's looked at from the nearest water
func _way_to(places: HaulPlaces, from: Vector2, to: Vector2) -> PackedVector2Array:
	if not places.can_sail_to(to):
		var beside := _water_by(places, to)
		_beside[to] = beside
		return super(places, from, beside)
	return super(places, from, to)

static func _water_by(places: HaulPlaces, light: Vector2) -> Vector2:
	for away in range(1, ceili(NEAR_A_LIGHT / HaulPlaces.CELL)):
		for i in 16:
			var at := light + Vector2.from_angle(i * TAU / 16.0) * away * HaulPlaces.CELL
			if places.can_sail_to(at):
				return at
	return light

# Somebody who can't get it up lets it down and leaves it
func _work(night: HaulNight, delta: float) -> void:
	super(night, delta)
	if night.current.haul.seconds < GIVES_UP_LIFTING:
		return
	_press(false)
	_stick(0.0)
	if night.can_leave():
		if not _has(given_up, night.current.at):
			given_up.append(night.current.at)
		pad.tap("back")
