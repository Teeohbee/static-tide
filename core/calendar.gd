class_name Calendar
extends RefCounted
# The ward's year: four short seasons of SEASON_DAYS days, and each day's weather: a fine drizzle, a downpour, sea
# fog off the estuary, a neon storm that makes the signs buzz, or a clear sky, sometimes with a long amber sunset. The weather is fixed for a day (seeded from the day number), so a forecast can't lie and
# a save can't reroll it.

const SEASON_DAYS := 7
const SEASONS := ["bloom", "typhoon", "smog", "sleet"]
const SEASON_NAMES := {"bloom": "Bloom Rain", "typhoon": "Typhoon", "smog": "Smog Season", "sleet": "Sleet"}
const SEASON_KANA := {"bloom": "花雨", "typhoon": "台風", "smog": "煙霧", "sleet": "霙"}

const WEATHERS := ["drizzle", "downpour", "fog", "storm", "clear", "sunset"]
const WEATHER_NAMES := {"drizzle": "Drizzle", "downpour": "Downpour", "fog": "Sea Fog", "storm": "Neon Storm", "clear": "Clear",
	"sunset": "Amber Sky"}
# How likely each weather is in each season (out of the row's total)
const WEATHER_ODDS := {
	"bloom": {"drizzle": 4, "downpour": 2, "fog": 2, "storm": 0, "clear": 3, "sunset": 2},
	"typhoon": {"drizzle": 1, "downpour": 2, "fog": 0, "storm": 2, "clear": 6, "sunset": 3},
	"smog": {"drizzle": 3, "downpour": 2, "fog": 4, "storm": 1, "clear": 2, "sunset": 2},
	"sleet": {"drizzle": 4, "downpour": 2, "fog": 3, "storm": 1, "clear": 2, "sunset": 1},
}
# How the weather sets the rain (0..1) and how quickly fish bite (a multiplier on the wait for a bite)
const RAIN := {"drizzle": 0.45, "downpour": 1.0, "fog": 0.25, "storm": 1.0, "clear": 0.0, "sunset": 0.0}
const BITE_WAIT := {"drizzle": 1.0, "downpour": 0.85, "fog": 1.1, "storm": 0.75, "clear": 1.15, "sunset": 0.95}

static func season(day: int) -> String:
	@warning_ignore("integer_division")
	return SEASONS[((day - 1) / SEASON_DAYS) % SEASONS.size()]

static func day_of_season(day: int) -> int:
	return (day - 1) % SEASON_DAYS + 1

static func year(day: int) -> int:
	@warning_ignore("integer_division")
	return (day - 1) / (SEASON_DAYS * SEASONS.size()) + 1

# Each weather's chance in a season, 0 to 1
static func odds(p_season: String) -> Dictionary:
	var row: Dictionary = WEATHER_ODDS[p_season]
	var total := 0.0
	for w: String in WEATHERS:
		total += row[w]
	var out := {}
	for w: String in WEATHERS:
		out[w] = row[w] / total
	return out

static func weather(day: int) -> String:
	# Day one is always a drizzle, so a new game opens gently
	if day <= 1:
		return "drizzle"
	var weather_odds: Dictionary = WEATHER_ODDS[season(day)]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("saltlight-weather-%d" % day)
	var total := 0
	for w: String in WEATHERS:
		total += weather_odds[w]
	var roll := rng.randi_range(1, total)
	for w: String in WEATHERS:
		roll -= weather_odds[w]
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
