class_name HexMenu
extends WardMenu
# Hex's workshop: barge work, a gift, a chat

func open(keep_row := 0) -> void:
	show_rows("Hex // Repair", [
		{"id": "work", "text": "Barge work", "value": shop_value("hex"),
			"desc": "Engines, sonar and tanks. Hex fixes anything with a wire in it, for a price."},
		gift_row("hex"),
		{"id": "chat", "text": "Chat", "value": Locals.heart_text(GameState.friendship.get("hex", 0)), "desc": "If she's in the mood."},
		{"id": "leave", "text": "Leave"},
	], UiKit.TEAL, "HEX'S WORKSHOP  //  YOU HAVE %d CR" % GameState.credits, keep_row)

func choose(id: String) -> void:
	match id:
		"work":
			ward.open_menu(ShopMenu.new(ward, "hex"))
		"gift":
			ward.open_menu(GiftMenu.new(ward, "hex"))
		"chat":
			ward.play_dialogue(friend_chat("hex", [{"who": Story.HEX, "text": "I'm busy. I'm always busy. What."}]), ward.open_menu.bind(self))
		"leave":
			back()
