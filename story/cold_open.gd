class_name ColdOpen
extends RefCounted
# A new game's opening: the seawall's log of the night of the surge, typed over a slow drift along the flooded
# canal, then dusk thirty years on and Rui hailing the new barge from her stall. It hints at the night without
# telling it: who gave the order, who turned the wheel and what it cost are the story's to find.

const SECONDS := 34.0
const SKIP_AFTER := 0.3
const CHARS_PER_SECOND := 40.0
const NIGHT_HOUR := 23.5
const WEATHER := "storm"

# [seconds in, line]
const LOG := [
	[1.0, "TIDEWARDEN // seawall mind // 03-14 // 22:41"],
	[4.5, "Storm surge over the outer wall. Tide +3.8 m and rising."],
	[9.0, "Saltlight Ward: lights out at 23:00."],
	[13.5, "Sluice 7: a quarter turn.  Sluice 7: a quarter turn."],
	[18.0, "Ward bell: ringing.  Ward bell: ringing.  Ward bell: ringing."],
	[23.0, "02:51. The water is in the streets. The streets are empty."],
	[28.5, "Log sealed. Keeping it."],
]

const CARD_TITLE := "SALTLIGHT WARD"
const CARD_SUB := "塩光区  //  THIRTY YEARS ON  //  DAY 01  //  18:00"

# Rui, from her stall at dusk, to the barge coming down the canal
static func hail() -> Array:
	return Story._lines([
		[Story.RUI, "Oi! The old barge! Anyone aboard?"],
		[Story.RUI, "Ha. Somebody finally took it on. Welcome to Saltlight."],
		[Story.RUI, "Fish by day, sleep when you're tired, and bring me what you catch. The stall with the lanterns, west end."],
	])

# The lines up by t, the last one typed as far as it has got
static func lines_at(t: float) -> Array:
	var shown := []
	for entry: Array in LOG:
		if t < entry[0]:
			break
		var text: String = entry[1]
		shown.append(text.left(int((t - entry[0]) * CHARS_PER_SECOND)))
	return shown

# The drift: low over the water past the lookout and up between the towers
static func camera_at(t: float) -> Transform3D:
	var s := clampf(t / SECONDS, 0.0, 1.0)
	var eye := Vector3(lerpf(19.0, 2.4, s) + sin(t * 0.13) * 0.5, lerpf(4.2, 2.4, s) + sin(t * 0.4) * 0.15, lerpf(33.0, 7.0, s))
	var look := eye + Vector3(lerpf(-13.0, -1.5, s) + sin(t * 0.09) * 1.5, lerpf(0.6, 1.6, s), -25.0)
	return Transform3D(Basis.looking_at(look - eye), eye)

# Rui at her stall, from the water
static func stall_shot(stall: Vector3) -> Transform3D:
	var out := Vector3(-cos(WardPlan.TURN_B), 0, sin(WardPlan.TURN_B))
	var eye := stall + out * 6.5 + Vector3(0.6, 0.9, 2.6)
	return Transform3D(Basis.looking_at(stall + Vector3(0, 1.5, 0) - eye), eye)
