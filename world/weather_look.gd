class_name WeatherLook
# What each of Calendar.WEATHERS looks like: how many rain streaks (0 to 1) and how long, the fog (times the
# ward's own), the wind that slants the rain, how the signs flicker and how much the barge bobs. A storm also
# brings lightning (Ambience's ThunderClock).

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
}

static func fall_velocity(wind: Vector3) -> Vector3:
	return Vector3(wind.x, -FALL_SPEED, wind.z)
