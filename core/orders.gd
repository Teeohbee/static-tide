class_name Orders
extends RefCounted
# Rui's order board: one order at a time for a kind of fish, sometimes of a minimum quality, by a deadline.
# Filling it pays well over market price and counts toward her friendship. A missed order just lapses and a new
# one goes up. Orders are only for fish you could catch this season with the gear you have.

const DAYS_TO_FILL := 3
const FRIENDSHIP := 30

const NOTES := [
	"A regular wants %s. Says it reminds them of their mum.",
	"The night market cook is short of %s. Pays double, so do I.",
	"Somebody uptown fancies %s for a dinner party. Rich people. Charge them.",
	"I've a recipe I've not made in years. Needs %s.",
	"The shrine keeper asked for %s for the offering bowl.",
]

# The fish an order could ask for, on this day, with this reel
static func choices(day: int, reel_tier: int) -> Array:
	var conditions := {"season": Calendar.season(day)}
	var result := []
	for fish in FishDb.all():
		if fish.kind != "fish" or fish.value <= 0 or fish.has("requires_flag") or fish.has("weather"):
			continue
		if fish.get("heavy", false) and reel_tier < 2:
			continue
		if fish.has("seasons") and not fish.seasons.has(conditions.season):
			continue
		result.append(fish)
	return result

# A new order posted on this day (the same order every time for the same day, so a reload can't reroll it)
static func make(day: int, reel_tier: int) -> Dictionary:
	var options := choices(day, reel_tier)
	if options.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rui-order-%d" % day)
	var fish: Dictionary = options[rng.randi() % options.size()]
	var min_stars := 0
	if day > 3 and rng.randf() < 0.4:
		min_stars = 1
	var reward := roundi(fish.value * 2.2 + 20 + min_stars * fish.value * 0.8)
	return {
		"fish": fish.id, "min_stars": min_stars, "due": day + DAYS_TO_FILL, "reward": reward,
		"note": NOTES[rng.randi() % NOTES.size()] % fish.name,
	}

# The index in the cooler of the fish that fills this order (the smallest one that's good enough), or -1
static func match_in(cooler: Array, order: Dictionary) -> int:
	if order.is_empty():
		return -1
	var best := -1
	for i in cooler.size():
		var item: Dictionary = cooler[i]
		if item.id != order.fish:
			continue
		if FishDb.stars(FishDb.get_fish(item.id), item.weight) < int(order.min_stars):
			continue
		if best == -1 or item.weight < cooler[best].weight:
			best = i
	return best

static func describe(order: Dictionary) -> String:
	if order.is_empty():
		return ""
	var fish := FishDb.get_fish(order.fish)
	var q := "" if int(order.min_stars) == 0 else " (%s or better)" % FishDb.STAR_NAMES[int(order.min_stars)].to_lower()
	return "%s%s" % [fish.get("name", order.fish), q]
