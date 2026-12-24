class_name TowHaul
extends FindsHaul
# The thing lies in a drowned room open on one side. Tow it out of the gap with the boat, then ease off and it comes up.

const CABLE := 7.0
const ROOM := 3.0  # Metres from the middle of the room to its walls
const CLEAR := 5.0
const GAP := 0.75  # Half the opening, in radians
const EASED_OFF := 1.6  # Metres a second
const WINDS_AT := 1.3
const DRAG := {true: 2.2, false: 1.1}

var boat := Vector2.ZERO  # From the middle of the room; the scene or a simulated player moves it
var boat_velocity := Vector2.ZERO
var at := Vector2.ZERO
var gap := 0.0  # Which way the room opens
var is_out := false
var is_caught := false
var _was_caught := false
var _has_pulled := false

static func title() -> String:
	return "Walk it out with the boat"

func uses_the_boat() -> bool:
	return true

func step(delta: float, _act: bool, _stick: Vector2) -> Array[String]:
	elapsed += delta
	var events: Array[String] = []
	var line := boat - at
	is_caught = false
	strain = 0.0
	if line.length() > CABLE:
		if not _has_pulled:
			_has_pulled = true
			decisions += 1  # Which way to pull
		var way := line.normalized()
		var next := boat - way * CABLE
		if not is_out:
			next = _kept_in(next)
		var short := (boat - next).length() - CABLE
		is_caught = short > 0.02
		at = next
		strain = clampf(0.35 + short, 0.0, 1.0)
		# The boat can stretch the cable a little and no more
		var pull := maxf(boat_velocity.dot(way), 0.0)
		boat_velocity -= way * pull * (1.0 - exp(-(9.0 if is_caught else float(DRAG[thing.big])) * delta))
		if short > 0.4:
			boat = at + way * (CABLE + 0.4)
	if is_caught and not _was_caught:
		decisions += 1  # Which way to pull instead
		events.append("caught")
	_was_caught = is_caught
	if not is_out and at.length() > CLEAR:
		is_out = true
		events.append("free")
	if is_out and boat_velocity.length() < EASED_OFF:
		depth -= WINDS_AT * delta
		if depth <= 0.0:
			landed = true
			events.append(LANDED)
	return events

func _kept_in(next: Vector2) -> Vector2:
	if next.length() <= ROOM or absf(angle_difference(next.angle(), gap)) < GAP:
		return next
	return next.normalized() * ROOM

func says() -> String:
	if is_out:
		return "Clear. Ease off and it comes up"
	return "Caught on the wall: pull another way" if is_caught else "Tow it out through the gap"
