class_name FindsHaul
extends RefCounted
# One way of bringing a thing up: rules only. A failed haul sinks back and can be tried again at once.

const LANDED := "landed"
const SANK := "sank"
const FULL_DEPTH := 4.0

var thing: Dictionary  # half: metres from the middle to an end; weight_at: where along it the weight sits
var depth := FULL_DEPTH
var tilt := 0.0  # Radians, heavy end down
var strain := 0.0  # 0 to 1
var elapsed := 0.0
var landed := false
var sinkings := 0
var decisions := 0  # Times the player had to choose something, not only react

func _init(what: Dictionary) -> void:
	thing = what

static func title() -> String:
	return ""

# stick: x along the thing, y across it. Returns what happened: hooked, tell, hit, tips, sank, free, landed
func step(_delta: float, _act: bool, _stick: Vector2) -> Array[String]:
	return []

func says() -> String:
	return ""

func uses_the_boat() -> bool:
	return false

# A made-up thing, with its weight off the middle more often than not
static func made_up(rng: RandomNumberGenerator, big: bool) -> Dictionary:
	var half := rng.randf_range(1.5, 2.1) if big else rng.randf_range(0.8, 1.1)
	var off := rng.randf_range(0.4, 0.75) if rng.randf() < 0.8 else rng.randf_range(0.0, 0.15)
	return {"half": half, "weight_at": half * off * (1.0 if rng.randf() < 0.5 else -1.0), "big": big}
