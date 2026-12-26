class_name ShipLog
extends RefCounted
# What the ship log's jobs and records pages say (ADR 0010). It keeps nothing of its own: every line is worked out
# from what GameState already saves. It says where to look and what's missing, never what a record means.

const CLIENT_NAMES := {"hex": Story.HEX, "sefa": "Sefa", "ines": "Ines", "pell": "Pell", "marta": "Marta",
	"bo": "Old Bo", "rui": Story.RUI, "tidewarden": Story.LOG}
const KIND_PLURALS := {"name": "names", "place": "places", "status": "statuses", "thing": "things"}

const STILL_THERE := "Something's still down there."
const CAME_UP_MESSY := "A record came up messy. Haul it again."
const NEEDS_WINCH := "Something lies deeper than your line. Needs: %s."
const NEEDS_ENGINE := "Your motor can't hold there all night. Needs: %s."

const WATERS_NAMED := 2  # In the lead, which has a corner of the HUD to fit in

static var _records: Dictionary = {}  # record id -> its data with the "site" it lies at, read once


# --- Jobs ---

## Every job in the book, the ones still to be told first: {id, title, client, state, asks}
static func jobs() -> Array[Dictionary]:
	var still_open: Array[Dictionary] = []
	var told: Array[Dictionary] = []
	for job_id in JobBook.job_ids():
		var state := JobBook.state(GameState.jobs, job_id)
		if state == JobBook.NOT_OFFERED:
			continue
		var job := JobBook.load_job(job_id)
		var entry := {"id": job_id, "title": job.title, "client": CLIENT_NAMES.get(job.client, job.client),
			"state": state, "asks": job.asks}
		if state == JobBook.TOLD:
			told.append(entry)
		else:
			still_open.append(entry)
	return still_open + told


## What a job's board still needs, by kind of word and never by word
static func missing(job_id: String) -> String:
	if JobBook.state(GameState.jobs, job_id) == JobBook.SOLVED:
		return "Solved. Step back from the terminal to tell it."
	var board := JobBook.board(GameState.jobs, job_id)
	var parts: Array[String] = []
	for kind in DeduceBoard.KINDS:
		var empty := 0
		for blank_index in board.blank_count():
			if board.blank_kind(blank_index) == kind and board.picked_word(blank_index) == DeduceBoard.NO_WORD:
				empty += 1
		if empty > 0:
			parts.append("%d %s" % [empty, kind if empty == 1 else String(KIND_PLURALS[kind])])
	if parts.is_empty():
		return "Every blank has a word in it. Check the board."
	return "Still blank: %s." % ", ".join(parts)


## The waters still holding something for a job: {site, text, reachable, gear (what it takes, if not)}, those within reach tonight first
static func leads(job_id: String) -> Array[Dictionary]:
	if Parked.is_on:
		return []
	var reachable: Array[Dictionary] = []
	var out_of_reach: Array[Dictionary] = []
	var job := JobBook.load_job(job_id)
	var found := JobBook.records_found(job, GameState.dive_found)
	for site: String in FishDb.SPOTS:
		var waiting: Array = job.records.map(record).filter(func(entry: Dictionary) -> bool:
			return entry.site == site and not _landed_whole(entry.id))
		if waiting.is_empty():
			continue
		var water := _lead_at(site, waiting, found)
		if water.reachable:
			reachable.append(water)
		else:
			out_of_reach.append(water)
	return reachable + out_of_reach


## What a told job changed: how it was told, then what came of it. Nothing for a job still open.
static func outcome(job_id: String) -> Dictionary:
	if JobBook.state(GameState.jobs, job_id) != JobBook.TOLD:
		return {}
	var job := JobBook.load_job(job_id)
	return {"telling": job.telling, "after": job.after}


# --- Records ---

## Every record landed, grouped by its job and then, for the rest, by the water it came up in:
## {id, group, title, site, lines, aside, redacted, haul_again}
static func records() -> Array[Dictionary]:
	var landed := {}  # record id -> the site it came up at
	for site: String in GameState.dive_found:
		for record_id: String in GameState.dive_found[site]:
			if not _all_records().has(record_id):
				continue
			if not landed.has(record_id) or GameState.dive_found[site][record_id].is_empty():
				landed[record_id] = site
	var entries: Array[Dictionary] = []
	for job_id in JobBook.job_ids():
		var job := JobBook.load_job(job_id)
		for record_id: String in job.records:
			if landed.has(record_id):
				entries.append(_record_entry(record_id, landed[record_id], job.title, job_id))
				landed.erase(record_id)
	for site: String in FishDb.SPOTS:
		for record_id: String in _all_records():
			if landed.get(record_id, "") == site:
				entries.append(_record_entry(record_id, site, FishDb.SPOT_NAMES[site]))
	return entries


## A record's data with the "site" it lies at, or {} if there's none by that id
static func record(record_id: String) -> Dictionary:
	return _all_records().get(record_id, {})


# --- The lead ---

## The one thing to do next, for the corner of the HUD: {title, text}, or {} with nothing to point at
static func lead() -> Dictionary:
	if Parked.is_on:
		return {}
	var visit := _visit()
	if not visit.is_empty():
		return visit
	var stuck := {}
	for job: Dictionary in jobs():
		if job.state == JobBook.TOLD:
			continue
		var waters := leads(job.id)
		var in_reach := waters.filter(func(water: Dictionary) -> bool: return water.reachable)
		if job.state == JobBook.SOLVED or waters.is_empty():
			return {"title": job.title, "text": "Look at the board"}
		if not in_reach.is_empty():
			return {"title": job.title, "text": waters_text(in_reach.map(
				func(water: Dictionary) -> String: return FishDb.SPOT_NAMES[water.site]))}
		if stuck.is_empty():
			stuck = {"title": job.title, "text": "Needs: " + String(waters[0].gear)}
	if not stuck.is_empty():
		return stuck
	if GameState.jobs.is_empty():
		return {"title": "Tonight", "text": "Moor somewhere at dusk" if GameState.night_site == "" else "Try the terminal"}
	if not JobBook.ready_from("relay", GameState.jobs, GameState.flags).is_empty():
		return {"title": "The relay", "text": "Listen at the terminal"}
	return {}


## Two waters by name, and how many more there are
static func waters_text(names: Array) -> String:
	var text := ", ".join(names.slice(0, WATERS_NAMED))
	return text if names.size() <= WATERS_NAMED else "%s +%d" % [text, names.size() - WATERS_NAMED]


# Someone waiting to see you, which comes before any job
static func _visit() -> Dictionary:
	if Story.yuki_awaits_the_letter():
		return {"title": "Yuki's letter", "text": "On the walkway above the Fuel Landing"}
	if not JobBook.ready_from("hex", GameState.jobs, GameState.flags).is_empty():
		return {"title": Story.HEX, "text": "Has something for you"}
	if Story.rui_awaits_the_finale():
		return {"title": Story.RUI, "text": "She's waiting to hear it"}
	if GameState.flag("koi_released") and not GameState.caught.has("ghost_koi"):
		return {"title": "The shrine koi", "text": "%s, after dark" % FishDb.SPOT_NAMES.canal}
	if Story.rui_awaits_the_koi():
		return {"title": Story.RUI, "text": "Tell her what you saw"}
	if Story.seawall_is_out_of_earshot():
		return {"title": Story.HEX, "text": "She can fit a relay mast"}
	return {}


static func _lead_at(site: String, waiting: Array, found: Array[String]) -> Dictionary:
	var engine := Upgrades.engine_needed_for(site)
	if not Upgrades.can_moor_at(GameState.upgrades, site):
		return {"site": site, "text": NEEDS_ENGINE % engine, "reachable": false, "gear": engine}
	var within := Upgrades.records_in_reach(waiting, GameState.upgrades)
	# Until a night's been spent there, nobody knows how deep it lies
	if within.is_empty() and GameState.dive_found.has(site):
		var winch := Upgrades.winch_needed_for(waiting)
		return {"site": site, "text": NEEDS_WINCH % winch, "reachable": false, "gear": winch}
	var all_messy := not within.is_empty() and within.all(func(entry: Dictionary) -> bool: return entry.id in found)
	return {"site": site, "text": CAME_UP_MESSY if all_messy else STILL_THERE, "reachable": true, "gear": ""}


static func _record_entry(record_id: String, site: String, group: String, job_id := "") -> Dictionary:
	var data := record(record_id)
	var redacted: Array = GameState.dive_found[site][record_id]
	return {"id": record_id, "group": group, "title": data.title, "site": site, "redacted": redacted.size(),
		"lines": TraceApp.landing_text_lines({"redacted": redacted}, data), "aside": data.get("hex_says", ""),
		"haul_again": not redacted.is_empty() and JobBook.state(GameState.jobs, job_id) != JobBook.TOLD}


static func _landed_whole(record_id: String) -> bool:
	return GameState.dive_found.values().any(func(found: Dictionary) -> bool:
		return found.has(record_id) and found[record_id].is_empty())


static func _all_records() -> Dictionary:
	if _records.is_empty():
		for site: String in FishDb.SPOTS:
			for data: Dictionary in DiveSession.site_pool(site):
				_records[data.id] = data.merged({"site": site})
	return _records
