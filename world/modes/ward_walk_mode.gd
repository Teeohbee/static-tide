class_name WardWalkMode
extends WalkMode
# Walking the ward's decks and Rui's shop: her door, the stairs between floors and the gangplank back aboard

const AT_THE_COUNTER := 1.8  # Under her awning
const DOOR_RADIUS := 1.4
const BOARD_RADIUS := 1.6  # How close to the gangplank to step back aboard

var ward: Ward

func _init(mode_ward: Ward) -> void:
	super(mode_ward)
	ward = mode_ward

# Everything A could do on this floor
func _offers() -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var here := ward.walker.position
	var talkers := talker_spots()
	for id: String in talkers:
		var at: Vector3 = talkers[id]
		if absf(at.y - here.y) < WardDecks.STOREY:
			offers.append({"id": id, "text": "Talk to " + talker_name(id), "from": at, "reach": TALK_RADIUS, "at": at, "tall": AT_THE_COUNTER if id == "rui" else TargetMarker.ABOVE_HEAD, "do": talk_on_foot.bind(id)})
	if ward.shore.inside:
		var out := WardShop.at(WardShop.DOOR)
		offers.append({"id": "door", "text": "Go outside", "from": out, "reach": DOOR_RADIUS, "at": out, "do": _through_the_door})
		return offers
	var door := WardPlaces.rui_door()
	if absf(door.y - here.y) < WardDecks.STEP_UP:
		offers.append({"id": "door", "text": "Go into Auntie Rui's", "from": door, "reach": DOOR_RADIUS, "at": door, "do": _through_the_door})
	if ward.shore.is_ashore():
		var step: Vector3 = WardPlaces.DOCKS[ward.shore.dock].step
		if absf(step.y - here.y) < WardDecks.STEP_UP:
			offers.append({"id": "gangplank", "text": "Board the barge", "from": step, "reach": BOARD_RADIUS, "at": ward.shore.plank_top, "light": step,
				"do": func() -> void:
					Audio.play_cue("ui_select")
					ward.docking.depart()})
	for link: Dictionary in ward.builder.walk_map.links_from(here.y):
		offers.append({"id": link.text + str(link.at), "text": link.text, "from": link.at, "reach": link.radius, "at": link.at, "do": take.bind(link)})
	return offers

func _through_the_door() -> void:
	Audio.play_cue("ui_select")
	ward.blink_to(ward.shore.leave_shop if ward.shore.inside else ward.shore.enter_shop)

func talker_spots() -> Dictionary:
	var spots := {"rui": ward.builder.locals.rui.global_position, "hex": ward.builder.locals.hex.global_position,
		"regular": WardShop.at(WardShop.REGULAR)}
	var passersby := WardPlaces.passersby()
	for id: String in passersby:
		spots[id] = passersby[id][0]
	return spots
