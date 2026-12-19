class_name WeatherLook
# What each of Calendar.WEATHERS looks like: how many rain streaks (0 to 1) and how long, the fog (times the
# ward's own), the wind that slants the rain, how the signs flicker, how much the barge bobs and its sky (SKIES).
# A storm also brings lightning (Ambience's ThunderClock).

const FALL_SPEED := 22.0

const LOOKS := {
	"drizzle": {"streaks": 0.4, "streak_length": 0.35, "fog": 1.0, "wind": Vector3(0.5, 0, 0.2),
		"flicker": NeonSign.Flicker.HUM, "bob": 1.0},
	"downpour": {"streaks": 1.0, "streak_length": 0.7, "fog": 1.15, "wind": Vector3(1.4, 0, 0.5),
		"flicker": NeonSign.Flicker.HUM, "bob": 1.3},
	"fog": {"streaks": 0.08, "streak_length": 0.3, "fog": 3.6, "wind": Vector3(0.2, 0, 0.1),
		"flicker": NeonSign.Flicker.HUM, "bob": 0.7},
	"storm": {"streaks": 1.0, "streak_length": 0.9, "fog": 1.3, "wind": Vector3(7.0, 0, 2.5),
		"flicker": NeonSign.Flicker.BROKEN, "bob": 2.4},
	"clear": {"streaks": 0.0, "streak_length": 0.3, "fog": 0.45, "wind": Vector3(0.3, 0, 0.1),
		"flicker": NeonSign.Flicker.HUM, "bob": 0.8},
	"sunset": {"streaks": 0.0, "streak_length": 0.3, "fog": 0.6, "wind": Vector3(0.4, 0, 0.15),
		"flicker": NeonSign.Flicker.HUM, "bob": 0.85},
}

# The sky and light by day, at dusk and at night: the day's zenith and horizon, the dusk tint and how long dusk
# lasts (hours either side), the sun by day, the ambient light by day, cloud cover (1 is the low neon-lit deck) and
# how many stars and how much moon show through at night
const OVERCAST := {"zenith": Color(0.34, 0.39, 0.46), "horizon": Color(0.55, 0.57, 0.6), "dusk": Color(0.5, 0.25, 0.35),
	"dusk_amount": 0.4, "dusk_hours": 1.5, "sun": Color(0.85, 0.88, 0.95), "sun_energy": 1.1, "dusk_sun": Color(0.85, 0.88, 0.95),
	"ambient": Color(0.55, 0.6, 0.66), "clouds": 1.0, "stars": 0.0}
const SKIES := {
	"drizzle": OVERCAST, "downpour": OVERCAST, "fog": OVERCAST, "storm": OVERCAST,
	"clear": {"zenith": Color(0.16, 0.36, 0.66), "horizon": Color(0.62, 0.72, 0.82), "dusk": Color(0.85, 0.45, 0.3),
		"dusk_amount": 0.5, "dusk_hours": 1.5, "sun": Color(1.0, 0.96, 0.88), "sun_energy": 1.6, "dusk_sun": Color(1.0, 0.8, 0.6),
		"ambient": Color(0.6, 0.67, 0.78), "clouds": 0.25, "stars": 1.0},
	"sunset": {"zenith": Color(0.22, 0.36, 0.6), "horizon": Color(0.7, 0.66, 0.6), "dusk": Color(1.0, 0.55, 0.22),
		"dusk_amount": 1.0, "dusk_hours": 2.5, "sun": Color(1.0, 0.92, 0.78), "sun_energy": 1.4, "dusk_sun": Color(1.0, 0.69, 0.35),
		"ambient": Color(0.62, 0.62, 0.66), "clouds": 0.5, "stars": 0.7},
}

static func fall_velocity(wind: Vector3) -> Vector3:
	return Vector3(wind.x, -FALL_SPEED, wind.z)
