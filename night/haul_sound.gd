class_name HaulSound
extends RefCounted
# How a haul sounds: which cues play and when, and how loud and how high its loops are

const GROWLS: Array[String] = ["winch_growl_old", "winch_growl_rebuilt", "winch_growl_tram"]  # By how many you've bought
const CLICKS: Array[String] = ["winch_click_old", "winch_click_rebuilt", "winch_click_tram"]
const CLICK_EVERY := 0.8  # Metres lifted
const CLICKS_FROM := 0.2  # Metres a second
const TICK_EVERY := 0.115  # Seconds
const SINKS_LOUDEST := 4.0  # Metres a second
const DUCKED := 0.5  # How loud the winch is under a bump
const CRACKS: Dictionary[String, Array] = {  # Short to long
	"metal": ["crack_metal_1", "crack_metal_2", "crack_metal_3"],
	"wood": ["crack_wood_1", "crack_wood_2", "crack_wood_3"],
	"glass": ["crack_glass_1", "crack_glass_2", "crack_glass_3"],
}
const LONGER_FROM: Array[float] = [3.5, 6.5]  # Credits a bump took
const MADE_OF := {  # Anything else is metal
	"Rocking horse": "wood", "Double bass": "wood",
	"Drinks machine": "glass", "Sleep pod": "glass", "Advert screen": "glass", "Hologram koi": "glass", "Fortune machine": "glass",
}
const RISE_TAKES := 0.9  # Seconds of surface_rise, so it peaks as the load breaks the surface
const HEAVIER_FROM: Array[float] = [1400.0, 2400.0]  # Mass
const SURFACES: Array[String] = ["surface_light", "surface_mid", "surface_heavy"]
const STOWS: Array[String] = ["stow_light", "stow_mid", "stow_heavy"]
const TUNES := {  # By who lost it: the same tune on their own instrument
	"rui": "found_rui", "hex": "found_hex", "courier": "found_pell", "bo": "found_bo", "yuki": "found_yuki", "watcher": "found_ines",
}
const LIGHTS_UP := {
	"neon_moon": "found_moon", "neon_bath": "found_bath", "open_sign": "found_open", "neon_cat": "found_cat", "neon_peach": "found_peach", "neon_swallow": "found_swallow",
}
const CREAKS_FROM := 0.4  # Of the cable's load
const NEARLY_FREE := 0.9  # Seconds of pull left when the silt starts to tighten

var winch: int
var is_surfacing := false
var _climbed := 0.0  # Metres since the last click
var _ticks_in := 0.0
var _brake := SteerHaul.Brake.OFF
var _groaned: Array[SteerHaul.Storey] = []  # Floors it's groaned under since it was hooked

func _init(bought: int) -> void:
	winch = clampi(bought, 0, GROWLS.size() - 1)

# The cues due since the last step
func step(haul: SteerHaul, delta: float) -> Array[String]:
	var due: Array[String] = []
	if not haul.hooked or haul.stuck > 0.0:
		_climbed = 0.0
		_brake = SteerHaul.Brake.OFF
		is_surfacing = false
		return due
	_work_the_brake(haul.brake(), delta, due)
	var is_nearly_up := haul.speed > 0.0 and SteerHaul.DEEP - haul.lift <= haul.speed * RISE_TAKES
	if is_nearly_up and not is_surfacing:
		due.append("surface_rise")
	is_surfacing = is_nearly_up
	if haul.speed > CLICKS_FROM:
		_climbed += haul.speed * delta
		if _climbed >= CLICK_EVERY:
			_climbed -= CLICK_EVERY
			due.append(CLICKS[winch])
	return due

# Whether the cable groans now, as it comes up to a floor it'll never fit through hung like this
func groans(haul: SteerHaul, ahead: SteerHaul.Ahead) -> bool:
	if not haul.hooked:
		_groaned.clear()
	if ahead == null or not ahead.is_too_wide or haul.speed <= 0.0 or ahead.storey in _groaned:
		return false
	_groaned.append(ahead.storey)
	return true

func _work_the_brake(now: SteerHaul.Brake, delta: float, due: Array[String]) -> void:
	if now == SteerHaul.Brake.HOLDING:
		_ticks_in = 0.0 if _brake == SteerHaul.Brake.OFF else _ticks_in - delta
		if _ticks_in <= 0.0:
			_ticks_in += TICK_EVERY
			due.append("brake_tick")
	elif now == SteerHaul.Brake.OFF and _brake != SteerHaul.Brake.OFF:
		due.append("brake_catch" if _brake == SteerHaul.Brake.SLIPPING else "brake_catch_soft")
	_brake = now

# What something happening to it sounds like. The event is one SteerHaul.step gives back
static func answer(event: StringName, haul: SteerHaul) -> Array[String]:
	match event:
		&"hooked":
			return ["hook_bite"]
		&"free":
			return ["silt_free"]
		&"down":
			return ["set_down"]
		&"scraped":
			return ["scrape"]
		&"bumped":
			if haul.cost <= 0.0:
				return ["bump_soft", "bump_safe"]
			return ["bump", _crack(haul)]
		&"landed":
			return [SURFACES[_weight(haul.thing)]]
	return []

# Once you can see what it is
static func found(thing: SalvageThing) -> String:
	return LIGHTS_UP.get(thing.treasure, TUNES.get(Treasures.record(thing.treasure).get("owner", ""), "found_salvage"))

static func stowed(thing: SalvageThing) -> String:
	return STOWS[_weight(thing)]

static func _weight(thing: SalvageThing) -> int:
	return HEAVIER_FROM.filter(func(from: float) -> bool: return thing.mass >= from).size()

static func _crack(haul: SteerHaul) -> String:
	var credits := haul.cost * haul.thing.worth
	var size := LONGER_FROM.filter(func(from: float) -> bool: return credits >= from).size()
	return CRACKS[MADE_OF.get(haul.thing.name, "metal")][size]

# Each loop's loudness, 0 to 1, and its pitch
static func loops(haul: SteerHaul, bought: int) -> Dictionary[String, Vector2]:
	var heard: Dictionary[String, Vector2] = {}
	if not haul.hooked:
		return heard
	var ducked := DUCKED if haul.hurt > 0.5 else 1.0
	heard[GROWLS[bought]] = Vector2(haul.motor * ducked, 0.72 + 0.3 * haul.motor)
	heard["cable_strain"] = Vector2(clampf(inverse_lerp(CREAKS_FROM, 1.0, haul.tension), 0.0, 1.0) * ducked + haul.hurt * 0.3, 1.0 + 0.22 * haul.tension)
	if haul.stuck > 0.0:
		heard["silt_strain"] = Vector2(minf(haul.motor * 1.3, 1.0), 1.2 - 0.35 * minf(haul.stuck / NEARLY_FREE, 1.0))
	if haul.brake() == SteerHaul.Brake.SLIPPING and haul.speed < 0.0:
		heard["brake_whirr"] = Vector2(clampf(-haul.speed / SINKS_LOUDEST, 0.15, 1.0), 0.7 + 0.9 * minf(-haul.speed / SteerHaul.SINKS, 1.0))
	return heard
