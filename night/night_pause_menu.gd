class_name NightPauseMenu
extends ZoneMenu
# The pause menu out hauling

func open(keep_row := 0) -> void:
	show_rows("Paused", shown_rows(), UiKit.TEAL, "", keep_row)

func shown_rows() -> Array:
	return [
		{"id": "resume", "text": "Back to the water"},
		{"id": "settings", "text": "Settings", "desc": "Sound, picture, controls and text."},
		{"id": "give_up", "text": "Give up the night", "desc": "You're back at dusk with nothing hauled."},
		{"id": "quit", "text": "Quit", "desc": "Tonight isn't kept: you'll carry on from dusk."},
	]

func choose(id: String) -> void:
	match id:
		"resume":
			back()
		"settings":
			host.open_menu(SettingsMenu.new(host))
		"give_up":
			host.menu.close()
			(host as NightOut)._go_home(false)
		"quit":
			Lifecycle.write("quit from a night's hauling")
			host.get_tree().quit()
