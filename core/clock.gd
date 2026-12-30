class_name Clock
extends RefCounted
# The shape of a day: Home by day, and out hauling from dusk. The clock holds still until you do something about it.

enum Phase { DAY, DUSK }

const DAY_START := 7.0
const DUSK_START := 18.0

static func phase(hour: float) -> Phase:
	return Phase.DAY if hour >= DAY_START and hour < DUSK_START else Phase.DUSK

# Resting by day naps until dusk; resting at dusk skips the night
static func rest_target(day: int, current_phase: Phase) -> Dictionary:
	if current_phase == Phase.DAY:
		return {"hour": int(DUSK_START), "day": day}
	return {"hour": int(DAY_START), "day": day + 1}
