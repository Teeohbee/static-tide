class_name HaulSound
extends RefCounted
# How a haul sounds: which cues play and when, and how loud and how high its loops are

const GROWLS: Array[String] = ["winch_growl_old", "winch_growl_rebuilt", "winch_growl_tram"]  # By how many you've bought
const CLICKS: Array[String] = ["winch_click_old", "winch_click_rebuilt", "winch_click_tram"]
const CLICK_EVERY := 0.8  # Metres lifted
const CLICKS_FROM := 0.2  # Metres a second
const CREAKS_FROM := 0.4  # Of the cable's load
const NEARLY_FREE := 0.9  # Seconds of pull left when the silt starts to tighten

var winch: int
var _climbed := 0.0  # Metres since the last click

func _init(bought: int) -> void:
	winch = clampi(bought, 0, GROWLS.size() - 1)

# The cues due since the last step
func step(haul: SteerHaul, delta: float) -> Array[String]:
	var due: Array[String] = []
	if not haul.hooked or haul.stuck > 0.0:
		_climbed = 0.0
		return due
	if haul.speed > CLICKS_FROM:
		_climbed += haul.speed * delta
		if _climbed >= CLICK_EVERY:
			_climbed -= CLICK_EVERY
			due.append(CLICKS[winch])
	return due

# Each loop's loudness, 0 to 1, and its pitch
static func loops(haul: SteerHaul, bought: int) -> Dictionary[String, Vector2]:
	var heard: Dictionary[String, Vector2] = {}
	if not haul.hooked:
		return heard
	heard[GROWLS[bought]] = Vector2(haul.motor, 0.72 + 0.3 * haul.motor)
	heard["cable_strain"] = Vector2(clampf(inverse_lerp(CREAKS_FROM, 1.0, haul.tension), 0.0, 1.0) + haul.hurt * 0.3, 1.0 + 0.22 * haul.tension)
	if haul.stuck > 0.0:
		heard["silt_strain"] = Vector2(minf(haul.motor * 1.3, 1.0), 1.2 - 0.35 * minf(haul.stuck / NEARLY_FREE, 1.0))
	return heard
