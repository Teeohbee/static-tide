class_name Parked
extends RefCounted
# What can't work at Home and waits for a new place (ADR 0016): the gear about fishing
# and diving. Move something and it comes out of here.

const GEAR: Array[String] = ["reel", "rod", "cooler", "sonar", "winch", "antenna", "tank"]
const ONLY_HERE: Array[String] = ["hold", "haul_winch", "lamp"]

static var is_on := false  # While you're at Home

static func sells(upgrade_id: String) -> bool:
	return upgrade_id not in (GEAR if is_on else ONLY_HERE)
