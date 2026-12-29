class_name ShopMenu
extends ZoneMenu
# A shop's upgrades: Rui's gear, Hex's barge work, or the Junk and Joy catalogue from the cabin

const TITLES := {"rui": ["Tackle and gear", "AUNTIE RUI'S STALL"], "hex": ["Barge work", "HEX'S WORKSHOP"],
	"catalogue": ["Junk and Joy", "CABIN TERMINAL  //  DRONE DELIVERY"]}

var shop: String  # rui, hex or catalogue

func _init(menu_zone: Zone, which_shop: String) -> void:
	super(menu_zone)
	shop = which_shop

func open(keep_row := 0) -> void:
	var rows := Upgrades.offers(GameState.upgrades, shop, GameState.credits)
	rows.append({"id": "back", "text": "Back"})
	var accent := UiKit.TEAL if shop == "hex" else (UiKit.PINK if shop == "catalogue" else UiKit.AMBER)
	var titles: Array = TITLES[shop]
	var subtitle := "%s  //  YOU HAVE %d CR" % [titles[1], GameState.credits]
	if shop == "catalogue":
		subtitle = "JUNK AND JOY DRONES  //  %d CR" % GameState.credits if Parked.is_on else "JUNK AND JOY DRONES  //  COMFORT %d/%d  //  %d CR" % [Upgrades.comfort(GameState.upgrades), Upgrades.comfort_total(), GameState.credits]
	show_rows(titles[0], rows, accent, subtitle, keep_row)

func choose(id: String) -> void:
	if id.begins_with("buy:"):
		_buy(id.trim_prefix("buy:"))
	elif id == "back":
		match shop:
			"rui":
				zone.open_menu(zone.local_menu("rui"), 1)  # Back on the gear row
			"hex":
				zone.open_menu(zone.local_menu("hex"))
			"catalogue":
				var cabin := zone.cabin_menu()
				zone.open_menu(cabin, cabin.catalogue_row())

func back() -> void:
	choose("back")

func _buy(upgrade_id: String) -> void:
	var tier := Upgrades.next_tier(GameState.upgrades, upgrade_id)
	var row := zone.menu.selected
	if not GameState.buy(upgrade_id):
		return
	GameState.save()
	Audio.play_cue("buy")
	var who: String = {"rui": Story.RUI, "hex": Story.HEX}.get(shop, "")
	if who != "" and tier.has("says"):
		zone.play_dialogue([{"who": who, "text": tier.says}], zone.open_menu.bind(self, row))
	else:
		zone.hud.toast(_sold(tier), 3.5)
		open(row)

func _sold(tier: Dictionary) -> String:
	return "%s delivered by drone. It's on the barge." % tier.name
