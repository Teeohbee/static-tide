class_name RockHaul
extends FindsHaul
# Stuck in the mud: pull as it swings your way, let go as it swings back, until it comes free

const SWING := TAU / 2.4
const PULLS := 0.42  # Share of the way to free, a second, pulling with it
const SPOILS := 0.50
const SETTLES := 0.04
const RISES_AT := 1.3

var phase := 0.0
var loose := 0.0

static func title() -> String:
	return "Rock it loose"

func step(delta: float, act: bool, _stick: Vector2) -> Array[String]:
	elapsed += delta
	if loose >= 1.0:
		depth -= RISES_AT * delta
		tilt *= exp(-2.0 * delta)
		if depth <= 0.0:
			landed = true
			return [LANDED]
		return []
	phase = fposmod(phase + SWING * delta, TAU)
	var towards := phase < PI
	loose = maxf(loose + ((PULLS if towards else -SPOILS) if act else -SETTLES) * delta, 0.0)
	tilt = -cos(phase) * (0.08 + 0.35 * loose)
	strain = 0.6 if act else 0.0
	if loose >= 1.0:
		return ["free"]
	return []

func says() -> String:
	return "It's free" if loose >= 1.0 else ("Pull" if phase < PI else "Let go")
