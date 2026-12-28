class_name MenuHost
extends Node3D
# A place with menus and settings: a zone, or a night out hauling

var settings: GameSettings
var on_a_deck_screen := false
var menu: ChoiceMenu
var current_menu: ZoneMenu  # The menu that's open (see world/menus/), or null
var fx: ScreenFx
var remap_capture: RemapCapture

# --- What each place says for itself ---

# Fishing, the ship log and the terminal, which only the ward still has
func has_old_game() -> bool:
	return false

# Settings that would change nothing here
func settings_left_out() -> Array:
	return [] if has_old_game() else SettingsMenu.OLD_GAME_ROWS

func pause_menu() -> ZoneMenu:
	return null

func tell(_text: String) -> void:
	pass

func _on_menu_shown() -> void:
	pass

# --- Settings ---

func uses_deck_preset() -> bool:
	return GameSettings.uses_deck_preset(settings.quality, on_a_deck_screen)

func apply_settings() -> void:
	Ambience.music_volume_db = Ambience.MUSIC_DB + GameSettings.volume_offset_db(settings.music)
	_set_bus_volume(Audio.SFX_BUS, GameSettings.volume_offset_db(settings.effects))
	_set_bus_volume(Audio.STINGS_BUS, GameSettings.volume_offset_db(settings.effects))
	_set_bus_volume(Audio.VOICE_BUS, GameSettings.volume_offset_db(settings.voice))
	Audio.let_duck(Audio.VOICE_BUS, settings.voice > 0)
	Audio.let_duck(Audio.STINGS_BUS, settings.effects > 0)
	_set_bus_volume(Audio.AMBIENT_BUS, GameSettings.volume_offset_db(settings.ambience))
	Ambience.rain_offset_db = GameSettings.volume_offset_db(settings.ambience)
	Haptics.strength = settings.rumble
	InputRemap.apply(settings.bindings)
	UiKit.text_scale = GameSettings.TEXT_SCALES[settings.text_size]
	fx.set_effects(settings.screen_effects)
	fx.leave_the_picture_alone()
	if DisplayServer.get_name() != "headless":  # Tests run flat out
		Engine.max_fps = GameSettings.frame_cap_fps(settings.frame_cap)

func _set_bus_volume(bus_name: String, volume_db: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, volume_db)

# --- Menus ---

func _add_remap_capture() -> void:
	remap_capture = RemapCapture.new()
	remap_capture.finished.connect(func() -> void:
		if current_menu is RemapMenu:
			(current_menu as RemapMenu).on_captured())
	add_child(remap_capture)

func open_menu(zone_menu: ZoneMenu, keep_row := 0) -> void:
	if current_menu == null:
		Audio.play_cue("menu_open")
	current_menu = zone_menu
	zone_menu.open(keep_row)

func close_menu_and_resume() -> void:
	Audio.play_cue("menu_close")
	menu.close()
	current_menu = null

# Up and down move, left and right turn tabs, act picks, back or pause goes back
func run_the_menu(input: WardInput) -> void:
	if remap_capture.busy():
		if current_menu is RemapMenu:
			(current_menu as RemapMenu).tick()
		return
	if input.just_pressed("move_up"):
		menu.move(-1)
	elif input.just_pressed("move_down"):
		menu.move(1)
	elif input.just_pressed("move_left"):
		current_menu.tab(-1)
	elif input.just_pressed("move_right"):
		current_menu.tab(1)
	elif input.act_pressed:
		menu.pick()
	elif input.just_pressed("back") or input.just_pressed("pause"):
		_close_menu()

# Each menu knows where it goes back to
func _close_menu() -> void:
	if current_menu != null:
		current_menu.back()

func _on_menu_chosen(id: String) -> void:
	if current_menu != null:
		current_menu.choose(id)
