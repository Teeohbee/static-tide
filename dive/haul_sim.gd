class_name HaulSim
extends RefCounted
# One haul up the line during a dive: the rules only, with no nodes, so tests can play a haul headless.
#
# Ported from Deadcast's HaulSim.gd, itself a line-for-line port of the HTML prototype's haul-sim.js
# (~/Projects/planning/deadcast/haul-sim.js), which stays the tuning source. tests/fast/test_haul_sim.gd checks
# this port against golden runs made by that JS, so change the JS first, regenerate the fixture, then mirror it
# here. The arithmetic below keeps the JS's order of operations on purpose: that is what makes parity exact.
#
# One button: hold to haul the record up, let go on the amber warning. Load builds while hauling and drains
# when you let go. A hit that lands while you haul jumps the load (capped below 100, so a hit alone never
# snaps). Hauling on in the red zone for longer than the difficulty's grace snaps the line.
#
# Every tuning number lives in data/haul_dials.json: the base rates, the three difficulties, and the dial
# profiles (weight, slip, tempo, erratic) a record can be hauled with.

const DIALS_PATH := "res://data/haul_dials.json"

const READY := "ready"
const LIVE := "live"
const DONE := "done"

const CLEAN := "clean"
const MESSY := "messy"
const SNAP := "snap"

static var _dials_file: Dictionary = {}


## Park-Miller minimal standard generator, the same one the prototype uses, so seeded hauls match it exactly.
class ParkMiller extends RefCounted:
	var state: int

	func _init(seed_value: int) -> void:
		state = seed_value

	func next() -> float:
		state = (state * 16807) % 2147483647
		return float(state) / 2147483647.0


# Tuning, copied out of the dials file once per haul so step() doesn't look things up every frame
var start_depth: float
var max_depth: float
var haul_speed: float
var drain_rate: float
var slip_speed: float
var hit_load_cap: float
var interval: float
var first_gap_minimum: float
var hauling_window: float
var erratic_gap_minimum: float
var erratic_gap_spread: float
var red_zone: float
var strain_recovery: float

var random: ParkMiller  # null means the engine's randf()
var dials: Dictionary  # weight, slip, tempo: float multipliers; erratic: bool
var difficulty: String
var tell: float  # seconds of amber warning before a hit
var hit_size: float  # load % a hit adds while hauling
var rise: float  # load %/s while hauling, before weight
var grace: float  # seconds you can haul on in the red before the line snaps

var phase := READY
var outcome := ""
var elapsed := 0.0  # seconds since the haul started
var depth := 0.0  # feet below the barge
var line_load := 0.0  # %
var peak_load := 0.0
var strain := 0.0  # seconds spent hauling in the red, recovering when you let go
var next_hit := 0.0
var warned := false  # the amber warning for next_hit has shown
var hits := 0
var absorbed := 0


func _init(haul_dials: Dictionary, difficulty_name: String, seeded_random: ParkMiller = null) -> void:
	var base: Dictionary = dials_file().base
	var difficulty_scale: Dictionary = dials_file().difficulty[difficulty_name]
	start_depth = base.start_depth
	max_depth = start_depth * base.max_depth_factor
	haul_speed = base.haul_speed
	drain_rate = base.drain_rate
	slip_speed = base.slip_speed
	hit_load_cap = base.hit_load_cap
	interval = base.interval
	first_gap_minimum = base.first_gap_minimum
	hauling_window = base.hauling_window
	erratic_gap_minimum = base.erratic_gap_minimum
	erratic_gap_spread = base.erratic_gap_spread
	red_zone = base.red_zone
	strain_recovery = base.strain_recovery

	random = seeded_random
	dials = haul_dials.duplicate()
	difficulty = difficulty_name
	tell = base.tell * difficulty_scale.tell
	hit_size = base.hit_size * difficulty_scale.hit_size
	rise = base.rise_rate * difficulty_scale.rise
	grace = difficulty_scale.grace
	depth = start_depth


static func dials_file() -> Dictionary:
	if _dials_file.is_empty():
		_dials_file = JSON.parse_string(FileAccess.get_file_as_string(DIALS_PATH))
	return _dials_file


static func profile_names() -> Array:
	return dials_file().profiles.keys()


## The four dials of one profile in the dials file. A copy, so a haul can't change the shared data.
static func profile(profile_name: String) -> Dictionary:
	var stored: Dictionary = dials_file().profiles[profile_name]
	return {
		"weight": float(stored.weight),
		"slip": float(stored.slip),
		"tempo": float(stored.tempo),
		"erratic": bool(stored.erratic),
	}


static func difficulty_names() -> Array:
	return dials_file().difficulty.keys()


func hints() -> bool:
	return dials_file().difficulty[difficulty].hints


func next_random() -> float:
	if random != null:
		return random.next()
	return randf()


# Seconds until the next hit. Erratic records vary the gap; every gap leaves a hauling window after the warning.
func gap_until_next_hit(first: bool) -> float:
	var gap: float = interval / dials.tempo
	if dials.erratic:
		gap *= erratic_gap_minimum + next_random() * erratic_gap_spread
	if first:
		gap = maxf(gap, first_gap_minimum)
	return maxf(gap, tell + hauling_window)


## Advances the haul by delta seconds with the haul button held or not. Returns the events that happened,
## in order: start, tell, hit, absorbed, red, snap, land.
func step(delta: float, hauling: bool) -> Array[String]:
	var events: Array[String] = []
	if phase == READY:
		if not hauling:
			return events
		phase = LIVE
		next_hit = gap_until_next_hit(true)
		events.append("start")
	if phase != LIVE:
		return events

	elapsed += delta
	if hauling:
		line_load += rise * dials.weight * delta
		depth -= haul_speed * delta
	else:
		line_load -= drain_rate * delta
		depth += slip_speed * dials.slip * delta

	if not warned and elapsed >= next_hit - tell:
		warned = true
		events.append("tell")
	if elapsed >= next_hit:
		if hauling:
			line_load = minf(hit_load_cap, line_load + hit_size)
			hits += 1
			events.append("hit")
		else:
			absorbed += 1
			events.append("absorbed")
		next_hit = elapsed + gap_until_next_hit(false)
		warned = false
	line_load = maxf(0.0, minf(100.0, line_load))

	# In the red: keep hauling and the line strains; let go and it recovers twice as fast
	if line_load >= red_zone and hauling:
		if strain == 0.0:
			events.append("red")
		strain += delta
	else:
		strain = maxf(0.0, strain - delta * strain_recovery)
	depth = minf(max_depth, depth)
	peak_load = maxf(peak_load, minf(100.0, line_load))

	if strain >= grace:
		phase = DONE
		outcome = SNAP
		events.append("snap")
		return events
	if depth <= 0.0:
		depth = 0.0
		phase = DONE
		outcome = CLEAN if hits == 0 else MESSY
		events.append("land")
	return events


func telling() -> bool:
	return phase == LIVE and warned and elapsed < next_hit


## 0 at the start of a warning, 1 as the hit lands; -1 when no warning is showing.
func tell_progress() -> float:
	if not telling():
		return -1.0
	return clampf(1.0 - (next_hit - elapsed) / tell, 0.0, 1.0)


## 0 at the start depth, 1 landed; slightly negative while the record slips below where it started.
func progress() -> float:
	return clampf(1.0 - depth / start_depth, -0.2, 1.0)


## Expert play: hauls until the last moment before each hit, and backs off only near the top of the load bar.
## memory is the bot's own scratch Dictionary, kept between frames of one haul.
static func expert_play(haul: HaulSim, memory: Dictionary) -> bool:
	if haul.telling() and haul.next_hit - haul.elapsed < 0.12:
		return false
	if haul.line_load > 84.0:
		memory.cool = true
	if memory.get("cool", false) and haul.line_load < 70.0:
		memory.cool = false
	return not memory.get("cool", false)


## Prompt play: lets go 0.3s after the amber warning appears (what the game teaches), and breathes at 84% load.
static func prompt_play(haul: HaulSim, memory: Dictionary) -> bool:
	if haul.telling() and haul.tell - (haul.next_hit - haul.elapsed) >= 0.3:
		return false
	if haul.line_load > 84.0:
		memory.cool = true
	if memory.get("cool", false) and haul.line_load < 59.0:
		memory.cool = false
	return not memory.get("cool", false)


## Par time in seconds: prompt play's average landing time with a little slack, rounded up to the half second,
## so reacting to the amber warning is enough for a perfect haul. 0 when prompt play never lands.
static func par(haul_dials: Dictionary, difficulty_name: String) -> float:
	var base: Dictionary = dials_file().base
	var total_time := 0.0
	var landed := 0
	# One generator across every run, as the prototype does
	var random_for_par := ParkMiller.new(int(base.par_seed))
	for run in int(base.par_runs):
		var haul := HaulSim.new(haul_dials, difficulty_name, random_for_par)
		var memory := {}
		var steps := 0
		while haul.phase != DONE and steps < 3600:
			haul.step(1.0 / 60.0, prompt_play(haul, memory))
			steps += 1
		if haul.outcome != "" and haul.outcome != SNAP:
			total_time += haul.elapsed
			landed += 1
	if landed == 0:
		return 0.0
	return ceilf((total_time / landed) * float(base.par_slack) * 2.0) / 2.0
