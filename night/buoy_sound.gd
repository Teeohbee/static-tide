class_name BuoySound
extends RefCounted
# The buoy's bell: a stroke with each flash, from where the buoy is, and a second when A will take you home

const HEARD_FROM := 250.0
const LOUD_DB := Vector2(2.0, -9.0)  # Beside it and as far as it's heard, which has to carry over the engine
const OUTWARD_DB := -9.0  # Until you've turned for home
const SIDE := 0.85  # How far over it can come from
const ALL_ROUND := 30.0  # Metres. Any closer and it comes from less to the side
const DULLED := Vector2(3600.0, 700.0)  # Hz it's dulled above, beside it and as far as it's heard
const SECOND_AFTER := 0.28  # Seconds
const SECOND_DB := -2.0

var _was_flashing := true
var _second_in := INF

# How loud a stroke due now is beside the bell itself, or -INF for none
func step(is_flashing: bool, is_by_home: bool, delta: float) -> float:
	var starts := is_flashing and not _was_flashing
	_was_flashing = is_flashing
	_second_in -= delta
	if starts:
		_second_in = SECOND_AFTER if is_by_home else INF
		return 0.0
	if _second_in > 0.0:
		return -INF
	_second_in = INF
	return SECOND_DB

static func loud_db(metres: float, is_homeward: bool) -> float:
	if metres > HEARD_FROM:
		return Audio.SILENT_DB
	return lerpf(LOUD_DB.x, LOUD_DB.y, metres / HEARD_FROM) + (0.0 if is_homeward else OUTWARD_DB)

static func dulled_above(metres: float) -> float:
	return lerpf(DULLED.x, DULLED.y, clampf(metres / HEARD_FROM, 0.0, 1.0))

# to is where it is from the listener, and right is the listener's right
static func side(to: Vector2, right: Vector2) -> float:
	return to.normalized().dot(right.normalized()) * SIDE * clampf(to.length() / ALL_ROUND, 0.2, 1.0)
