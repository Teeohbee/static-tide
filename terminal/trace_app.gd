class_name TraceApp
extends RefCounted
# The terminal's Signal trace app: tonight's dive, one haul at a time (docs/spec.md, "Diving by night"). Its
# screens go READY -> HAULING -> SURFACING -> LANDED -> READY ... -> NIGHT_OVER. Rules only, no nodes, so the
# screens play headless; TraceView draws them and TerminalMode feeds tick() the act button. A haul only starts on a
# fresh press, so the press that opened the app can't start one by accident (Deadcast's HaulRun did the same). You
# can leave between hauls but not during one.

signal landed(landing: Dictionary)
# For the rig on the stern (NightRig), which only draws: a hit on the line (size, a share of the line's load), the
# load each tick while hauling (0 to 1), and how the haul ended (HaulSim's clean, messy or snap)
signal rig_hit(size: float)
signal rig_load(value: float)
signal rig_landed(kind: String)

enum Screen { READY, HAULING, SURFACING, LANDED, NIGHT_OVER }

const REDACTED := "■■■■■"
const SURFACING_SECONDS := 1.2  # The quiet beat between the catch breaking the surface and its name
const SIGNAL_READINGS := {"skittish": "FAINT", "steady": "STEADY", "heavy": "DENSE", "snarled": "DENSE"}

var dive: DiveSession
var screen := Screen.READY
var last_landing: Dictionary = {}
var last_events: Array[String] = []  # What the haul did on the last tick, for the view's flashes and sounds
var holding := false  # Act held on the last tick, for the view
var _surfacing_left := 0.0

func _init(tonight: DiveSession) -> void:
	dive = tonight
	screen = Screen.NIGHT_OVER if dive.is_over() else Screen.READY

func can_leave() -> bool:
	return screen not in [Screen.HAULING, Screen.SURFACING]

func tick(delta: float, act_down: bool, act_pressed: bool) -> void:
	last_events = []
	holding = act_down
	match screen:
		Screen.READY:
			if act_pressed:
				dive.begin_haul()
				screen = Screen.HAULING
				last_events = dive.haul.step(delta, act_down)
				_tell_the_rig()
		Screen.HAULING:
			last_events = dive.haul.step(delta, act_down)
			_tell_the_rig()
			if dive.haul.phase == HaulSim.DONE:
				rig_landed.emit(dive.haul.outcome)
				last_landing = dive.finish_haul()
				_surfacing_left = SURFACING_SECONDS
				screen = Screen.LANDED if last_landing.lost else Screen.SURFACING
				landed.emit(last_landing)
		Screen.SURFACING:
			_surfacing_left -= delta
			if _surfacing_left <= 0.0:
				last_events = ["reveal"]
				screen = Screen.LANDED
		Screen.LANDED:
			if act_pressed:
				screen = Screen.NIGHT_OVER if dive.is_over() else Screen.READY

func _tell_the_rig() -> void:
	var haul := dive.haul
	if "hit" in last_events:
		rig_hit.emit(haul.hit_size / 100.0)
	rig_load.emit(haul.line_load / 100.0)

# The sound for a tick's haul events: the line snapping or a catch breaking the surface over a hit on the same tick,
# the record's reveal (clean or messy), or "" for a quiet one. outcome is the landing's.
static func cue_for(events: Array, outcome: String) -> String:
	if "snap" in events:
		return "line_snap"
	if "land" in events:
		return "land_splash"
	if "reveal" in events:
		return "data_catch" if outcome == HaulSim.CLEAN else "data_messy"
	if "hit" in events:
		return "line_hit"
	return ""

# All the trace tells of a catch before it's up: how it will pull, never what it is
static func signal_reading(record: Dictionary) -> String:
	return SIGNAL_READINGS[record.get("profile", DiveSession.DEFAULT_PROFILE)]

# The record's underlined words as they came up: redacted ones blacked out, in the record's own order
static func landing_words_text(landing: Dictionary, record: Dictionary) -> String:
	if landing.get("lost", false):
		return ""
	var shown: Array[String] = []
	for word: String in record.get("words", []):
		shown.append(REDACTED if word in landing.redacted else String(word))
	return "  ".join(shown)

# What the landed record reads, a line at a time: its text with redacted words blacked out, or for a record with no
# text its title and words. Nothing for a lost catch
static func landing_text_lines(landing: Dictionary, record: Dictionary) -> Array[String]:
	var shown: Array[String] = []
	if landing.get("lost", false):
		return shown
	if not record.has("text"):
		shown.append(String(record.get("title", "")).to_upper())
		var words := landing_words_text(landing, record)
		if words != "":
			shown.append(words)
		return shown
	for line: String in record.text:
		if line == "":
			continue
		for word: String in landing.get("redacted", []):
			line = line.replace(word, REDACTED)
		shown.append(line)
	return shown

# The record the last landing was, from tonight's pool
func last_record() -> Dictionary:
	for record: Dictionary in dive.pool:
		if record.id == last_landing.get("record_id", ""):
			return record
	return DiveSession.STATIC
