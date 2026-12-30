class_name NightTug
extends Barge
# The tug on NightSea: she rides the swell a little late, labours uphill, runs downhill and slides off a wave's side

const BOW_AT := 3.4
const SIDE_AT := 1.4
const SPRING := 64.0
const DAMPING := 11.0
const HARD_UP := 2.4  # Share of the throttle lost for each unit of slope
const RUNS_DOWN := 0.8
const HEADWIND := 0.22
const SLIDES := 2.2
const SHOVED := 2.4  # Metres a second a second, in the hardest gust
const HEELS := 0.04  # Radians, in the same

var sea: NightSea
var heave := 0.0
var pitch := 0.0  # Bow up is positive
var roll := 0.0
var _speeds := Vector3.ZERO

func _ready() -> void:
	super()
	wake.queue_free()
	var over_the_swell := NightWake.new()
	over_the_swell.name = "NightWake"
	over_the_swell.sea = sea
	wake = over_the_swell
	add_child(wake)

func at() -> Vector2:
	return Vector2(position.x, position.z)

func _blown() -> float:
	if sea.gusts.strength <= 0.0:
		return 0.0
	return sea.gusts.felt(at()) * NightSea.shelter(at(), sea.swell)

func _ahead() -> Vector2:
	return Vector2(forward().x, forward().z)

func drive(rudder: float, throttle: float, delta: float) -> void:
	var ahead := _ahead()
	var side := Vector2(-ahead.y, ahead.x)
	var uphill := (sea.height(at() + ahead * BOW_AT) - sea.height(at() - ahead * BOW_AT)) / (BOW_AT * 2.0)
	if throttle > 0.0:
		throttle *= 1.0 - (HARD_UP * maxf(uphill, 0.0) + RUNS_DOWN * minf(uphill, 0.0)) + HEADWIND * ahead.dot(NightSea.WIND) * sea.swell * NightSea.shelter(at(), sea.swell)
	if can_move:
		var tilt := (sea.height(at() + side * SIDE_AT) - sea.height(at() - side * SIDE_AT)) / (SIDE_AT * 2.0)
		velocity -= Vector3(side.x, 0, side.y) * SLIDES * tilt * delta
		var shove := side * side.dot(sea.gusts.way) * _blown() * SHOVED * delta
		velocity += Vector3(shove.x, 0, shove.y)
	super(rudder, throttle, delta)

func _process(delta: float) -> void:
	super(delta)
	_ride(delta)
	hull.position.y += heave
	hull.rotation.x += pitch
	hull.rotation.z += roll

func _ride(delta: float) -> void:
	var ahead := _ahead()
	var side := Vector2(-ahead.y, ahead.x)
	var bow := sea.height(at() + ahead * BOW_AT)
	var stern := sea.height(at() - ahead * BOW_AT)
	var port := sea.height(at() - side * SIDE_AT)
	var starboard := sea.height(at() + side * SIDE_AT)
	var wanted := Vector3((bow + stern + port + starboard) * 0.25, atan((bow - stern) / (BOW_AT * 2.0)), atan((starboard - port) / (SIDE_AT * 2.0)) - side.dot(sea.gusts.way) * _blown() * HEELS)
	var now := Vector3(heave, pitch, roll)
	for step in 2:
		_speeds += ((wanted - now) * SPRING - _speeds * DAMPING) * delta * 0.5
		now += _speeds * delta * 0.5
	heave = now.x
	pitch = now.y
	roll = now.z
