class_name Bait
extends RefCounted
# What goes on the hook. Gutter worms are free and never run out. Rui sells the rest: each one tilts what bites,
# and baits are used up one per cast. A lure is bought once and kept.
#
#   favour: how each kind of catch is weighted when FishDb picks what bites (multiplies its rarity)
#   size:   pushes the weight roll toward the big end (0 = no push)

const DEFAULT := "worm"
const ORDER := ["worm", "shrimp", "roe", "spark"]

const ALL := {
	"worm": {
		"name": "Gutter Worms", "short": "WORMS", "price": 0, "pack": 0, "lure": false, "size": 0.0,
		"desc": "Free from the drain grates. Everything bites on worms, nothing bites hard.",
	},
	"shrimp": {
		"name": "Neon Shrimp", "short": "SHRIMP", "price": 30, "pack": 10, "lure": false, "size": 0.35,
		"desc": "Glow-dyed shrimp. Big, hungry fish come for them, and bigger ones.",
	},
	"roe": {
		"name": "Ghost Roe", "short": "ROE", "price": 45, "pack": 5, "lure": false, "size": 0.15,
		"desc": "Pale eggs that shimmer in the dark. The rarest fish can't resist.",
	},
	"spark": {
		"name": "Spark Lure", "short": "SPARK", "price": 120, "pack": 1, "lure": true, "size": 0.0,
		"desc": "A blinking lure with a battery in its belly. Glitchy fish and lost data chase the light. Never runs out.",
	},
}

static func info(id: String) -> Dictionary:
	return ALL.get(id, ALL[DEFAULT])

# How much more (or less) likely this catch is on this bait
static func favour(bait: String, fish: Dictionary) -> float:
	match bait:
		"shrimp":
			# Heavier fish come for shrimp; the tiny ones are put off
			var top: float = fish.weight[1]
			return clampf(0.4 + top / 3.0, 0.5, 3.0) if fish.kind == "fish" else 1.0
		"roe":
			return 2.5 if fish.kind == "fish" and fish.rarity <= 25 else (0.7 if fish.kind == "fish" else 1.0)
		"spark":
			if fish.kind == "data":
				return 2.0
			return 3.0 if fish.get("glitch", false) else 0.8
	return 1.0

static func size_bias(bait: String) -> float:
	return info(bait).size

static func is_lure(bait: String) -> bool:
	return info(bait).lure
