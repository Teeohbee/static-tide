class_name Parked
extends RefCounted
# What can't work at Home and waits for a new place (ADR 0016): the jobs' records, the calls that offer them, the ending,
# and the gear and lines that are about them. Move something and it comes out of here.

const GEAR: Array[String] = ["reel", "rod", "cooler", "sonar", "winch", "antenna", "tank"]
const ONLY_HERE: Array[String] = ["hold", "haul_winch", "lamp"]
const APPS: Array[String] = ["trace", "relay"]

static var is_on := false  # While you're at Home

static func sells(upgrade_id: String) -> bool:
	return upgrade_id not in (GEAR if is_on else ONLY_HERE)

static func apps(all: Array) -> Array:
	return all.filter(func(app: Dictionary) -> bool: return not is_on or app.id not in APPS)

static func relay_scripts() -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	return none if is_on else RelayScripts.all_scripts()
