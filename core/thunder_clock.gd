class_name ThunderClock
extends RefCounted
# A storm's lightning: the first strike soon after it starts, then one every half minute or so, each somewhere
# between a few streets and a few kilometres off. Its thunder arrives as late as the distance makes it.

const SPEED_OF_SOUND := 343.0
const FIRST_STRIKE := Vector2(5.0, 30.0)
const GAP := Vector2(20.0, 55.0)
const DISTANCE := Vector2(300.0, 3000.0)  # Metres; the farthest is heard 8.7 s after its flash

var rng := RandomNumberGenerator.new()
var _until_strike := -1.0
var _rumbles: Array = []  # [seconds until heard, distance, closeness]

func _init(rng_seed := 0) -> void:
	rng.seed = rng_seed

# Moves the storm on; returns what happened, oldest first: {kind: "flash" or "thunder", distance, closeness}
func advance(delta: float, storming: bool) -> Array:
	var events := []
	if storming:
		if _until_strike < 0.0:
			_until_strike = rng.randf_range(FIRST_STRIKE.x, FIRST_STRIKE.y)
		_until_strike -= delta
		if _until_strike <= 0.0:
			var distance := rng.randf_range(DISTANCE.x, DISTANCE.y)
			var closeness := 1.0 - inverse_lerp(DISTANCE.x, DISTANCE.y, distance)
			events.append({"kind": "flash", "distance": distance, "closeness": closeness})
			_rumbles.append([distance / SPEED_OF_SOUND, distance, closeness])
			_until_strike = rng.randf_range(GAP.x, GAP.y)
	else:
		_until_strike = -1.0
	for rumble: Array in _rumbles:
		rumble[0] -= delta
	while not _rumbles.is_empty() and _rumbles[0][0] <= 0.0:
		var rumble: Array = _rumbles.pop_front()
		events.append({"kind": "thunder", "distance": rumble[1], "closeness": rumble[2]})
	return events

func clear() -> void:
	_rumbles.clear()
	_until_strike = -1.0
