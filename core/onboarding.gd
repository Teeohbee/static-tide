class_name Onboarding
extends RefCounted
# First-time hints (plan R1): one call at each first time that matters, shown once. Job 1 is the tutorial itself
# (its letter is the first haul and always lands clean); these hints point at the next thing to do around it.
# GameState.take_hint marks a hint seen and keeps it in the save; the ward shows it on a HintCard. Buttons are
# tokens ({act}, {back}, {reel}, {log}) that resolve to the glyph for the device in hand.

const FIRST_NIGHT := "first_night"  # The first night begins
const FIRST_MORNING := "first_morning"  # Woken on the first morning
const FIRST_JOB := "first_job"  # Back from the terminal with a job open

# Each hint is a call from someone in the ward, in their own words: Hex for the terminal and the nights, Rui for
# fishing and selling. Hex's first-night call carries the premise, so it's heard without visiting her.
const HINTS := {
	FIRST_NIGHT: "When the sluices opened, the ward's memory went into the canal. Your terminal can pull it up. Bring the barge to a stop, press {act} to step aft and open SIGNAL TRACE. Hold {act} to haul, and let go on amber.",
	FIRST_MORNING: "Morning! Stop where the fish are rising and press {act} to fish. Bring me the cooler and I'll pay fair. Hex fits upgrades, down at the Storm Drain.",
	FIRST_JOB: "A job, then. The BOARD on your terminal has the blanks, and the words you haul fill them. The old post office is under the Storm Drain, the tram depot's under the Market Dock. It's all in your ship log, on {log}.",
}

const SPEAKERS := {
	FIRST_NIGHT: Story.HEX,
	FIRST_MORNING: Story.RUI,
	FIRST_JOB: Story.HEX,
}

const TITLES := {
	FIRST_NIGHT: "The first night",
	FIRST_MORNING: "Morning on the canal",
	FIRST_JOB: "A job on the board",
}

const TOKENS := {"act": "A", "back": "B", "reel": "RT", "log": "Y"}

# The hint with each {token} as the button for the device: [A] on a pad, the keycap on a keyboard
static func resolve(text: String, device_mode: int) -> String:
	for token: String in TOKENS:
		var label: String = TOKENS[token]
		var glyph := InputGlyphs.pad_label(label) if device_mode == InputGlyphs.Mode.PAD else InputGlyphs.keycap(label)
		text = text.replace("{%s}" % token, "[%s]" % (glyph if glyph != "" else label))
	return text
