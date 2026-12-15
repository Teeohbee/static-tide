class_name DuskWave
# At 18:00 the ward's signs come on in a wave down the canal from Rui's, each stuttering on, over a few seconds.
# Through the day they sit dark; at night and into the morning they're lit, fading off as the day comes.

const AT_HOUR := 18.0
const SECONDS := 4.0
const SWITCH_SECONDS := 0.3  # How long each sign stutters before it holds
const DAY_DIM := 0.45

# How lit the signs are at this hour with no wave running, 0 to 1
static func signs_on(hour: float) -> float:
	if hour >= AT_HOUR:
		return 1.0
	return 1.0 - smoothstep(6.0, 8.0, hour)

# A sign's brightness for the daylight and how lit it is: lit signs at dusk still read clearly over the grey
static func sign_dim(daylight: float, on: float) -> float:
	return lerpf(DAY_DIM, 1.0, on * (1.0 - daylight * 0.4))

static func crossed(from_hour: float, to_hour: float) -> bool:
	return from_hour < AT_HOUR and to_hour >= AT_HOUR and to_hour - from_hour < 1.0

# Each position's delay in seconds, by its distance from origin: the nearest at once, the farthest at SECONDS
static func delays(positions: Array, origin: Vector3) -> Array:
	var farthest := 0.001
	for at: Vector3 in positions:
		farthest = maxf(farthest, at.distance_to(origin))
	return positions.map(func(at: Vector3) -> float: return at.distance_to(origin) / farthest * SECONDS)

# How lit a sign is `seconds` after its turn came: a stutter, then on
static func switched(seconds: float) -> float:
	if seconds < 0.0:
		return 0.0
	if seconds >= SWITCH_SECONDS:
		return 1.0
	return 1.0 if fmod(seconds / SWITCH_SECONDS * 3.0, 1.0) > 0.45 else 0.15
