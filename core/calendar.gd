class_name Calendar
extends RefCounted
# The ward's year: four short seasons of SEASON_DAYS days, and each day's weather. It never stops raining in the
# Saltlight Ward, but the rain changes: a fine drizzle, a downpour, sea fog off the estuary, or a neon storm that
# makes the signs buzz. The weather is fixed for a day (seeded from the day number), so a forecast can't lie and
# a save can't reroll it.

const SEASON_DAYS := 7
const SEASONS := ["bloom", "typhoon", "smog", "sleet"]
const SEASON_NAMES := {"bloom": "Bloom Rain", "typhoon": "Typhoon", "smog": "Smog Season", "sleet": "Sleet"}
const SEASON_KANA := {"bloom": "花雨", "typhoon": "台風", "smog": "煙霧", "sleet": "霙"}

const WEATHERS := ["drizzle", "downpour", "fog", "storm"]
const WEATHER_NAMES := {"drizzle": "Drizzle", "downpour": "Downpour", "fog": "Sea Fog", "storm": "Neon Storm"}
# How likely each weather is in each season (out of the row's total)
const WEATHER_ODDS := {
	"bloom": {"drizzle": 5, "downpour": 3, "fog": 2, "storm": 0},
	"typhoon": {"drizzle": 2, "downpour": 4, "fog": 0, "storm": 4},
	"smog": {"drizzle": 3, "downpour": 2, "fog": 4, "storm": 1},
	"sleet": {"drizzle": 4, "downpour": 2, "fog": 3, "storm": 1},
}
# How the weather sets the rain (0..1) and how quickly fish bite (a multiplier on the wait for a bite)
const RAIN := {"drizzle": 0.45, "downpour": 1.0, "fog": 0.25, "storm": 1.0}
const BITE_WAIT := {"drizzle": 1.0, "downpour": 0.85, "fog": 1.1, "storm": 0.75}

static func season(day: int) -> String:
	return SEASONS[((day - 1) / SEASON_DAYS) % SEASONS.size()]

static func day_of_season(day: int) -> int:
	return (day - 1) % SEASON_DAYS + 1

static func year(day: int) -> int:
	return (day - 1) / (SEASON_DAYS * SEASONS.size()) + 1

static func weather(day: int) -> String:
	# Day one is always a drizzle, so a new game opens gently
	if day <= 1:
		return "drizzle"
	var odds: Dictionary = WEATHER_ODDS[season(day)]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("saltlight-weather-%d" % day)
	var total := 0
	for w in WEATHERS:
		total += odds[w]
	var roll := rng.randi_range(1, total)
	for w in WEATHERS:
		roll -= odds[w]
		if roll <= 0:
			return w
	return "drizzle"

# What fish can see: the season and today's weather, passed to FishDb
static func conditions(day: int) -> Dictionary:
	return {"season": season(day), "weather": weather(day)}

static func date_text(day: int) -> String:
	return "%s %d" % [SEASON_NAMES[season(day)], day_of_season(day)]

# The last day of a season is the Lantern Night festival
static func is_festival(day: int) -> bool:
	return day_of_season(day) == SEASON_DAYS
