class_name MenuMode
extends ZoneMode
# A menu (see world/menus/)

func process(_delta: float, input: WardInput) -> void:
	zone.run_the_menu(input)
