class_name DiveSession
extends RefCounted
# One night's dive at one site (docs/spec.md, "Diving by night"): a few hauls, each bringing up one record from the
# site's pool. A nodeless state machine, so a whole night plays headless in tests; it replaces Deadcast's DiveRun
# coroutine. The terminal's Signal trace app (a later PR) drives it: begin_haul(), step the HaulSim with the
# player's input until it's done, finish_haul(), until the night is over.
#
# How a haul ends decides how much of the record lands:
#   clean  the whole record
#   messy  half its underlined words (rounded up) are redacted, until a later haul at this site lands them
#   snap   nothing: it costs the catch, never the night or the save

enum Step { BEFORE_HAUL, HAULING, OVER }

const PITY_HAUL := 2  # A site with an unfound job record brings one up by this haul
const DEFAULT_PROFILE := "steady"
const STATIC := {"id": "static", "kind": "junk", "words": []}  # What comes up once a site has nothing left

var site: String
var pool: Array  # The site's records: {id, kind (job, salvage, lore, junk), words, credits, profile}
var found: Dictionary  # record id -> its words still redacted ([] when landed whole), across nights
var hauls_tonight: int
var difficulty: String
var random: HaulSim.ParkMiller
var step := Step.BEFORE_HAUL
var haul: HaulSim  # The haul under way, or the last one
var landings: Array[Dictionary] = []  # Tonight's, in order
var _coming_up: Dictionary = {}
var _hauls_done := 0
var _job_record_came_up_tonight := false

func _init(site_id: String, site_pool: Array, found_before: Dictionary, haul_count: int, difficulty_name: String,
		seeded_random: HaulSim.ParkMiller) -> void:
	site = site_id
	pool = site_pool
	found = found_before.duplicate(true)
	hauls_tonight = haul_count
	difficulty = difficulty_name
	random = seeded_random

func hauls_left() -> int:
	return hauls_tonight - _hauls_done

func is_over() -> bool:
	return step == Step.OVER

func record_coming_up() -> Dictionary:
	return _coming_up

func unfound_job_record_waiting() -> bool:
	for record in pool:
		if record.kind == "job" and not _landed_whole(record):
			return true
	return false

func begin_haul() -> void:
	if step != Step.BEFORE_HAUL:
		return
	_coming_up = _choose_record()
	if _coming_up.kind == "job":
		_job_record_came_up_tonight = true
	haul = HaulSim.new(HaulSim.profile(_coming_up.get("profile", DEFAULT_PROFILE)), difficulty, random)
	step = Step.HAULING

# What the finished haul landed, or {} if no haul has finished
func finish_haul() -> Dictionary:
	if step != Step.HAULING or haul.phase != HaulSim.DONE:
		return {}
	var landing := landing_for(_coming_up, haul.outcome, random)
	merge_landing(found, landing)
	landings.append(landing)
	_hauls_done += 1
	step = Step.OVER if hauls_left() <= 0 else Step.BEFORE_HAUL
	return landing

static func landing_for(record: Dictionary, outcome: String, seeded_random: HaulSim.ParkMiller) -> Dictionary:
	var landing := {"record_id": record.id, "kind": record.kind, "outcome": outcome, "words": [], "redacted": [],
		"credits": 0, "lost": outcome == HaulSim.SNAP}
	if outcome == HaulSim.SNAP:
		return landing
	var words: Array = record.get("words", []).duplicate()
	if outcome == HaulSim.MESSY:
		var redact_count := ceili(words.size() / 2.0)
		for redaction in redact_count:
			var index := int(seeded_random.next() * words.size()) % words.size()
			landing.redacted.append(words[index])
			words.remove_at(index)
	landing.words = words
	landing.credits = int(record.get("credits", 0))
	return landing

# A clean haul reveals the whole record; a messy one only keeps redacted what was redacted every time
static func merge_landing(found_records: Dictionary, landing: Dictionary) -> void:
	var record_id: String = landing.record_id
	match landing.outcome:
		HaulSim.CLEAN:
			found_records[record_id] = []
		HaulSim.MESSY:
			if found_records.has(record_id):
				var still_redacted: Array = found_records[record_id].filter(func(word): return word in landing.redacted)
				found_records[record_id] = still_redacted
			else:
				found_records[record_id] = landing.redacted.duplicate()

func _landed_whole(record: Dictionary) -> bool:
	return found.has(record.id) and found[record.id].is_empty()

func _choose_record() -> Dictionary:
	var waiting: Array = pool.filter(func(record): return not _landed_whole(record))
	if waiting.is_empty():
		return STATIC
	var pity_due := _hauls_done + 1 >= PITY_HAUL and not _job_record_came_up_tonight
	if pity_due:
		var job_records: Array = waiting.filter(func(record): return record.kind == "job")
		if not job_records.is_empty():
			waiting = job_records
	return waiting[int(random.next() * waiting.size()) % waiting.size()]
