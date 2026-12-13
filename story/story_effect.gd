class_name StoryEffect
extends RefCounted
# What a story beat changes, as plain data. Story says what should happen; GameState.apply_story_effects makes it
# happen. This keeps Story free of side effects, and it's the seam jobs will use to close themselves.

const MEET := "meet"  # The player has met someone, so their introduction won't play again
const SET_FLAG := "set_flag"
const PAY := "pay"  # Credits for the player, such as a job's pay when it's told
const CLOSE_JOB := "close_job"  # A job has been told, so it leaves the board and won't pay again
const OPEN_JOB := "open_job"  # Someone has offered the player a job, so it's in the job book

static func meet(local: String) -> Dictionary:
	return {"effect": MEET, "local": local}

static func set_flag(flag_name: String) -> Dictionary:
	return {"effect": SET_FLAG, "flag": flag_name}

static func open_job(job_id: String) -> Dictionary:
	return {"effect": OPEN_JOB, "job": job_id}

static func pay(credits: int) -> Dictionary:
	return {"effect": PAY, "credits": credits}

static func close_job(job_id: String) -> Dictionary:
	return {"effect": CLOSE_JOB, "job": job_id}
