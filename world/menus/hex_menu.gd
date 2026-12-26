class_name HexMenu
extends ZoneMenu
# Hex's workshop: barge work, a gift, a chat

func open(keep_row := 0) -> void:
	show_rows("Hex // Repair", [
		{"id": "work", "text": "Barge work", "value": shop_value("hex"),
			"desc": "Engines, sonar and tanks. Hex fixes anything with a wire in it, for a price."},
		gift_row("hex"),
		{"id": "chat", "text": "Chat", "meter": Locals.heart_meter(GameState.friendship.get("hex", 0)), "desc": "If she's in the mood."},
		{"id": "leave", "text": "Back"},
	], UiKit.TEAL, "HEX'S WORKSHOP  //  YOU HAVE %d CR" % GameState.credits, keep_row)

func choose(id: String) -> void:
	match id:
		"work":
			zone.open_menu(ShopMenu.new(zone, "hex"))
		"gift":
			zone.open_menu(GiftMenu.new(zone, "hex"))
		"chat":
			zone.play_dialogue(friend_chat("hex", [{"who": Story.HEX, "text": "I'm busy. I'm always busy. What."}]), zone.open_menu.bind(self))
		"leave":
			back()
