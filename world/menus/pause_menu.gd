class_name PauseMenu
extends ZoneMenu
# The pause menu: settings, the title and quitting, with the ship log and your friends where there are any

func open(keep_row := 0) -> void:
	var subtitle := "%s  //  %d CR" % [GameState.clock_text().to_upper(), GameState.credits]
	show_rows("Paused", shown_rows(), UiKit.TEAL, "\n".join([subtitle] + zone.progress()), keep_row)

func shown_rows() -> Array:
	var made := [{"id": "resume", "text": zone.back_to}]
	if zone.has_old_game():
		made.append({"id": "log", "text": "Ship log", "desc": "Your jobs, the records you've landed and the fish you've met."})
		made.append(_friends_row())
	made.append_array([
		{"id": "settings", "text": "Settings", "desc": "Sound, picture, controls and text."},
		{"id": "title", "text": "Save and go to title"},
		{"id": "quit", "text": "Save and quit"},
	])
	return made

func choose(id: String) -> void:
	match id:
		"resume":
			back()
		"friends":
			open()
		"log":
			zone.menu.close(false)
			zone.current_menu = null
			zone.open_log()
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

# How you stand with the locals
func _friends_row() -> Dictionary:
	var description := "Hearts: Rui %s, Hex %s" % [Locals.heart_text(GameState.friendship.get("rui", 0)), Locals.heart_text(GameState.friendship.get("hex", 0))]
	return {"id": "friends", "text": "Friends", "desc": description}
