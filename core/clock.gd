class_name Clock
extends RefCounted
# The shape of a day (docs/spec.md, "A day and a night"). The day is roamed: fish, sell, talk, buy. Dusk is the
# choice of tonight's site: the clock holds until you moor the barge at one. The night is spent at that site, then
# you rest and the next day starts at seven. Nothing drifts into night on its own, so a night is always chosen.
# Until the dive arrives (plan row L5) the night is fishing at the chosen site.

enum Phase { DAY, DUSK, NIGHT }

const DAY_START := 7.0
const DUSK_START := 18.0  # The day clock stops here and waits for a site
const NIGHT_START := 21.0  # Mooring at a site for the night sets the clock here
const NIGHT_LAST := 5.0  # The night clock stops here and waits for you to rest

# A night is under way once its site is chosen; otherwise seven to six is day and the rest is dusk
static func phase(hour: float, night_site: String) -> Phase:
	if night_site != "":
		return Phase.NIGHT
	if hour >= DAY_START and hour < DUSK_START:
		return Phase.DAY
	return Phase.DUSK

# The hour after this many real seconds pass, given the phase
static func advance(hour: float, seconds: float, current_phase: Phase) -> float:
	var hours_passed := seconds / GameState.SECONDS_PER_HOUR
	match current_phase:
		Phase.DAY:
			return minf(hour + hours_passed, DUSK_START)
		Phase.NIGHT:
			return _advance_night(hour, hours_passed)
	return hour  # Dusk holds

# Night hours run from the evening past midnight to NIGHT_LAST. Counted from NIGHT_START's evening so midnight
# isn't a wall: 23:00 is 23, 01:00 is 25.
static func _advance_night(hour: float, hours_passed: float) -> float:
	var hours_since_noon := hour if hour >= 12.0 else hour + 24.0
	var last_since_noon := NIGHT_LAST + 24.0
	hours_since_noon = minf(hours_since_noon + hours_passed, last_since_noon)
	return fmod(hours_since_noon, 24.0)

# Resting by day naps until dusk; resting at dusk (skipping the night) or at night sleeps until the next morning
static func rest_target(day: int, current_phase: Phase) -> Dictionary:
	if current_phase == Phase.DAY:
		return {"hour": int(DUSK_START), "day": day}
	return {"hour": int(DAY_START), "day": day + 1}
