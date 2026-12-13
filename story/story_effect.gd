class_name StoryEffect
extends RefCounted
# What a story beat changes, as plain data. Story says what should happen; GameState.apply_story_effects makes it
# happen. This keeps Story free of side effects, and it's the seam jobs will use to close themselves.

const MEET := "meet"  # The player has met someone, so their introduction won't play again
const SET_FLAG := "set_flag"
const DECODE := "decode"  # Hex has read a data shard

static func meet(local: String) -> Dictionary:
	return {"effect": MEET, "local": local}

static func set_flag(flag_name: String) -> Dictionary:
	return {"effect": SET_FLAG, "flag": flag_name}

static func decode(shard_id: String) -> Dictionary:
	return {"effect": DECODE, "shard": shard_id}
