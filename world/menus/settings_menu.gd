class_name SettingsMenu
extends ZoneMenu
# Settings, from the pause menu, in four tabs (← →). Act steps the chosen setting round to its next value, puts it
# into effect at once and saves it; back returns to the pause menu.

const VOLUME_ROWS := {
	"music": "Music",
	"effects": "Sound effects",
	"ambience": "Ambience",
	"voice": "Voices",
}

enum Group { SOUND, DISPLAY, CONTROLS, ACCESSIBILITY }
const GROUP_NAMES := ["SOUND", "DISPLAY", "CONTROLS", "ACCESSIBILITY"]

const OLD_GAME_ROWS := ["crt", "reel_toggle", "easy_reel", "spot_outlines"]

var group := Group.SOUND

func open(keep_row := 0) -> void:
	var tabs := "  ".join(GROUP_NAMES.map(func(name: String) -> String: return "[%s]" % name if GROUP_NAMES.find(name) == group else name))
	show_rows("Settings", shown_rows(), UiKit.TEAL, "%s  ← →" % tabs, keep_row)

func shown_rows() -> Array:
	var left_out := host.settings_left_out()
	return group_rows(group, host.settings, host.on_a_deck_screen).filter(func(row: Dictionary) -> bool: return row.id not in left_out)

func tab(step: int) -> void:
	group = wrapi(group + step, 0, Group.size()) as Group
	Audio.play_cue("ui_move")
	open()

static func group_rows(which: Group, settings: GameSettings, deck_screen: bool) -> Array:
	var rows := []
	match which:
		Group.SOUND:
			for id: String in VOLUME_ROWS:
				rows.append({"id": id, "text": VOLUME_ROWS[id], "value": _volume_text(settings.get(id)),
					"desc": "Rain, the engine and the water." if id == "ambience" else ""})
		Group.DISPLAY:
			rows.append({"id": "quality", "text": "Quality", "value": _quality_text(settings, deck_screen),
				"desc": "Auto uses the lighter Steam Deck preset on an 800-line screen. Fewer shadows and lighter fog."})
			rows.append({"id": "frame_cap", "text": "Frame cap", "value": _frame_cap_text(settings),
				"desc": "A lower cap saves the Deck's battery. Auto leaves it to the screen's refresh."})
			rows.append({"id": "retro", "text": "Retro filter", "value": _on(settings.retro_filter),
				"desc": "Coarse pixels over the ward, as on an old screen."})
			rows.append({"id": "ink_on_people", "text": "Outlines on people", "value": _on(settings.ink_on_people),
				"desc": "Draws people with the ward's ink lines, or leaves them clean."})
			rows.append({"id": "crt", "text": "Terminal CRT", "value": GameSettings.CRT_NAMES[settings.crt],
				"desc": "Scanlines on the barge's terminal."})
		Group.CONTROLS:
			rows.append({"id": "rumble", "text": "Rumble", "value": GameSettings.RUMBLE_NAMES[settings.rumble],
				"desc": "How hard the pad shakes."})
			rows.append({"id": "winch_toggle", "text": "Winch", "value": "TOGGLE" if settings.winch_toggle else "HOLD",
				"desc": "Toggle: press once to start the winch and again to stop it, so you needn't hold it down."})
			rows.append({"id": "reel_toggle", "text": "Reel", "value": "TOGGLE" if settings.reel_toggle else "HOLD",
				"desc": "Toggle: press once to start reeling and again to stop it, so you needn't hold it down."})
			rows.append({"id": "invert_y", "text": "Invert Y", "value": _on(settings.invert_y),
				"desc": "Push the right stick up to look down, and down to look up."})
			rows.append({"id": "remap", "text": "Buttons and keys", "desc": "Move any action to another button or key."})
		Group.ACCESSIBILITY:
			rows.append({"id": "text_size", "text": "Text size", "value": GameSettings.TEXT_SIZE_NAMES[settings.text_size],
				"desc": "Menus and conversations."})
			rows.append({"id": "screen_effects", "text": "Screen effects", "value": GameSettings.EFFECT_NAMES[settings.screen_effects],
				"desc": "Reduced drops the glitches, colour fringe and grain. Off also makes cuts a plain fade."})
			rows.append({"id": "text_speed", "text": "Text speed", "value": GameSettings.TEXT_SPEED_NAMES[settings.text_speed]})
			rows.append({"id": "easy_reel", "text": "Easy reel", "value": _on(settings.easy_reel),
				"desc": "The line never snaps, and you get longer to see a fish's run coming."})
			rows.append({"id": "brisk_walk", "text": "Brisk walk", "value": _on(settings.brisk_walk),
				"desc": "Walk at a quicker pace."})
			rows.append({"id": "spot_outlines", "text": "Spot outlines", "value": _on(settings.spot_outlines),
				"desc": "Draws a ring of light on the water round each fishing spot."})
	rows.append({"id": "back", "text": "Back"})
	return rows

func choose(id: String) -> void:
	var settings := host.settings
	match id:
		"music", "effects", "ambience", "voice":
			settings.set(id, GameSettings.next_volume(settings.get(id)))
		"quality":
			settings.quality = GameSettings.next_quality(settings.quality)
		"retro":
			settings.retro_filter = not settings.retro_filter
		"ink_on_people":
			settings.ink_on_people = not settings.ink_on_people
		"crt":
			settings.crt = GameSettings.next_crt(settings.crt)
		"rumble":
			settings.rumble = GameSettings.next_rumble(settings.rumble)
		"winch_toggle":
			settings.winch_toggle = not settings.winch_toggle
		"reel_toggle":
			settings.reel_toggle = not settings.reel_toggle
		"invert_y":
			settings.invert_y = not settings.invert_y
		"text_size":
			settings.text_size = GameSettings.next_step(settings.text_size, GameSettings.TEXT_SCALES.size())
		"screen_effects":
			settings.screen_effects = GameSettings.next_step(settings.screen_effects, GameSettings.EFFECT_NAMES.size())
		"text_speed":
			settings.text_speed = GameSettings.next_step(settings.text_speed, GameSettings.TEXT_SPEEDS.size())
		"frame_cap":
			settings.frame_cap = GameSettings.next_step(settings.frame_cap, GameSettings.FRAME_CAPS.size(), GameSettings.FRAME_CAP_AUTO)
		"easy_reel":
			settings.easy_reel = not settings.easy_reel
		"brisk_walk":
			settings.brisk_walk = not settings.brisk_walk
		"spot_outlines":
			settings.spot_outlines = not settings.spot_outlines
		"remap":
			host.open_menu(RemapMenu.new(host))
			return
		"back":
			back()
			return
	host.apply_settings()
	settings.save()
	open(host.menu.selected)

func back() -> void:
	var pause := host.pause_menu()
	host.open_menu(pause, row_of("settings", pause.shown_rows()))

static func _on(on: bool) -> String:
	return "ON" if on else "OFF"

static func _volume_text(level: int) -> String:
	return "OFF" if level == 0 else "%d / %d" % [level, GameSettings.VOLUME_STEPS]

static func _quality_text(settings: GameSettings, deck_screen: bool) -> String:
	if settings.quality == GameSettings.QUALITY_AUTO:
		return "AUTO (%s)" % ("DECK" if deck_screen else "HIGH")
	return "STEAM DECK" if settings.quality == GameSettings.QUALITY_DECK else "HIGH"

static func _frame_cap_text(settings: GameSettings) -> String:
	if settings.frame_cap == GameSettings.FRAME_CAP_AUTO:
		return "AUTO (VSYNC)"
	var fps := GameSettings.frame_cap_fps(settings.frame_cap)
	return "UNCAPPED" if fps == 0 else "%d FPS" % fps
