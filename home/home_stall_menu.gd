class_name HomeStallMenu
extends ZoneMenu
# Hex's workshop at Home: sell the haul, then have the tug worked on

const LISTED := 4

func open(keep_row := 0) -> void:
	var rows := []
	if not GameState.haul.is_empty():
		rows.append({"id": "sell_haul", "text": "Sell the haul", "value": "+%d CR" % GameState.haul_value(), "desc": _list_the_haul()})
	rows.append({"id": "work", "text": "Tug work", "value": shop_value("hex"), "desc": "Hex fixes anything with a wire in it, for a price."})
	rows.append({"id": "leave", "text": "Back"})
	show_rows("Hex // Repair", rows, UiKit.TEAL, "HEX'S WORKSHOP  //  YOU HAVE %d CR" % GameState.credits, keep_row)

func _list_the_haul() -> String:
	var lines := GameState.haul.slice(-LISTED).map(func(find: Dictionary) -> String:
		return "%s, %d%% intact: %d CR" % [find.name, roundi(find.condition * 100.0), find.fetched])
	if GameState.haul.size() > LISTED:
		lines.append("And %d more." % (GameState.haul.size() - LISTED))
	return "\n".join(lines)

func choose(id: String) -> void:
	match id:
		"work":
			zone.open_menu(ShopMenu.new(zone, "hex"))
		"sell_haul":
			GameState.sell_haul()
			GameState.save()
			Audio.play_cue("sell")
			open()
		"leave":
			back()
