class_name ShopMenu
extends ZoneMenu
# A shop's upgrades: Hex's barge work, or the Junk and Joy catalogue

const TITLES := {"hex": ["Barge work", "HEX'S WORKSHOP"], "catalogue": ["Junk and Joy", "JUNK AND JOY DRONES"]}

var shop: String  # hex or catalogue

func _init(menu_zone: Zone, which_shop: String) -> void:
	super(menu_zone)
	shop = which_shop

func open(keep_row := 0) -> void:
	var rows := Upgrades.offers(GameState.upgrades, shop, GameState.credits)
	rows.append({"id": "back", "text": "Back"})
	var accent := UiKit.TEAL if shop == "hex" else UiKit.PINK
	var titles: Array = TITLES[shop]
	var subtitle := ("%s  //  YOU HAVE %d CR" if shop == "hex" else "%s  //  %d CR") % [titles[1], GameState.credits]
	show_rows(titles[0], rows, accent, subtitle, keep_row)

func choose(id: String) -> void:
	if id.begins_with("buy:"):
		_buy(id.trim_prefix("buy:"))
	elif id == "back":
		zone.open_menu(zone.local_menu(shop))

func back() -> void:
	choose("back")

func _buy(upgrade_id: String) -> void:
	var tier := Upgrades.next_tier(GameState.upgrades, upgrade_id)
	var row := zone.menu.selected
	if not GameState.buy(upgrade_id):
		return
	GameState.save()
	Audio.play_cue("buy")
	if tier.has("says"):
		zone.play_dialogue([{"who": HomeTalk.name_of(shop), "text": tier.says}], zone.open_menu.bind(self, row))
	else:
		zone.hud.toast(_sold(tier), 3.5)
		open(row)

func _sold(_tier: Dictionary) -> String:
	return ""
