class_name Parked
extends RefCounted
# What can't work at Home and waits for a new place (ADR 0016): the jobs' records, the calls that offer them, the ending,
# and the gear and lines that are about them. Move something and it comes out of here.

const GEAR: Array[String] = ["reel", "rod", "cooler", "sonar", "winch", "antenna", "tank"]
const APPS: Array[String] = ["trace", "relay"]

static var is_on := false  # While you're at Home

static func sells(upgrade_id: String) -> bool:
	return not is_on or upgrade_id not in GEAR

static func apps(all: Array) -> Array:
	return all.filter(func(app: Dictionary) -> bool: return not is_on or app.id not in APPS)

static func relay_scripts() -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	return none if is_on else RelayScripts.all_scripts()

static func rui_visit() -> StoryBeat:
	if not GameState.talked_to.get("rui", false):
		return StoryBeat.new(Story.rui_greeting().lines.slice(0, 1), [StoryEffect.meet("rui")])
	var knows_you := GameState.flag("operator") or GameState.flag("ending_seen") or not GameState.jobs.is_empty()
	if knows_you and not GameState.flag("koi_released"):
		return StoryBeat.new(ZoneMenu.friend_chat("rui", Story.rui_chat()))
	return StoryBeat.new(ZoneMenu.friend_chat("rui", Story._lines([[Story.RUI, Story.RUI_ON_THE_TOWERS]])))

static func hex_visit() -> StoryBeat:
	if GameState.flag(Story.YUKI_READ_THE_LETTER) and not GameState.flag(Story.HEX_ON_THE_LETTER):
		return Story.hex_visit()
	if not GameState.talked_to.get("hex", false):
		return StoryBeat.new(Story._lines(Story.HEX_MEETS_YOU.slice(0, 2)), [StoryEffect.meet("hex")])
	return StoryBeat.new(Story._lines([[Story.HEX, Story.HEX_SAYINGS[GameState.day % Story.HEX_SAYINGS.size()]]]))

static func passerby(id: String) -> Array:
	return Story.passerby(id).filter(func(line: Dictionary) -> bool: return line.text != Story.BO_ON_THE_DRAIN)

static func hail() -> Array:
	return ColdOpen.hail().slice(0, 2)
