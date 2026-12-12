class_name Angler
extends RefCounted
# Your angler rank: XP for every catch, and a small perk at each rank. The perks make the reel kinder rather than
# opening anything up, so a new player and a veteran fish the same canals.

const RANKS := [
	{"name": "Deckhand", "xp": 0, "perk": ""},
	{"name": "Line Runner", "xp": 60, "perk": "A longer window to hook a bite."},
	{"name": "Canal Hand", "xp": 160, "perk": "The line takes tension a little slower."},
	{"name": "Tide Reader", "xp": 320, "perk": "Rui pays a tenth more for everything."},
	{"name": "Neon Angler", "xp": 560, "perk": "An even longer window to hook, and a calmer line."},
	{"name": "Saltlight Legend", "xp": 900, "perk": "Rui pays a fifth more. The ward knows your name."},
]

static func rank(xp: int) -> int:
	var r := 0
	for i in RANKS.size():
		if xp >= RANKS[i].xp:
			r = i
	return r

static func rank_name(xp: int) -> String:
	return RANKS[rank(xp)].name

static func is_max(xp: int) -> bool:
	return rank(xp) == RANKS.size() - 1

# XP into the current rank and the size of the step to the next, for a progress bar
static func progress(xp: int) -> Vector2i:
	var r := rank(xp)
	if r == RANKS.size() - 1:
		return Vector2i(1, 1)
	return Vector2i(xp - RANKS[r].xp, RANKS[r + 1].xp - RANKS[r].xp)

# XP for one catch: a little for anything, more for valuable, big and new ones
static func xp_for(fish: Dictionary, stars: int, is_new: bool) -> int:
	if fish.get("kind") == "data":
		return 25
	var xp := 4 + int(fish.get("value", 0) / 8) + stars * 3
	if fish.get("value", 0) == 0:
		xp = 15
	if is_new:
		xp += 20
	return xp

# --- Perks, read by the ward when it sets up a FishingSession and by GameState for prices ---

static func bite_window(xp: int) -> float:
	var r := rank(xp)
	return FishingSession.BITE_WINDOW + (0.4 if r >= 4 else (0.2 if r >= 1 else 0.0))

static func tension_scale(xp: int) -> float:
	var r := rank(xp)
	return 0.85 if r >= 4 else (0.92 if r >= 2 else 1.0)

static func price_bonus(xp: int) -> float:
	var r := rank(xp)
	return 0.2 if r >= 5 else (0.1 if r >= 3 else 0.0)
