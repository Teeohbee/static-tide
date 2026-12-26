class_name HomeStallMenu
extends ZoneMenu
# Rui's bar or Hex's workshop at Home: only what's any use there

const TITLES := {"rui": ["Noodles", "AUNTIE RUI'S BAR"], "hex": ["Hex // Repair", "HEX'S WORKSHOP"]}

var local: String

func _init(menu_zone: Zone, of_local: String) -> void:
	super(menu_zone)
	local = of_local

func open(keep_row := 0) -> void:
	var rows := []
	if local == "hex":
		rows.append({"id": "work", "text": "Tug work", "value": shop_value("hex"), "desc": "Hex fixes anything with a wire in it, for a price."})
	elif not GameState.cooler.is_empty():
		rows.append({"id": "sell", "text": "Sell the cooler", "value": "+%d CR" % GameState.cooler_value(), "desc": "%d fish in the cooler." % GameState.cooler.size()})
	if not GameState.cooler.is_empty():
		rows.append(gift_row(local))
	rows.append({"id": "leave", "text": "Back"})
	show_rows(TITLES[local][0], rows, UiKit.TEAL if local == "hex" else UiKit.AMBER, "%s  //  YOU HAVE %d CR" % [TITLES[local][1], GameState.credits], keep_row)

func is_worth_opening() -> bool:
	return local == "hex" or not GameState.cooler.is_empty()

func choose(id: String) -> void:
	match id:
		"work":
			zone.open_menu(ShopMenu.new(zone, "hex"))
		"sell":
			GameState.sell_cooler()
			GameState.save()
			Audio.play_cue("sell")
			back()
		"gift":
			zone.open_menu(GiftMenu.new(zone, local))
		"leave":
			back()
