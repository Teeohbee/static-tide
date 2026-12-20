class_name TankMenu
extends WardMenu
# The aquarium: move fish in from the cooler, or let them go

enum Tab { ADD, LET_GO }
const TAB_NAMES := ["ADD", "LET GO"]

var tab_now := Tab.ADD

func open(keep_row := 0) -> void:
	var tabs := "  ".join(TAB_NAMES.map(func(name: String) -> String: return "[%s]" % name if TAB_NAMES.find(name) == tab_now else name))
	show_rows("Aquarium", tab_rows(tab_now), UiKit.TEAL, "%s  ← →  //  %d/%d FISH" % [tabs, GameState.tank.size(), GameState.tank_slots()], keep_row)

func tab(step: int) -> void:
	tab_now = wrapi(tab_now + step, 0, Tab.size()) as Tab
	Audio.play_cue("ui_move")
	open()

static func tab_rows(which: Tab) -> Array:
	var rows := []
	if which == Tab.ADD:
		var room := GameState.tank.size() < GameState.tank_slots()
		for i in GameState.cooler.size():
			var item: Dictionary = GameState.cooler[i]
			rows.append({"id": "stock:%d" % i, "text": FishDb.get_fish(item.id).name, "value": "%.1f KG" % item.weight,
				"enabled": room, "desc": "Into the tank, where you can watch it.", "why": "The tank is full. Let something go first."})
		if rows.is_empty():
			rows.append({"id": "none", "text": "Nothing in the cooler", "enabled": false, "desc": "Catch something to put in the tank."})
	else:
		for i in GameState.tank.size():
			var item: Dictionary = GameState.tank[i]
			rows.append({"id": "free:%d" % i, "text": FishDb.get_fish(item.id).name, "value": "%.1f KG" % item.weight,
				"desc": "Back into the canal it goes."})
		if rows.is_empty():
			rows.append({"id": "none", "text": "The tank is empty", "enabled": false, "desc": "Add a fish from the cooler first."})
	rows.append({"id": "back", "text": "Back"})
	return rows

func choose(id: String) -> void:
	if id.begins_with("stock:") or id.begins_with("free:"):
		var row := ward.menu.selected
		var index := int(id.get_slice(":", 1))
		if id.begins_with("stock:"):
			GameState.stock_tank(index)
		else:
			GameState.release_from_tank(index)
		GameState.save()
		Audio.play_cue("ui_select")
		open(row)
	elif id == "back":
		ward.open_menu(CabinMenu.new(ward), 1)  # The aquarium row

func back() -> void:
	choose("back")
