class_name HomeStallMenu
extends ZoneMenu
# Hex's workshop at Home: sell the haul, then have the tug worked on

const LISTED := 4

func open(keep_row := 0) -> void:
	var rows := []
	if not GameState.haul.is_empty():
		rows.append({"id": "sell_haul", "text": "Sell the haul", "value": "+%d CR" % GameState.haul_value(), "desc": _list_the_haul()})
	for it: Dictionary in Treasures.aboard(GameState.treasures, Treasures.SIGN):
		rows.append({"id": "mend:" + it.id, "text": "Hand over the " + sign_name(it), "value": "FREE", "desc": "Hex will mend it and find it a place on the roof."})
	rows.append({"id": "work", "text": "Tug work", "value": shop_value("hex"), "desc": "Hex fixes anything with a wire in it, for a price."})
	rows.append({"id": "leave", "text": "Back"})
	show_rows("Hex // Repair", rows, UiKit.TEAL, "HEX'S WORKSHOP  //  YOU HAVE %d CR" % GameState.credits, keep_row)

func _list_the_haul() -> String:
	var lines := GameState.haul.slice(-LISTED).map(func(find: Dictionary) -> String:
		return "%s, %d%% intact: %d CR" % [find.name, roundi(find.condition * 100.0), find.fetched])
	if GameState.haul.size() > LISTED:
		lines.append("And %d more." % (GameState.haul.size() - LISTED))
	return "\n".join(lines)

static func sign_name(it: Dictionary) -> String:
	return String(it.name).to_lower() if it.name != "OPEN sign" else "OPEN sign"

func back() -> void:
	if (zone as Home).evening_is_due:
		(zone as Home).bring_on_dusk()
	else:
		super()

func choose(id: String) -> void:
	if id.begins_with("mend:"):
		var sign_id := id.trim_prefix("mend:")
		(zone as Home).hand_hex_the_sign(sign_id)
		zone.play_dialogue(HomeTalk.mending(sign_id), zone.open_menu.bind(self))
		return
	match id:
		"work":
			zone.open_menu(ShopMenu.new(zone, "hex"))
		"sell_haul":
			GameState.sell_haul()
			(zone as Home).evening_is_due = (zone as Home).evening_is_due or GameState.phase() == Clock.Phase.DAY
			GameState.save()
			Audio.play_cue("sell")
			open()
		"leave":
			back()
