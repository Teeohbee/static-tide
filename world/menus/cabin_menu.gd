class_name CabinMenu
extends ZoneMenu
# The cabin: rest, look after the tank and order things for the barge

func open(keep_row := 0) -> void:
	var rest_until := GameState.rest_target()
	var rows := [
		{"id": "rest", "text": _rest_text(), "value": "%02d:00" % rest_until.hour, "desc": _rest_description() + _cosy_note()},
	]
	if GameState.phase() == Clock.Phase.DUSK:
		rows.append({"id": "haul", "text": "Go out hauling", "desc": "Out over the drowned ward till morning, for whatever's on the bed. It takes the whole night."})
	if GameState.owns("tank"):
		rows.append({"id": "tank", "text": "Aquarium", "value": "%d/%d" % [GameState.tank.size(), GameState.tank_slots()],
			"desc": "Move fish from the cooler into the tank, or let them go."})
	rows.append({"id": "catalogue", "text": "Order for the barge", "value": shop_value("catalogue"),
		"desc": "Junk and Joy delivers anything to anywhere, even a barge. Decor makes the cabin cosy."})
	rows.append({"id": "terminal", "text": "Use the terminal", "desc": "The aft terminal, from anywhere: moored, at a quay or at a spot."})
	rows.append({"id": "close", "text": "Back"})
	show_rows("Cabin", rows, UiKit.AMBER, "YOUR BARGE  //  %d CR  //  COMFORT %d" % [GameState.credits, Upgrades.comfort(GameState.upgrades)], keep_row)

func catalogue_row() -> int:
	return 2 if GameState.owns("tank") else 0

func choose(id: String) -> void:
	match id:
		"rest":
			back()
			zone.rest()
		"haul":
			back()
			zone.go_hauling()
		"tank":
			zone.open_menu(TankMenu.new(zone))
		"catalogue":
			zone.open_menu(ShopMenu.new(zone, "catalogue"))
		"terminal":
			back()
			zone.open_terminal()
		"close":
			back()

func _rest_text() -> String:
	match GameState.phase():
		Clock.Phase.DAY:
			return "Rest until dusk"
		Clock.Phase.DUSK:
			return "Skip tonight"
	return "Sleep until morning"

func _rest_description() -> String:
	match GameState.phase():
		Clock.Phase.DAY:
			return "Nap in the cabin until the evening, when it's time to choose tonight's spot."
		Clock.Phase.DUSK:
			return "Sleep through to the morning without spending the night anywhere."
	return "That's the night done. Sleep, and see what tomorrow brings."

func _cosy_note() -> String:
	var sooner := roundi((1.0 - maxf(Upgrades.COMFORT_FLOOR, 1.0 - Upgrades.COMFORT_STEP * Upgrades.comfort(GameState.upgrades))) * 100)
	return " Your cosy cabin means bites come %d%% sooner." % sooner if sooner > 0 else ""
