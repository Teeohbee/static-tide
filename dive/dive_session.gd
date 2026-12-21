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
#
# Which record comes up: a record marked first_haul (job 1's letter, the terminal tutorial) comes up first, at any
# site, until it lands, and lands clean if it's marked always_clean, so the opening never stalls. From the second haul on, any job
# record still unfound at the site comes up before anything else (the pity rule), so a night at the right site is
# never wasted on bad luck.

enum Step { BEFORE_HAUL, HAULING, OVER }

const PITY_HAUL := 2  # From this haul on, the site's unfound job records come up before anything else
const DEFAULT_PROFILE := "steady"
const STATIC := {"id": "static", "kind": "junk", "title": "Static", "words": []}  # What comes up once a site has nothing left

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

func _init(site_id: String, records: Array, found_before: Dictionary, haul_count: int, difficulty_name: String,
		seeded_random: HaulSim.ParkMiller) -> void:
	site = site_id
	pool = records
	found = found_before.duplicate(true)
	hauls_tonight = haul_count
	difficulty = difficulty_name
	random = seeded_random

const SITES_PATH := "res://data/dive_sites.json"

static var _moods: Dictionary = {}  # Read once: the trace asks for a mood every frame before the first haul

## A line that sets the scene at a site, from the "_moods" in data/dive_sites.json; "" for a site with none
static func site_mood(site_id: String) -> String:
	if _moods.is_empty():
		var sites: Variant = JSON.parse_string(FileAccess.get_file_as_string(SITES_PATH))
		if sites is Dictionary:
			_moods = sites.get("_moods", {})
	return String(_moods.get(site_id, ""))

# The records a site holds (data/dive_sites.json), or [] for a site with none
static func site_pool(site_id: String) -> Array:
	var sites: Variant = JSON.parse_string(FileAccess.get_file_as_string(SITES_PATH))
	if not sites is Dictionary:
		push_error("DiveSession: %s is missing or broken" % SITES_PATH)
		return []
	return sites.get(site_id, [])

# A site's pool with the records marked first_haul, whichever site they're listed under, while they're unfound
static func with_first_haul_records(records: Array, found_by_site: Dictionary) -> Array:
	var first: Array = []
	for site_id: String in FishDb.SPOTS:
		first.append_array(site_pool(site_id).filter(func(record: Dictionary) -> bool:
			return record.get("first_haul", false) and not found_by_site.values().any(
				func(site_found: Dictionary) -> bool: return site_found.has(record.id))))
	return first + records.filter(func(record: Dictionary) -> bool: return not record.get("first_haul", false))

func hauls_left() -> int:
	return hauls_tonight - _hauls_done

func is_over() -> bool:
	return step == Step.OVER

func record_coming_up() -> Dictionary:
	return _coming_up

func unfound_job_record_waiting() -> bool:
	for record: Dictionary in pool:
		if record.kind == "job" and not _landed_whole(record):
			return true
	return false

func begin_haul() -> void:
	if step != Step.BEFORE_HAUL:
		return
	_coming_up = _choose_record()
	haul = HaulSim.new(HaulSim.profile(_coming_up.get("profile", DEFAULT_PROFILE)), difficulty, random)
	step = Step.HAULING

# What the finished haul landed, or {} if no haul has finished
func finish_haul() -> Dictionary:
	if step != Step.HAULING or haul.phase != HaulSim.DONE:
		return {}
	var outcome := haul.outcome
	if outcome == HaulSim.MESSY and _coming_up.get("always_clean", false):
		outcome = HaulSim.CLEAN
	var landing := landing_for(_coming_up, outcome, random)
	if _coming_up.id != STATIC.id:  # Static isn't a record, so it isn't kept
		merge_landing(found, landing)
		_show_only_what_is_still_unknown(landing)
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
				var still_redacted: Array = found_records[record_id].filter(func(word: String) -> bool: return word in landing.redacted)
				found_records[record_id] = still_redacted
			else:
				found_records[record_id] = landing.redacted.duplicate()

# A messy landing hides only the words that are still redacted after it, never words revealed on an earlier haul
func _show_only_what_is_still_unknown(landing: Dictionary) -> void:
	if landing.outcome != HaulSim.MESSY:
		return
	var still_redacted: Array = found[landing.record_id]
	landing.redacted = still_redacted.duplicate()
	landing.words = _coming_up.get("words", []).filter(func(word: String) -> bool: return not word in still_redacted)

func _landed_whole(record: Dictionary) -> bool:
	return found.has(record.id) and found[record.id].is_empty()

func _choose_record() -> Dictionary:
	var waiting: Array = pool.filter(func(record: Dictionary) -> bool: return not _landed_whole(record))
	if waiting.is_empty():
		return STATIC
	var first_haul_records: Array = waiting.filter(func(record: Dictionary) -> bool: return record.get("first_haul", false))
	if not first_haul_records.is_empty():
		return first_haul_records[0]
	if _hauls_done + 1 >= PITY_HAUL:
		var job_records: Array = waiting.filter(func(record: Dictionary) -> bool: return record.kind == "job")
		if not job_records.is_empty():
			waiting = job_records
	return waiting[int(random.next() * waiting.size()) % waiting.size()]
