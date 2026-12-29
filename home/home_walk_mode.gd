class_name HomeWalkMode
extends WalkMode
# Walking Home's rooftop: people to talk to, the kiosk, and your tug over the edge

const OVER_A_COUNTER := 2.7
const BY_THE_GANGPLANK := 2.0
const AT_THE_KIOSK := 1.5
const STALLS := ["rui", "hex"]

func _offers() -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var here := zone.walker.position
	for id: String in RooftopPlan.PEOPLE:
		var at: Vector3 = RooftopPlan.PEOPLE[id][0]
		if absf(at.y - here.y) < RooftopDecks.STOREY:
			offers.append({"id": id, "text": "Talk to " + talker_name(id), "from": at, "reach": OVER_A_COUNTER if id in STALLS else TALK_RADIUS,
				"at": at, "do": talk_on_foot.bind(id)})
	var plank := RooftopPlan.GANGPLANK
	if absf(plank.y - here.y) < RooftopDecks.STEP_UP:
		offers.append({"id": "tug", "text": "Your tug", "from": plank, "reach": BY_THE_GANGPLANK, "at": RooftopPlan.TUG, "light": plank, "tall": 1.2,
			"do": func() -> void: zone.open_menu(zone.cabin_menu())})
	var front := RooftopPlan.KIOSK_FRONT
	if absf(front.y - here.y) < RooftopDecks.STEP_UP:
		offers.append({"id": "kiosk", "text": "Order for the tug", "from": front, "reach": AT_THE_KIOSK, "at": RooftopPlan.KIOSK, "light": front, "tall": 1.2,
			"do": func() -> void: zone.open_menu(HomeKioskMenu.new(zone as Home))})
	return offers

func talker_name(id: String) -> String:
	return HomeTalk.name_of(id)

func talker_spots() -> Dictionary:
	var spots := {}
	for id: String in RooftopPlan.PEOPLE:
		spots[id] = RooftopPlan.PEOPLE[id][0]
	return spots
