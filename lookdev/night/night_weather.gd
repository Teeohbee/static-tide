class_name NightWeather
extends RefCounted
# The weathers to compare, how each closes in with distance from home, and a switch for each idea

const NAMES: Array[String] = ["calm", "swell", "rain", "fog", "storm"]
const LOOKS := {"calm": "sunset", "swell": "sunset", "rain": "downpour", "fog": "fog", "storm": "storm"}
const SEA := {"calm": Vector2(0.0, 0.0), "swell": Vector2(0.24, 0.0), "rain": Vector2(0.30, 0.25), "fog": Vector2(0.10, 0.0), "storm": Vector2(1.0, 1.0)}  # Swell, gusts
const AT_HOME := {"calm": 0.0, "swell": 0.0, "rain": 0.55, "fog": 0.35, "storm": 0.0}  # How much of it has reached home
const CLOSES_IN := Vector2(50.0, 260.0)  # Metres from home
const CHANGES_IN := 4.0  # Seconds
const IDEAS: Array[String] = ["waves", "motion", "camera", "push", "strain", "foam", "gusts", "spray", "wake", "front", "lightning", "lens", "glow", "wind", "sound", "rumble"]

var name := "calm"
var off := {}  # Idea -> true while switched off
var closeness := 0.0  # 0 at home in clear air, 1 in the thick of it
var sky := WeatherLook.sky("sunset")
var rain := 0.0
var mist := 0.0
var clear_air: float = WeatherLook.LOOKS.sunset.fog
var slant := 0.0
var streak_length := 0.3
var bob := 0.85
var swell := 0.0
var gusts := 0.0
var front := 0.0  # Whether a storm front stands in the sky

func has(idea: String) -> bool:
	return not off.has(idea)

func turn_to(wanted: String) -> void:
	name = wanted
	Ambience.set_weather(LOOKS[wanted])

func next() -> void:
	turn_to(NAMES[(NAMES.find(name) + 1) % NAMES.size()])

# from_home: metres. at_once skips the change.
func advance(from_home: float, delta: float, at_once := false) -> void:
	var look: Dictionary = WeatherLook.LOOKS[LOOKS[name]]
	var share := 1.0 if at_once else 1.0 - exp(-delta * 3.0 / CHANGES_IN)
	closeness = lerpf(closeness, 0.0 if name == "calm" else lerpf(AT_HOME[name], 1.0, smoothstep(CLOSES_IN.x, CLOSES_IN.y, from_home)), share)
	var here := closeness if name != "calm" else 0.0
	var calm: Dictionary = WeatherLook.LOOKS.sunset
	rain = lerpf(rain, Calendar.RAIN[LOOKS[name]] * here, share)
	mist = lerpf(mist, maxf(float(look.fog) - 1.0, 0.0) * Ward.MIST * here, share)
	clear_air = lerpf(clear_air, lerpf(calm.fog, minf(look.fog, 1.0), here), share)
	slant = lerpf(slant, WeatherLook.slant(look.wind) * here, share)
	streak_length = lerpf(streak_length, look.streak_length, share)
	bob = lerpf(bob, lerpf(calm.bob, look.bob, here), share)
	swell = lerpf(swell, SEA[name].x, share)
	gusts = lerpf(gusts, SEA[name].y * here if has("gusts") else 0.0, share)
	sky = mixed(sky, mixed(WeatherLook.sky("sunset"), WeatherLook.sky(LOOKS[name]), here), share)
	front = lerpf(front, 1.0 if name == "storm" and has("front") else 0.0, share)
	Ambience.rain = rain

static func mixed(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var out := {}
	for key: String in a:
		out[key] = (a[key] as Color).lerp(b[key], share) if a[key] is Color else lerpf(a[key], b[key], share)
	return out

# How much home's lights hang in the air, 0 to 1
func murk() -> float:
	return 0.0 if name == "calm" else closeness
