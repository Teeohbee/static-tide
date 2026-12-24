class_name BalanceHaul
extends FindsHaul
# Choose where to hook it. Off the balance it tips, and which way it tips says where to move the hook.
# Hold to lift; let go and it settles back down.

const HOOK_SPEED := 1.5
const LIFTS_AT := {true: 0.75, false: 1.0}
const SETTLES_AT := 1.1
const HANG := 1.2  # Metres from the hook down to the thing: shorter tips further
const TIDY := 0.22  # Radians it can hang at without slipping
const SLIPS := 2.4
const EASE := 5.0
const TELLS := 0.35  # Metres up by which the tilt shows

var hook := 0.0  # Metres along the thing from its middle
var hooked := false
var grip := 1.0
var _said_it_tips := false

static func title() -> String:
	return "Hook it where it balances"

func step(delta: float, act: bool, stick: Vector2) -> Array[String]:
	elapsed += delta
	var events: Array[String] = []
	if not hooked:
		tilt = lerpf(tilt, 0.0, 1.0 - exp(-EASE * delta))
		hook = clampf(hook + stick.x * HOOK_SPEED * delta, -thing.half, thing.half)
		if act:
			hooked = true
			grip = 1.0
			_said_it_tips = false
			decisions += 1
			events.append("hooked")
		return events
	var off: float = thing.weight_at - hook
	tilt = lerpf(tilt, atan(off / HANG) if depth < FULL_DEPTH - 0.02 else 0.0, 1.0 - exp(-EASE * delta))
	var slipping := maxf(absf(tilt) - TIDY, 0.0) * SLIPS
	strain = clampf(1.0 - grip, 0.0, 1.0)
	if act:
		depth -= LIFTS_AT[thing.big] * delta
		grip -= slipping * delta
		if slipping > 0.0 and not _said_it_tips and FULL_DEPTH - depth > TELLS:
			_said_it_tips = true
			decisions += 1  # Carry on, or set it down and move the hook
			events.append("tips")
	else:
		depth = minf(depth + SETTLES_AT * delta, FULL_DEPTH)
		if depth >= FULL_DEPTH:
			hooked = false
	if grip <= 0.0:
		sinkings += 1
		depth = FULL_DEPTH
		hooked = false
		events.append(SANK)
	elif depth <= 0.0:
		landed = true
		events.append(LANDED)
	return events

func says() -> String:
	if not hooked:
		return "Move the hook over its weight, then hold to lift"
	return "It's tipping: let go to set it down" if strain > 0.05 else "Hold to lift, let go to set it down"
