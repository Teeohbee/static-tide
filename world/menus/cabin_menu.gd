class_name CabinMenu
extends WardMenu
# The cabin: rest, empty the tip jar, look after the tank and order things for the barge

func open(keep_row := 0) -> void:
	var rest_until := GameState.rest_target()
	var rows := [
		{"id": "rest", "text": "Rest until " + ("morning" if rest_until.hour == 7 else "evening"), "value": "%02d:00" % rest_until.hour,
			"desc": "Nap in the cabin. Different hours, different fish." + _cosy_note()},
	]
	if GameState.owns("tank"):
		rows.append({"id": "tips", "text": "Empty the tip jar", "value": "+%d CR" % GameState.tips_waiting(), "enabled": GameState.tips_waiting() > 0,
			"desc": "People on the quay stop to look at your tank and leave coins while you're out on the water."})
		rows.append({"id": "tank", "text": "Aquarium", "value": "%d/%d" % [GameState.tank.size(), GameState.tank_slots()],
			"desc": "Move fish from the cooler into the tank, or let them go. The more they'd sell for, the bigger the tips."})
	rows.append({"id": "catalogue", "text": "Order for the barge", "value": shop_value("catalogue"),
		"desc": "Junk and Joy delivers anything to anywhere, even a barge. Decor makes the cabin cosy."})
	rows.append({"id": "close", "text": "Back outside"})
	show_rows("Cabin", rows, UiKit.AMBER, "YOUR BARGE  //  %d CR  //  COMFORT %d" % [GameState.credits, Upgrades.comfort(GameState.upgrades)], keep_row)

func choose(id: String) -> void:
	match id:
		"rest":
			back()
			ward.rest()
		"tips":
			var tips := GameState.empty_tip_jar()
			GameState.save()
			Audio.play_cue("catch_fish")
			ward.hud.toast("%d credits in the tip jar. Somebody left a button, too." % tips)
			open(1)
		"tank":
			ward.open_menu(TankMenu.new(ward))
		"catalogue":
			ward.open_menu(ShopMenu.new(ward, "catalogue"))
		"close":
			back()

func _cosy_note() -> String:
	var sooner := roundi((1.0 - maxf(Upgrades.COMFORT_FLOOR, 1.0 - Upgrades.COMFORT_STEP * Upgrades.comfort(GameState.upgrades))) * 100)
	return "  Your cosy cabin means bites come %d%% sooner." % sooner if sooner > 0 else ""
