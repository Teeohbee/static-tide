class_name TugSound
extends RefCounted
# How the tug sounds: speed and throttle to how loud each layer of the engine and the water is, and the engine's pitch

const SILENT_DB := -60.0
const BOUGHT: Array[String] = ["engine_rusty", "engine_diesel", "engine_electric"]  # By how many you've bought
# The pitch each layer was made for, slow to flat out, and how alike two neighbours are: 0 as strangers, 1 as twins
const ENGINES := {
	"engine_rusty": {"pitches": [0.5517, 1.0, 1.5172, 2.0], "alike": 0.0},
	"engine_diesel": {"pitches": [0.5625, 1.0, 1.5, 2.0], "alike": 0.0},
	"engine_electric": {"pitches": [0.6667, 1.0, 1.4975, 2.0], "alike": 0.76},
}
const COASTS := 0.25  # Share of her speed the engine turns at with the throttle shut
const REVS_EASE := 4.0
const WATER_EASE := 2.0
const WASH_CURVE := 0.7
const LAPS_LOST := 0.75

var revs := 0.0
var way := 0.0

# speed is a share of her fastest, and throttle -1 to 1
func step(speed: float, throttle: float, delta: float) -> void:
	way = lerpf(way, clampf(absf(speed), 0.0, 1.0), 1.0 - exp(-WATER_EASE * delta))
	revs = lerpf(revs, work(speed, throttle), 1.0 - exp(-REVS_EASE * delta))

static func engine_at(level: int) -> String:
	return BOUGHT[clampi(level, 0, BOUGHT.size() - 1)]

static func work(speed: float, throttle: float) -> float:
	var fast := clampf(absf(speed), 0.0, 1.0)
	return clampf(absf(throttle), fast * COASTS, fast)

static func pitch(cue: String, how_hard: float) -> float:
	var pitches: Array = ENGINES[cue].pitches
	var at := clampf(how_hard, 0.0, 1.0) * (pitches.size() - 1)
	var below := mini(int(at), pitches.size() - 2)
	return pitches[below] * pow(pitches[below + 1] / pitches[below], at - below)

static func engine_layers(cue: String, how_hard: float) -> Array[float]:
	var count: int = ENGINES[cue].pitches.size()
	var at := clampf(how_hard, 0.0, 1.0) * (count - 1)
	var layers: Array[float] = []
	for i in count:
		var near := maxf(1.0 - absf(at - i), 0.0)
		var other := 1.0 - near
		layers.append(_db(near / sqrt(near * near + other * other + 2.0 * ENGINES[cue].alike * near * other)))
	return layers

# The wash along her side, then the laps when she's still
static func water_layers(speed: float) -> Array[float]:
	var fast := clampf(absf(speed), 0.0, 1.0)
	return [_db(pow(fast, WASH_CURVE)), _db(1.0 - LAPS_LOST * fast)]

static func _db(share: float) -> float:
	return maxf(linear_to_db(share), SILENT_DB) if share > 0.0 else SILENT_DB
