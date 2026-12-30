class_name PauseMenu
extends ZoneMenu
# The pause menu: settings, the title and quitting

func open(keep_row := 0) -> void:
	var subtitle := "%s  //  %d CR" % [GameState.clock_text().to_upper(), GameState.credits]
	show_rows("Paused", shown_rows(), UiKit.TEAL, "\n".join([subtitle] + zone.progress()), keep_row)

func shown_rows() -> Array:
	return [
		{"id": "resume", "text": zone.back_to},
		{"id": "settings", "text": "Settings", "desc": "Sound, picture, controls and text."},
		{"id": "title", "text": "Save and go to title"},
		{"id": "quit", "text": "Save and quit"},
	]

func choose(id: String) -> void:
	match id:
		"resume":
			back()
		"settings":
			zone.open_menu(SettingsMenu.new(zone))
		"title":
			GameState.save()
			zone.menu.close()
			zone.fx.cut(zone.go_to_title)
		"quit":
			GameState.save()
			Lifecycle.write("quit from the pause menu")  # quit() sends no close request, so say where it came from
			zone.get_tree().quit()
