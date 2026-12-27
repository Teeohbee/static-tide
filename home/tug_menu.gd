class_name TugMenu
extends CabinMenu
# Your tug at Home's edge: cast off, sleep, and whatever else the cabin has for you

const CATALOGUE_ROW := 2

func catalogue_row() -> int:
	return CATALOGUE_ROW

func open(keep_row := 0) -> void:
	var rows := [
		{"id": "haul", "text": "Head out to Washline", "desc": "Out over the drowned ward till morning, for whatever's on the bed. It takes the whole night."},
		{"id": "rest", "text": _rest_text(), "desc": _rest_description()},
	]
	rows.append({"id": "catalogue", "text": "Order for the tug", "value": shop_value("catalogue"), "desc": "Junk and Joy delivers anything to anywhere, even a tug."})
	rows.append({"id": "close", "text": "Back"})
	show_rows("Your tug", rows, UiKit.AMBER, "MOORED  //  %d CR" % GameState.credits, keep_row)

func _rest_description() -> String:
	if GameState.phase() == Clock.Phase.DAY:
		return "Nap in the cabin until the evening."
	return "Sleep in the cabin until morning, and stay in tonight."
