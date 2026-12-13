class_name TraceApp
extends RefCounted
# The terminal's Signal trace app: tonight's dive, one haul at a time (docs/spec.md, "Diving by night"). Its
# screens go READY -> HAULING -> LANDED -> READY ... -> NIGHT_OVER. Rules only, no nodes, so the screens play
# headless; TraceView draws them and TerminalMode feeds tick() the act button. A haul only starts on a fresh press,
# so the press that opened the app can't start one by accident (Deadcast's HaulRun did the same). You can leave
# between hauls but not during one.

signal landed(landing: Dictionary)

enum Screen { READY, HAULING, LANDED, NIGHT_OVER }

const REDACTED := "█████"

var dive: DiveSession
var screen := Screen.READY
var last_landing: Dictionary = {}
var last_events: Array[String] = []  # What the haul did on the last tick, for the view's flashes and sounds
var holding := false  # Act held on the last tick, for the view

func _init(tonight: DiveSession) -> void:
	dive = tonight
	screen = Screen.NIGHT_OVER if dive.is_over() else Screen.READY

func can_leave() -> bool:
	return screen != Screen.HAULING

func tick(delta: float, act_down: bool, act_pressed: bool) -> void:
	last_events = []
	holding = act_down
	match screen:
		Screen.READY:
			if act_pressed:
				dive.begin_haul()
				screen = Screen.HAULING
				last_events = dive.haul.step(delta, act_down)
		Screen.HAULING:
			last_events = dive.haul.step(delta, act_down)
			if dive.haul.phase == HaulSim.DONE:
				last_landing = dive.finish_haul()
				screen = Screen.LANDED
				landed.emit(last_landing)
		Screen.LANDED:
			if act_pressed:
				screen = Screen.NIGHT_OVER if dive.is_over() else Screen.READY

# The record's underlined words as they came up: redacted ones blacked out, in the record's own order
static func landing_words_text(landing: Dictionary, record: Dictionary) -> String:
	if landing.get("lost", false):
		return ""
	var shown: Array[String] = []
	for word in record.get("words", []):
		shown.append(REDACTED if word in landing.redacted else String(word))
	return "  ".join(shown)

# The record the last landing was, from tonight's pool
func last_record() -> Dictionary:
	for record in dive.pool:
		if record.id == last_landing.get("record_id", ""):
			return record
	return DiveSession.STATIC
