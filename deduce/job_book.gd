class_name JobBook
extends RefCounted
# The job book (docs/spec.md, "Jobs"): who asked, which records answer the job, its deduce board and what it
# pays. The rules only, with no nodes. Jobs are data, one file per job in data/jobs/; a job's records live in the
# dive site pools (data/dive_sites.json) with kind "job", so the dive brings them up like anything else.
#
# The player's progress is a plain Dictionary, job id -> {"state": OPEN or SOLVED, "picks": [word per blank]},
# kept in GameState.jobs and saved with it (plan Q3: one persistent save). A job not in it hasn't been offered.
# A solved job is told (plan Q10: always tell): its client's lines play, then StoryEffects pay for it, close it and
# set the flags its data names. A job already told tells again with no effects, so it never pays twice.

const JOBS_DIR := "res://data/jobs/"

# A job's state
const NOT_OFFERED := ""
const OPEN := "open"
const SOLVED := "solved"  # The board is answered; the telling is still to come
const TOLD := "told"  # The client has heard what happened: the job is closed


static var _jobs: Dictionary = {}  # job id -> its data, read once


## Every job's id, from the files in data/jobs/, sorted.
static func job_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_all_jobs().keys())
	return ids


## A job's data: {id, title, client, records, board (a res:// path), pay, telling: [{who, text}], telling_flags}.
## {} if there's no such job. Shared by every caller, so never changed.
static func load_job(job_id: String) -> Dictionary:
	return _all_jobs().get(job_id, {})


static func _all_jobs() -> Dictionary:
	if _jobs.is_empty():
		var file_names := Array(DirAccess.get_files_at(JOBS_DIR))
		file_names.sort()
		for file_name: String in file_names:
			if not file_name.ends_with(".json"):
				continue
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(JOBS_DIR + file_name))
			if not parsed is Dictionary:
				push_error("JobBook: %s isn't a job" % file_name)
				parsed = {}
			_jobs[file_name.get_basename()] = parsed
	return _jobs


static func state(progress: Dictionary, job_id: String) -> String:
	if not progress.has(job_id):
		return NOT_OFFERED
	return progress[job_id].get("state", OPEN)


## Puts a job in the book with an empty board. A job already in the book is left as it is.
static func open_job(progress: Dictionary, job_id: String) -> void:
	if progress.has(job_id):
		return
	progress[job_id] = {"state": OPEN, "picks": []}


## The job's board with the player's answers so far, or null if there's no such job. A solved job's board comes
## back solved, so it stays locked.
static func board(progress: Dictionary, job_id: String) -> DeduceBoard:
	var job := load_job(job_id)
	if job.is_empty():
		return null
	var job_board := DeduceBoard.load_board(job.board)
	if job_board == null:
		return null
	var saved_picks: Array = progress.get(job_id, {}).get("picks", [])
	for blank_index in mini(saved_picks.size(), job_board.blank_count()):
		job_board.picked_words[blank_index] = str(saved_picks[blank_index])
	job_board.solved = state(progress, job_id) == SOLVED
	return job_board


## Keeps the board's answers in the book, and marks the job solved once its board is.
static func keep_board(progress: Dictionary, job_id: String, job_board: DeduceBoard) -> void:
	open_job(progress, job_id)
	progress[job_id].picks = Array(job_board.picked_words)
	if job_board.solved:
		progress[job_id].state = SOLVED


## The job a record answers, or "" if it answers none.
static func job_for_record(record_id: String) -> String:
	for job_id in job_ids():
		if record_id in load_job(job_id).get("records", []):
			return job_id
	return ""


## The first job whose board is solved but not yet told, or "".
static func job_to_tell(progress: Dictionary) -> String:
	for job_id in job_ids():
		if state(progress, job_id) == SOLVED:
			return job_id
	return ""


## What telling a job plays and changes: the client's lines, then pay, closing and the job's flags. Empty for a job
## there's no data for; just the lines for a job already told.
static func telling(progress: Dictionary, job_id: String) -> StoryBeat:
	var job := load_job(job_id)
	if job.is_empty():
		return StoryBeat.new()
	if state(progress, job_id) == TOLD:
		return StoryBeat.new(job.get("telling", []))
	var effects: Array = [StoryEffect.pay(int(job.get("pay", 0))), StoryEffect.close_job(job_id)]
	for flag_name: String in job.get("telling_flags", []):
		effects.append(StoryEffect.set_flag(flag_name))
	return StoryBeat.new(job.get("telling", []), effects)


## Jobs whose turn has come but that nobody has offered yet. A job with "opens_after" waits for it: every job in
## "jobs_told" told, and the story "flag" set, when it names them. A job without it opens when its first record
## lands (job 1), so it's never in this list.
static func ready_to_offer(progress: Dictionary, flags: Dictionary) -> Array[String]:
	var ready: Array[String] = []
	for job_id in job_ids():
		var job := load_job(job_id)
		if not job.has("opens_after") or state(progress, job_id) != NOT_OFFERED:
			continue
		var opens_after: Dictionary = job.opens_after
		var earlier_jobs_told: bool = opens_after.get("jobs_told", []).all(
			func(earlier_job_id: String) -> bool: return state(progress, earlier_job_id) == TOLD)
		var flag_set: bool = not opens_after.has("flag") or bool(flags.get(opens_after.flag, false))
		if earlier_jobs_told and flag_set:
			ready.append(job_id)
	return ready


## The jobs ready to offer that come from one place: "hex" or "relay"
static func ready_from(offered_by: String, progress: Dictionary, flags: Dictionary) -> Array[String]:
	return ready_to_offer(progress, flags).filter(
		func(job_id: String) -> bool: return load_job(job_id).get("offered_by", "") == offered_by)


## A site's pool without the records of jobs still waiting to be offered, so the finale's logs can't come up (or be
## pitied up) on the first night, and without a told job's leftovers, so they don't take the pity haul from a job
## still open
static func pool_in_play(pool: Array, progress: Dictionary) -> Array:
	return pool.filter(func(record: Dictionary) -> bool:
		if record.get("kind", "") != "job":
			return true
		var job_id := job_for_record(record.id)
		if job_id == "":
			return true
		var job_state := state(progress, job_id)
		if job_state == TOLD:
			return false
		return not load_job(job_id).has("opens_after") or job_state != NOT_OFFERED)


## Marks a job told. Closing a job that's already told changes nothing.
static func close_job(progress: Dictionary, job_id: String) -> void:
	open_job(progress, job_id)
	progress[job_id].state = TOLD


## The job's records that have come up at any site, in the job's order. A messy landing counts: its record is in
## the book, even with words still redacted.
static func records_found(job: Dictionary, dive_found: Dictionary) -> Array[String]:
	var found_ids: Array[String] = []
	for record_id: String in job.get("records", []):
		for site_id: String in dive_found:
			if dive_found[site_id].has(record_id):
				found_ids.append(record_id)
				break
	return found_ids
