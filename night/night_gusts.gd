class_name NightGusts
extends RefCounted
# Gusts that cross the water one at a time and shove her sideways. night_sea.glslinc draws the same patch she feels.

const BLOWS := {"downpour": 0.45, "storm": 1.0}  # How hard at most, by Calendar.WEATHERS
const EVERY := {"downpour": Vector2(24.0, 42.0), "storm": Vector2(14.0, 27.0)}  # Seconds from one to the next
const WEAKEST := 0.6  # Share of that a gust can be
const OFF_HER_BOW := Vector2(0.8, 1.2)  # Radians: far enough round to shove her, near enough ahead to be seen coming
const SPEED := 13.0  # Metres a second
const REACHES_HER := 7.0  # Seconds from when it's seen to when its middle is over her
const LONG := 44.0  # Metres, the way it's going...
const WIDE := 170.0  # ...and across
const EDGES := Vector3(9.0, 16.0, 45.0)  # Metres it takes to build at its front, and to die at its back and its sides
const LEE := Vector2(2.6, 1.3)  # Times the width of still water: where a gust dies round it, and where it's gone
const AHEAD := 30.0  # Metres its middle lies ahead of her, to put more of it in view
const DIES := 1.2  # Seconds, when it is spent or she stops to work, and as long to build

var rng := RandomNumberGenerator.new()
var middle := Vector2.ZERO
var way := Vector2.RIGHT
var strength := 0.0
var still: Array[Vector4] = []  # NightLook's own, so what looks calm is
var _weather := ""
var _next_in := INF
var _hardest := 0.0
var _left := 0.0  # Seconds before the one that's blowing is spent

func _init() -> void:
	rng.randomize()

func cast_off(weather: String) -> void:
	_weather = weather
	strength = 0.0
	_hardest = 0.0
	_left = 0.0
	_wait()

func step(at: Vector2, velocity: Vector2, may_blow: bool, delta: float) -> void:
	if _next_in == INF:
		return
	middle += way * SPEED * delta
	_left -= delta
	if not may_blow or _left <= 0.0:
		_hardest = 0.0
	strength = move_toward(strength, _hardest, delta / DIES)
	if not may_blow:
		return
	_next_in -= delta
	if _next_in <= 0.0:
		_blow(at, velocity)
		_wait()

# How hard it blows at p, 0 to 1, before any shelter
func felt(p: Vector2) -> float:
	if strength <= 0.0:
		return 0.0
	var off := p - middle
	var along := off.dot(way)
	var across := absf(off.dot(way.orthogonal()))
	var share := smoothstep(LONG * 0.5, LONG * 0.5 - EDGES.x, along) * smoothstep(-LONG * 0.5, -LONG * 0.5 + EDGES.y, along) * smoothstep(WIDE * 0.5, WIDE * 0.5 - EDGES.z, across)
	if share <= 0.0:
		return 0.0
	var calm := 0.0
	for sign_at in still:
		calm = maxf(calm, smoothstep(LEE.x, LEE.y, p.distance_to(Vector2(sign_at.x, sign_at.y)) / sign_at.z))
	return strength * share * (1.0 - calm)

func _blow(at: Vector2, velocity: Vector2) -> void:
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var astern := NightSea.WIND if velocity.is_zero_approx() else -velocity.normalized()
	way = astern.rotated(side * rng.randf_range(OFF_HER_BOW.x, OFF_HER_BOW.y))
	if way.dot(NightSea.WIND) < 0.0:
		way = way.slide(NightSea.WIND.normalized()).normalized()  # Never against the wind
	middle = at + (velocity - way * SPEED) * REACHES_HER
	middle += velocity.normalized().project(way.orthogonal()) * AHEAD
	_hardest = float(BLOWS[_weather]) * rng.randf_range(WEAKEST, 1.0)
	_left = REACHES_HER * 2.0 - DIES

func _wait() -> void:
	_next_in = rng.randf_range(EVERY[_weather].x, EVERY[_weather].y) if EVERY.has(_weather) else INF
