class_name RuiMenu
extends ZoneMenu
# Auntie Rui's stall (or her shop, ashore): sell the cooler, her gear, bait, a gift, a chat

func open(keep_row := 0) -> void:
	var value := GameState.cooler_value()
	var count := GameState.cooler.size()
	var rows := [
		{"id": "sell", "text": "Sell the cooler", "value": "+%d CR" % value, "enabled": value > 0,
			"desc": ("%d fish in the cooler. Rui pays by the kilo, and pays more for big ones." % count) if count > 0 else "Nothing in the cooler. Go and catch something."},
	]
	rows.append({"id": "gear", "text": "Tackle and gear", "value": shop_value("rui"),
		"desc": "Reels, rods and coolers. Rui's late wife Mei kept the best of them."})
	rows.append({"id": "bait", "text": "Bait", "value": Bait.info(GameState.current_bait).short,
		"desc": "Neon shrimp, ghost roe and a lure. Different bait, different bites."})
	rows.append(gift_row("rui"))
	rows.append({"id": "chat", "text": "Chat", "meter": Locals.heart_meter(GameState.friendship.get("rui", 0)),
		"desc": "Rui always has something to say."})
	rows.append({"id": "leave", "text": "Back"})
	show_rows("Bait & Noodles", rows, UiKit.AMBER, "AUNTIE RUI'S %s  //  YOU HAVE %d CR" % ["SHOP" if zone.is_indoors() else "STALL", GameState.credits], keep_row)

func choose(id: String) -> void:
	match id:
		"sell":
			var total := GameState.sell_cooler()
			GameState.save()
			Audio.play_cue("sell")
			zone.play_dialogue([{"who": Story.RUI, "text": "%d credits. Don't spend it all on noodles. Well. Do, actually." % total}], zone.open_menu.bind(self))
		"gear":
			zone.open_menu(ShopMenu.new(zone, "rui"))
		"bait":
			zone.open_menu(BaitMenu.new(zone))
		"gift":
			zone.open_menu(GiftMenu.new(zone, "rui"))
		"chat":
			zone.play_dialogue(friend_chat("rui", Story.rui_chat()), zone.open_menu.bind(self))
		"leave":
			back()
