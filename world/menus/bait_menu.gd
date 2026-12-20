class_name BaitMenu
extends WardMenu
# Rui's bait: buying a pack puts it on the hook

func open(keep_row := 0) -> void:
	var rows := bait_rows()
	rows.append({"id": "back", "text": "Back"})
	show_rows("Bait", rows, UiKit.AMBER, "SWITCH BAIT WITH ← → BEFORE YOU CAST  //  %d CR" % GameState.credits, keep_row)

static func bait_rows() -> Array:
	var rows := []
	for id: String in Bait.ORDER:
		if id == Bait.DEFAULT:
			continue
		var info := Bait.info(id)
		var owned: int = GameState.bait.get(id, 0)
		var price := GameState.bait_price(id)
		var have_lure: bool = info.lure and owned > 0
		var label: String = info.name if info.lure else "%s x%d" % [info.name, info.pack]
		var row := {"id": "buy_" + id, "text": label, "value": "OWNED" if have_lure else "%d CR" % price,
			"enabled": not have_lure and GameState.credits >= price,
			"desc": "%s (You have %s.)" % [info.desc, "it" if have_lure else str(owned)]}
		if have_lure:
			row["why"] = "You have it already. %s" % info.desc
		elif GameState.credits < price:
			row["why"] = "%d CR short. %s" % [price - GameState.credits, info.desc]
		rows.append(row)
	return rows

func choose(id: String) -> void:
	if id.begins_with("buy_"):
		var bait := id.trim_prefix("buy_")
		if GameState.buy_bait(bait):
			GameState.current_bait = bait
			GameState.save()
			Audio.play_cue("buy")
			ward.hud.toast("%s on the hook." % Bait.info(bait).name)
		open()
	elif id == "back":
		ward.open_menu(RuiMenu.new(ward))

func back() -> void:
	choose("back")
