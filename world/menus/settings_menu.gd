class_name SettingsMenu
extends WardMenu
# Settings, from the pause menu. Act steps the chosen setting round to its next value, puts it into effect at once
# and saves it; back returns to the pause menu.

const VOLUME_ROWS := {
	"music": "Music",
	"effects": "Sound effects",
	"ambience": "Ambience",
	"voice": "Voices",
}

func open(keep_row := 0) -> void:
	var settings := ward.settings
	var rows := []
	for id in VOLUME_ROWS:
		rows.append({"id": id, "text": VOLUME_ROWS[id], "value": _volume_text(settings.get(id)),
			"desc": "Rain, the engine and the water." if id == "ambience" else ""})
	rows.append({"id": "quality", "text": "Quality", "value": _quality_text(),
		"desc": "Auto uses the lighter Steam Deck preset on an 800-line screen. Fewer shadows and lighter fog."})
	rows.append({"id": "retro", "text": "Retro filter", "value": "ON" if settings.retro_filter else "OFF"})
	rows.append({"id": "crt", "text": "Terminal CRT", "value": GameSettings.CRT_NAMES[settings.crt],
		"desc": "Scanlines on the barge's terminal."})
	rows.append({"id": "rumble", "text": "Rumble", "value": GameSettings.RUMBLE_NAMES[settings.rumble],
		"desc": "How hard the pad shakes on a bite, a run and a catch."})
	rows.append({"id": "easy_reel", "text": "Easy reel", "value": "ON" if settings.easy_reel else "OFF",
		"desc": "The line never snaps, and you get longer to see a fish's run coming."})
	rows.append({"id": "simple_steering", "text": "Simple steering", "value": "ON" if settings.simple_steering else "OFF",
		"desc": "The barge drifts straight where you point instead of steering like a boat."})
	rows.append({"id": "brisk_walk", "text": "Brisk walk", "value": "ON" if settings.brisk_walk else "OFF",
		"desc": "Walk the quays at a quicker pace."})
	rows.append({"id": "back", "text": "Back"})
	show_rows("Settings", rows, UiKit.TEAL, "A  CHANGE", keep_row)

func choose(id: String) -> void:
	var settings := ward.settings
	match id:
		"music", "effects", "ambience", "voice":
			settings.set(id, GameSettings.next_volume(settings.get(id)))
		"quality":
			settings.quality = GameSettings.next_quality(settings.quality)
		"retro":
			settings.retro_filter = not settings.retro_filter
		"crt":
			settings.crt = GameSettings.next_crt(settings.crt)
		"rumble":
			settings.rumble = GameSettings.next_rumble(settings.rumble)
		"easy_reel":
			settings.easy_reel = not settings.easy_reel
		"simple_steering":
			settings.simple_steering = not settings.simple_steering
		"brisk_walk":
			settings.brisk_walk = not settings.brisk_walk
		"back":
			back()
			return
	ward.apply_settings()
	settings.save()
	open(ward.menu.selected)

func back() -> void:
	ward.open_menu(PauseMenu.new(ward), PauseMenu.SETTINGS_ROW)

func _volume_text(level: int) -> String:
	return "OFF" if level == 0 else "%d / %d" % [level, GameSettings.VOLUME_STEPS]

func _quality_text() -> String:
	var settings := ward.settings
	if settings.quality == GameSettings.QUALITY_AUTO:
		return "AUTO (%s)" % ("DECK" if ward.on_a_deck_screen else "HIGH")
	return "STEAM DECK" if settings.quality == GameSettings.QUALITY_DECK else "HIGH"
