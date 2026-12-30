class_name SteerHaul
extends RefCounted
# Lifting one thing: hold to lift, steer it up through the gaps. Bumps cost value, never the thing. Heights are off the bed.

const DEEP := 40.0
const REACH := 1.5  # How fast the hook moves before it's lifting
const STROP := 0.4
const TOP_SPEED := 5.13
const QUICKENS := 1.21  # How much faster light things come up
const ACROSS := 2.43
const LAG := 0.24
const SWINGS := 0.7
const CALMS := 3.04
const KNOCK := 3.4  # How fast a bump sends it back down
const SINKS := 8.0
const HOLDS_FOR := 0.8  # Seconds the brake holds once you let go, before it slips
const WALL := 3.7
const WORST := 0.2  # The least of its value a thing can keep
const BUMP_COSTS := 0.16
const SCRAPE_COSTS := 0.04
const TOUCHES := 0.04
const SCRAPES := 0.3  # Any deeper is a bump
const BUMP_SAFE := 1.05
const SCRAPE_SAFE := 0.35
const GAPS: Array[float] = [3.2, 3.9, 3.5, 4.3]
const FIRST := 6.4
const APART := 8.4
const THICK := 0.8
const NEAREST := 0.9  # From one gap's middle to the next
const FURTHEST := 2.23
const WARNS_FROM := 4.0  # Metres under a floor
const SWING_COUNTS := 1.0  # Metres under it. Further down it's judged as it'll hang, not as it swings
const STAYS_FOR := 0.3  # Seconds of drift it has room for, to be steady

enum Brake { OFF, HOLDING, SLIPPING }

# A floor of the building with a way through it
class Storey:
	var bottom := 0.0
	var top := 0.0
	var left := 0.0
	var right := 0.0

# How it'll meet the next floor up
class Ahead:
	var storey: Storey
	var below := 0.0  # Metres to go
	var off := 0.0  # Metres of it that would catch
	var side := 0.0  # Which end catches: -1 its left, 1 its right
	var is_too_wide := false
	var is_lined_up := false
	var is_steady := false  # And will stay so, however it's drifting

var thing: SalvageThing
var storeys: Array[Storey] = []
var hook := 0.0
var hooked := false
var lift := 0.0
var speed := 0.0
var across := 0.0
var across_speed := 0.0
var tilt := 0.0
var swing := 0.0
var motor := 0.0
var tension := 0.0
var condition := 1.0
var cost := 0.0  # How much of its value the last bump or scrape took
var hurt := 0.0  # 1 just after a bump, then fading
var stuck := 0.0
var too_wide := false  # It bumped because it hangs wider than the gap
var seconds := 0.0
var landed := false
var _swing_speed := 0.0
var _lean := 0.0
var _lean_speed := 0.0
var _rested := 0.0
var _safe := 0.0
var _heavy: float
var _drag: float
var _quick: float
var _winds_up: float
var _top_speed: float
var _knocks: float

func _init(what: SalvageThing, rng: RandomNumberGenerator, lifts := 1.0, knocks := 1.0) -> void:
	thing = what
	_top_speed = TOP_SPEED * lifts
	_knocks = knocks
	hook = thing.left + 0.1
	_heavy = minf(1.0, 0.45 + thing.mass / 5200.0)
	_drag = maxf(0.15, (thing.density - 0.2) / 0.3)
	_quick = 1.0 + (0.5 - thing.density) * QUICKENS
	_winds_up = 0.4 * (0.4 + 1.2 * thing.density)
	var was := 0.0
	for i in GAPS.size():
		var reach := WALL + 0.3 - GAPS[i] * 0.5
		var middle := rng.randf_range(-reach, reach)
		while absf(middle - was) < NEAREST or absf(middle - was) > FURTHEST:
			middle = rng.randf_range(-reach, reach)
		was = middle
		var storey := Storey.new()
		storey.bottom = FIRST + i * APART
		storey.top = storey.bottom + THICK
		storey.left = middle - GAPS[i] * 0.5
		storey.right = middle + GAPS[i] * 0.5
		storeys.append(storey)

# The way it wants to hang from where it's hooked
func hangs_at() -> float:
	var down := _to_balance()
	return atan2(down.x, down.y)

# From the hook to the balance point, across and down
func _to_balance() -> Vector2:
	return Vector2(thing.balance.x - hook, STROP + thing.top_at(hook) - thing.balance.y)

func within_reach(x: float) -> float:
	return clampf(x, thing.left + 0.05, thing.right - 0.05)

# Its outline where it hangs now, as across and height off the bed
func outline() -> PackedVector2Array:
	return _outline_at(tilt)

func _outline_at(angle: float) -> PackedVector2Array:
	var c := cos(angle)
	var s := sin(angle)
	var top := thing.top_at(hook) + STROP
	var out := PackedVector2Array()
	for point in thing.edge:
		var x := point.x - hook
		var y := top - point.y
		out.append(Vector2(across + x * c - y * s, lift + top - x * s - y * c))
	return out

static func bounds(points: PackedVector2Array) -> Rect2:
	var out := Rect2(points[0], Vector2.ZERO)
	for point in points:
		out = out.expand(point)
	return out

# The winch's brake, on whenever the motor isn't asked to lift
func brake() -> Brake:
	if not hooked or stuck > 0.0 or _rested <= 0.0:
		return Brake.OFF
	return Brake.HOLDING if _rested < HOLDS_FOR else Brake.SLIPPING

# The next floor, once it's close, or null. Asking changes nothing
func ahead() -> Ahead:
	if not hooked or stuck > 0.0:
		return null
	var now := bounds(outline())
	for storey in storeys:
		var below := storey.bottom - now.end.y
		if below > WARNS_FROM:
			return null
		if below > 0.0:
			return _meets(storey, below, now)
	return null

func _meets(storey: Storey, below: float, now: Rect2) -> Ahead:
	var settled := bounds(_outline_at(hangs_at()))
	var box := now if below < SWING_COUNTS else settled
	var left := storey.left - box.position.x
	var right := box.end.x - storey.right
	var it := Ahead.new()
	it.storey = storey
	it.below = below
	it.off = maxf(left, right)
	it.side = -1.0 if left > right else 1.0
	it.is_too_wide = _is_too_wide(settled, storey)
	it.is_lined_up = it.off <= TOUCHES
	it.is_steady = it.off + absf(across_speed) * STAYS_FOR <= TOUCHES
	return it

static func _is_too_wide(box: Rect2, storey: Storey) -> bool:
	return box.size.x > storey.right - storey.left - 0.1

# What happened, if anything: hooked, free, bumped, scraped, down or landed
func step(delta: float, hold: bool, move: float) -> StringName:
	seconds += delta
	hurt = maxf(0.0, hurt - delta * 2.0)
	if not hooked:
		return _look_for_a_hold(delta, hold, move)
	motor += ((1.0 if hold else 0.0) - motor) * (1.0 - exp(-delta / (_winds_up if hold else 0.12)))
	_rested = 0.0 if hold else _rested + delta
	if stuck > 0.0:
		return _pull_free(delta, hold)
	_rise(delta, hold)
	_sway(delta, clampf(move, -1.0, 1.0))
	if lift <= 0.0:
		return _let_go()
	if lift >= DEEP:
		landed = true
		return &"landed"
	return _touch() if speed > 0.0 and _safe <= 0.0 else &""

func _look_for_a_hold(delta: float, hold: bool, move: float) -> StringName:
	tilt *= exp(-8.0 * delta)
	tension *= exp(-6.0 * delta)
	hook = within_reach(hook + move * REACH * delta)
	if not hold:
		return &""
	hooked = true
	too_wide = false
	across = hook
	_rested = 0.0
	_safe = 0.0
	stuck = 0.2 + thing.buried * 1.5
	return &"hooked"

# The tilt and tension are left to ease away
func _let_go() -> StringName:
	hooked = false
	lift = 0.0
	speed = 0.0
	motor = 0.0
	swing = 0.0
	across_speed = 0.0
	_swing_speed = 0.0
	_lean = 0.0
	_lean_speed = 0.0
	return &"down"

func _pull_free(delta: float, hold: bool) -> StringName:
	tension += (motor * 1.2 - tension) * minf(1.0, delta * 8.0)
	if not hold and motor < 0.05:
		return _let_go()
	if motor > 0.5:
		stuck -= delta
	if stuck > 0.0:
		return &""
	stuck = 0.0
	speed = 1.0 + thing.buried * 4.0
	return &"free"

func _rise(delta: float, hold: bool) -> void:
	var sinks := 0.0 if hold else minf(SINKS, 0.3 + maxf(0.0, _rested - HOLDS_FOR) * 1.6) * (0.6 + 0.4 * _drag)
	_safe = maxf(0.0, _safe - delta)
	var knocked := _safe > 0.5
	var wanted := -KNOCK if knocked else motor * _top_speed * _quick - sinks
	speed += (wanted - speed) * (1.0 - exp(-delta / (0.06 if knocked else 0.18 + 0.12 * _drag)))
	tension += (0.3 * _heavy + 0.5 * motor - tension) * minf(1.0, delta * 10.0)
	lift += speed * delta

# The line moves across, and the load follows late
func _sway(delta: float, move: float) -> void:
	var was := across_speed
	var wanted := move * ACROSS * minf(1.0, lift / 1.5)
	across_speed += (wanted - across_speed) * (1.0 - exp(-delta / (LAG * (0.7 + 0.5 * _drag))))
	across += across_speed * delta
	if absf(across) > WALL:
		across = signf(across) * WALL
		across_speed = 0.0
	var arm := maxf(0.8, _to_balance().length())
	_swing_speed += (-(9.0 / arm) * swing - CALMS * _swing_speed + SWINGS * (across_speed - was) / delta / arm) * delta
	swing += _swing_speed * delta
	var free := minf(1.0, lift / 2.2)
	_lean_speed += ((hangs_at() * free - _lean) * 30.0 - _lean_speed * 8.0) * delta
	_lean += _lean_speed * delta
	tilt = _lean + swing * free

func _touch() -> StringName:
	var points := outline()
	for storey in storeys:
		if storey.bottom > lift + 5.0 or storey.top < lift - 5.0:
			continue
		var deep := 0.0
		var side := 0.0
		for point in points:
			if point.y <= storey.bottom or point.y >= storey.top:
				continue
			var inside := maxf(storey.left - point.x, point.x - storey.right)
			if inside > deep:
				deep = inside
				side = 1.0 if storey.left - point.x > point.x - storey.right else -1.0
		if deep > TOUCHES:
			return _hit(storey, points, deep, side)
	return &""

func _hit(storey: Storey, points: PackedVector2Array, deep: float, side: float) -> StringName:
	var scraped := deep < SCRAPES
	var was := condition
	if thing.treasure == "":
		condition = maxf(WORST, condition - (SCRAPE_COSTS if scraped else BUMP_COSTS) * (1.5 - thing.density) * _knocks)
	cost = was - condition
	across_speed = side * (1.1 if scraped else 1.6)
	_swing_speed += side * 0.6
	hurt = 0.5 if scraped else 1.0
	if scraped:
		_safe = SCRAPE_SAFE
		across += side * deep * 0.6
		return &"scraped"
	_safe = BUMP_SAFE
	too_wide = _is_too_wide(bounds(points), storey)
	return &"bumped"
