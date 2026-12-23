class_name WeatherLook
# What each of Calendar.WEATHERS looks like: how long the rain's streaks are, the fog (times the ward's own), the wind
# that slants the rain, whether the signs stutter, how much the barge bobs and its sky (SKIES).
# How hard it rains is Calendar.RAIN. A storm also brings lightning (Ambience's ThunderClock).

const FALL_SPEED := 22.0

const LOOKS := {
	"drizzle": {"streak_length": 0.35, "fog": 1.0, "wind": Vector3(0.5, 0, 0.2), "broken_signs": false, "bob": 1.0},
	"downpour": {"streak_length": 0.5, "fog": 1.15, "wind": Vector3(1.4, 0, 0.5), "broken_signs": false, "bob": 1.3},
	"fog": {"streak_length": 0.3, "fog": 3.6, "wind": Vector3(0.2, 0, 0.1), "broken_signs": false, "bob": 0.7},
	"storm": {"streak_length": 0.6, "fog": 1.3, "wind": Vector3(8.0, 0, 2.5), "broken_signs": true, "bob": 2.4},
	"clear": {"streak_length": 0.3, "fog": 0.45, "wind": Vector3(0.3, 0, 0.1), "broken_signs": false, "bob": 0.8},
	"sunset": {"streak_length": 0.3, "fog": 0.6, "wind": Vector3(0.4, 0, 0.15), "broken_signs": false, "bob": 0.85},
}

# What a weather does to the hour's own colours (WardHour): cloud cover, stars at night, how strong the sun is, a colour
# cast over sky and light, how far the sky fades into its horizon, the sky by day and how much of it shows, then the
# same for dusk with how long it lasts (hours either side). SKIES holds only what differs from OVERCAST.
const OVERCAST := {"clouds": 1.0, "stars": 0.0, "sun": 1.0, "cast": Color(1, 1, 1), "haze": 0.0,
	"day_zenith": Color("a59a80"), "day_horizon": Color("dcc79c"), "day_amount": 0.0,
	"dusk_zenith": Color("46304a"), "dusk_horizon": Color("d07a3a"), "dusk_sun": Color(0.44, 0.21, 0.05),
	"dusk_amount": 0.0, "dusk_hours": 1.5}
const SKIES := {
	"drizzle": {},
	"downpour": {"cast": Color(0.80, 0.86, 0.90)},
	"fog": {"haze": 0.85, "cast": Color(0.98, 1.0, 0.98), "sun": 0.35},
	"storm": {"cast": Color(0.62, 0.58, 0.78), "sun": 0.3},
	"clear": {"clouds": 0.3, "stars": 1.0, "sun": 1.35, "day_zenith": Color("4f93a3"), "day_horizon": Color("d9d8b4"),
		"day_amount": 0.85},
	"sunset": {"clouds": 0.6, "stars": 0.5, "sun": 1.15, "cast": Color(1.06, 0.98, 0.86), "dusk_zenith": Color("a5483f"),
		"dusk_horizon": Color("ffa62e"), "dusk_sun": Color(0.72, 0.36, 0.06), "dusk_amount": 1.0, "dusk_hours": 2.5},
}

static func sky(weather: String) -> Dictionary:
	return OVERCAST.merged(SKIES[weather], true)

static func fall_velocity(wind: Vector3) -> Vector3:
	return Vector3(wind.x, -FALL_SPEED, wind.z)

# How far the rain's streaks lean: metres across for each metre down
static func slant(wind: Vector3) -> float:
	var falling := fall_velocity(wind)
	return -falling.x / falling.y
