class_name Locals
extends RefCounted
# Friendship with the ward's locals. Give one fish a day from your cooler: a fish they love counts for a lot, one
# they like for less, anything else for a little. Every HEART points is a heart, up to MAX_HEARTS. Hearts unlock
# a gift back and a few lines that only friends hear.

const HEART := 100
const MAX_HEARTS := 5
const LOVE := 80
const LIKE := 45
const NEUTRAL := 20
const BIG_BONUS := 15  # A star-quality gift is worth a bit more

const NAMES := {"rui": "Auntie Rui", "hex": "Hex"}

# Rui keeps her noodle stall from morning through the evening rush, then shuts it and sees out the night in her shop
static func rui_in_shop(phase: Clock.Phase) -> bool:
	return phase == Clock.Phase.NIGHT

const TASTES := {
	"rui": {
		"loves": ["chrome_carp", "cablejaw_pike", "petal_ray"],
		"likes": ["smog_perch", "sleet_smelt", "typhoon_snapper", "rustback_catfish"],
	},
	"hex": {
		"loves": ["static_eel", "thunder_gar", "smog_lantern"],
		"likes": ["pixel_guppy", "glowfin_minnow", "rustback_catfish"],
	},
}

# What each local says when given a gift, by how much they like it
const GIFT_LINES := {
	"rui": {
		"love": "Oh! Now that's a fish. Mei used to bring me these. Thank you, really.",
		"like": "Good one. That'll go in tomorrow's broth.",
		"neutral": "For me? Well. Every fish has a use. Usually soup.",
	},
	"hex": {
		"love": "Do you know what I can power with this? Everything. You're alright, fisher.",
		"like": "Huh. It glows. I'll put it in the tank by the oscilloscope.",
		"neutral": "It's... wet. Thanks. I'll find it a shelf.",
	},
}

# What a local gives you, and says, the first time a heart level is reached
const HEART_REWARDS := {
	"rui": {
		2: {"bait": "shrimp", "count": 10, "text": "Here. Neon shrimp, on the house. Don't tell the other stalls."},
		3: {"bait": "roe", "count": 5, "text": "Mei's roe jar. I've been saving it. The rare ones love it. Take it."},
		5: {"credits": 300, "text": "You're family now. Family gets paid back. Don't argue."},
	},
	"hex": {
		2: {"bait": "spark", "count": 1, "text": "Made you a lure out of a dead phone. It blinks. Fish are idiots for blinking."},
		4: {"bait": "roe", "count": 5, "text": "Someone traded me ghost roe for a fan repair. I don't fish. You do."},
		5: {"credits": 300, "text": "Sold one of your eels' discharge logs to a lab uptown. Your cut. Don't ask."},
	},
}

# Lines only a friend hears, when chatting at a given number of hearts or more
const FRIEND_CHATS := {
	"rui": {
		1: "You know, you're the first one on that barge who's ever said thank you for the noodles.",
		3: "Mei and I met at this stall. She ordered extra chilli and cried through the whole bowl. Stubborn.",
		5: "When the rain eases some night, come sit. I'll tell you how the ward used to look. Before.",
	},
	"hex": {
		1: "You're less annoying than most people. That's a compliment. Take it.",
		3: "I ran the seawall's firewall once. Before. I let TIDEWARDEN keep a little room nobody could delete.",
		5: "If I ever fix the shrine bell, you get to ring it first. Deal.",
	},
}

static func hearts(points: int) -> int:
	@warning_ignore("integer_division")
	return clampi(points / HEART, 0, MAX_HEARTS)

static func taste(local: String, fish_id: String) -> String:
	var t: Dictionary = TASTES.get(local, {})
	if t.get("loves", []).has(fish_id):
		return "love"
	if t.get("likes", []).has(fish_id):
		return "like"
	return "neutral"

static func gift_points(local: String, fish: Dictionary, weight: float) -> int:
	var base := NEUTRAL
	match taste(local, fish.id):
		"love":
			base = LOVE
		"like":
			base = LIKE
	return base + (BIG_BONUS if FishDb.stars(fish, weight) >= 2 else 0)

static func heart_text(points: int) -> String:
	return "%d/%d" % [hearts(points), MAX_HEARTS]

# The hearts as a ChoiceMenu meter: drawn, not typed
static func heart_meter(points: int) -> Array:
	return ["heart", hearts(points), MAX_HEARTS]
