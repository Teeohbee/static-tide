class_name Onboarding
extends RefCounted
# First-time hints (plan R1): one line at each first time that matters, shown once. Job 1 is the tutorial itself
# (its letter is the first haul and always lands clean); these hints point at the next thing to do around it.
# GameState.take_hint marks a hint seen and keeps it in the save; the ward shows it on a HintCard. Buttons are
# tokens ({act}, {back}, {reel}, {log}) that resolve to the glyph for the device in hand.

const FIRST_NIGHT := "first_night"  # The first night begins
const FIRST_MORNING := "first_morning"  # Woken on the first morning
const FIRST_JOB := "first_job"  # Back from the terminal with a job open

const HINTS := {
	FIRST_NIGHT: "Tonight's dive is here. Step aft to the terminal ({act} with the barge stopped) and open SIGNAL TRACE. Press {act} to start the winch, hold {act} to haul, let go on amber. The ward's yours till you sleep.",
	FIRST_MORNING: "Morning. By day, stop at a fishing spot and press {act} to fish. Sell your cooler to Auntie Rui at the market; Hex at the Storm Drain fits upgrades.",
	FIRST_JOB: "A job is open. The terminal's BOARD holds its blanks; the words you land fill them. Records name the places to dive next.",
}

const TITLES := {
	FIRST_NIGHT: "The first night",
	FIRST_MORNING: "Morning on the canal",
	FIRST_JOB: "A job on the board",
}

const TOKENS := {"act": "A", "back": "B", "reel": "RT", "log": "Y"}

# The hint with each {token} as the button for the device: [A] on a pad, the keycap on a keyboard
static func resolve(text: String, device_mode: int) -> String:
	for token in TOKENS:
		var label: String = TOKENS[token]
		var glyph := label if device_mode == InputGlyphs.Mode.PAD else InputGlyphs.keycap(label)
		text = text.replace("{%s}" % token, "[%s]" % (glyph if glyph != "" else label))
	return text
