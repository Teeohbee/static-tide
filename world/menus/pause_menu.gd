class_name PauseMenu
extends WardMenu
# The pause menu: the fish log, your friends, settings, the title and quitting

const SETTINGS_ROW := 3

func open(keep_row := 0) -> void:
	show_rows("Paused", [
		{"id": "resume", "text": "Back to the water"},
		{"id": "log", "text": "Fish log", "value": "%d/%d" % [GameState.species_caught(), GameState.species_total()]},
		_friends_row(),
		{"id": "settings", "text": "Settings", "desc": "Volumes, quality, the retro filter and the terminal's CRT."},
		{"id": "title", "text": "Save and go to title"},
		{"id": "quit", "text": "Save and quit"},
	], UiKit.TEAL, "%s  //  %d CR" % [GameState.clock_text().to_upper(), GameState.credits], keep_row)

func choose(id: String) -> void:
	match id:
		"resume":
			back()
		"friends":
			open()
		"log":
			ward.menu.close(false)
			ward.current_menu = null
			ward.fish_log.open()
			ward._set_mode(Ward.Mode.LOG)
		"settings":
			ward.open_menu(SettingsMenu.new(ward))
		"title":
			GameState.save()
			ward.menu.close()
			ward.fx.cut(ward.go_to_title)
		"quit":
			GameState.save()
			Lifecycle.write("quit from the pause menu")  # quit() sends no close request, so say where it came from
			ward.get_tree().quit()

# How you stand with the locals
func _friends_row() -> Dictionary:
	var description := "Hearts: Rui %s, Hex %s" % [Locals.heart_text(GameState.friendship.get("rui", 0)), Locals.heart_text(GameState.friendship.get("hex", 0))]
	return {"id": "friends", "text": "Friends", "desc": description}
