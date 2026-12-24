class_name NightBarge
extends Barge
# The tug on NightSea: she rides the swell a little late, labours uphill, runs downhill and is set sideways by the wind

signal slammed(force: float)  # The bow dug into a wave, 0 to 1

const BOW_AT := 3.4
const SIDE_AT := 1.4
const SPRING := 64.0
const DAMPING := 11.0
const HARD_UP := 2.4  # Share of the throttle lost for each unit of slope
const RUNS_DOWN := 0.8
const HEADWIND := 0.22
const SET := 2.1  # Metres a second a second sideways in the worst gust...
const STEADY_SET := 0.35  # ...and the share of it that never lets up
const SLIDES := 2.2  # Down a wave's side
const DIGS_IN := 0.14  # Metres of green water over the bow's line that make a slam
const SLAM_GAP := 1.1  # Seconds
const LOSES := 0.22  # Share of her way a hard slam takes

var sea: NightSea
var weather: NightWeather
var heave := 0.0
var pitch := 0.0  # Bow up is positive
var roll := 0.0
var uphill := 0.0  # The slope she's climbing
var set_by := 0.0  # How hard the wind shoves her now
var _speeds := Vector3.ZERO
var _since_slam := 9.0
var _bow_was := 0.0

func _ready() -> void:
	super()
	wake.queue_free()
	var over_the_swell := NightWake.new()
	over_the_swell.name = "NightWake"
	over_the_swell.sea = sea
	over_the_swell.weather = weather
	wake = over_the_swell
	add_child(wake)
	slammed.connect(_on_slammed)

func _on_slammed(force: float) -> void:
	if weather.has("strain"):
		velocity *= 1.0 - LOSES * force
	if weather.has("spray"):
		(wake as NightWake).throw_water(force)

func drive(rudder: float, throttle: float, delta: float) -> void:
	var at := Vector2(position.x, position.z)
	var ahead := Vector2(forward().x, forward().z)
	var side := Vector2(-ahead.y, ahead.x)
	uphill = (sea.height(at + ahead * BOW_AT) - sea.height(at - ahead * BOW_AT)) / (BOW_AT * 2.0)
	if throttle > 0.0 and weather.has("strain"):
		throttle *= 1.0 - (HARD_UP * maxf(uphill, 0.0) + RUNS_DOWN * minf(uphill, 0.0)) + HEADWIND * ahead.dot(NightSea.WIND) * sea.swell * NightSea.shelter(at)
	if weather.has("push") and can_move:
		var gust := sea.gust(at)
		set_by = SET * lerpf(STEADY_SET * sea.gusts, 1.0, gust) * NightSea.shelter(at)
		var tilt := (sea.height(at + side * SIDE_AT) - sea.height(at - side * SIDE_AT)) / (SIDE_AT * 2.0)
		var shove := side * (set_by * side.dot(NightSea.WIND) - SLIDES * tilt)
		velocity += Vector3(shove.x, 0, shove.y) * delta
	super(rudder, throttle, delta)

func _process(delta: float) -> void:
	super(delta)
	_ride(delta)
	hull.position.y += heave
	hull.rotation.x += pitch
	hull.rotation.z += roll

func _ride(delta: float) -> void:
	_since_slam += delta
	if not weather.has("motion"):
		heave = 0.0
		pitch = 0.0
		roll = 0.0
		return
	var at := Vector2(position.x, position.z)
	var ahead := Vector2(forward().x, forward().z)
	var side := Vector2(-ahead.y, ahead.x)
	var bow := sea.height(at + ahead * BOW_AT)
	var stern := sea.height(at - ahead * BOW_AT)
	var port := sea.height(at - side * SIDE_AT)
	var starboard := sea.height(at + side * SIDE_AT)
	var wanted := Vector3((bow + stern + port + starboard) * 0.25, atan((bow - stern) / (BOW_AT * 2.0)), atan((starboard - port) / (SIDE_AT * 2.0)))
	var now := Vector3(heave, pitch, roll)
	for step in 2:
		_speeds += ((wanted - now) * SPRING - _speeds * DAMPING) * delta * 0.5
		now += _speeds * delta * 0.5
	heave = now.x
	pitch = now.y
	roll = now.z
	var dug := bow - (heave + sin(pitch) * BOW_AT)
	var closing := velocity.dot(forward()) / max_speed
	if dug > DIGS_IN and dug > _bow_was and closing > 0.35 and _since_slam > SLAM_GAP:
		_since_slam = 0.0
		slammed.emit(clampf(inverse_lerp(DIGS_IN * 0.6, DIGS_IN * 2.2, dug) * closing, 0.2, 1.0))
	_bow_was = dug

# Metres the hull stands clear of the water along its length: what the picture should show as nothing
func off_the_water(along: float) -> float:
	var at := Vector2(position.x + forward().x * along, position.z + forward().z * along)
	return hull.position.y + sin(hull.rotation.x) * along - sea.height(at)
