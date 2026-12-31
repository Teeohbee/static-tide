extends Node
# Weather, all made in code: the rain as four loops mixed for the weather and where you are (RainMix), the
# storm's thunder (ThunderClock) and a city hum. The sound effects are cues in the Audio autoload, and music has Music.

signal lightning(closeness: float)  # A strike's flash, 0 far to 1 near; its thunder follows by the distance

var indoors := false
var on_water := true  # Aboard the barge rather than ashore (the ward sets it)
var rain := 1.0  # How hard it rains, 0 to 1 (Calendar.RAIN)
var storming := false
var rain_offset_db := 0.0:  # The ambience setting (GameSettings.volume_offset_db); it takes effect at once
	set(value):
		rain_offset_db = value
		var targets := rain_targets_db()
		for layer: String in rain_players:
			rain_players[layer].volume_db = targets[layer]
var rain_players := {}  # RainMix.LAYERS -> player
var hum_player: AudioStreamPlayer
var thunder := ThunderClock.new(Time.get_ticks_usec())
var _rain_task := -1
var _rain_streams := {}
var _gust := 0.0
var _gust_target := 0.0
var rng := RandomNumberGenerator.new()

func _build_weather_bus() -> void:
	if AudioServer.get_bus_index(WEATHER_BUS) >= 0:
		return
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, WEATHER_BUS)
	AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")

# --- The bed: the rain, hum, engine and water, which step back so events have room ---
const BED_TERMINAL_DB := -7.0
const BED_LANDING_DB := -14.0
const BED_FALL_DB_PER_SECOND := 9.0
const BED_RISE_DB_PER_SECOND := 4.0
const LANDING_NEARS := Vector2(0.55, 0.85)  # The share of the line in where the bed starts to fall, and has
const LANDING_HOLD_SECONDS := 2.5  # Past a haul's surfacing beat, or a fish's lift onto the deck
var at_terminal := false  # The ward sets it
var bed_db := 0.0  # Added to everything in the bed; Audio reads it for the engine and the water
var _landing_nearness := 0.0
var _landing_hold_left := 0.0

# --- Levels ---
const WEATHER_BUS := "Weather"  # The rain and the hum, so they duck under voices like the rest
const RAIN_DB := -10.0  # The rain, as mixed; the ambience setting turns it down from here
const RAIN_FADE_DB_PER_SECOND := 20.0
const VOLUME_STEP_DB := 0.25
const GUST_DB := 2.5  # The heavy rain swells and eases by this much
const HUM_DB := -34.0
const HUM_INDOORS_DB := -40.0
const THUNDER_NEAR_DB := -7.5  # The thunder cue turned down for the nearest strike
const THUNDER_FAR_DB := -14.0  # And for the farthest
const SILENT_DB := -60.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_weather_bus()
	# Rendering the loops takes a moment in GDScript, so it runs off the main thread
	_rain_task = WorkerThreadPool.add_task(_render_rain, false, "Render rain")
	for layer: String in RainMix.LAYERS:
		var player := AudioStreamPlayer.new()
		player.volume_db = SILENT_DB
		add_child(player)
		player.bus = WEATHER_BUS
		rain_players[layer] = player
	hum_player = AudioStreamPlayer.new()
	hum_player.stream = SoundKit.hum_loop()
	hum_player.volume_db = HUM_DB
	hum_player.bus = WEATHER_BUS
	add_child(hum_player)
	hum_player.play()

func _exit_tree() -> void:
	if _rain_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_rain_task)
		_rain_task = -1

func _process(delta: float) -> void:
	_process_bed(delta)
	_process_rain(delta)
	for event: Dictionary in thunder.advance(delta, storming):
		if event.kind == "flash":
			lightning.emit(event.closeness)
		else:
			Audio.play_cue("thunder", 1.0, lerpf(THUNDER_FAR_DB, THUNDER_NEAR_DB, event.closeness))
			Haptics.play("thunder", event.closeness)

# --- The bed ---

# Call every frame a catch is on the line, with how much of the line is in (0 to 1); the calls stopping is the landing
func approach_landing(progress: float) -> void:
	_landing_nearness = smoothstep(LANDING_NEARS.x, LANDING_NEARS.y, progress)
	_landing_hold_left = LANDING_HOLD_SECONDS

func _process_bed(delta: float) -> void:
	_landing_hold_left -= delta
	if _landing_hold_left <= 0.0:
		_landing_nearness = 0.0
	var target := lerpf(BED_TERMINAL_DB if at_terminal else 0.0, BED_LANDING_DB, _landing_nearness)
	bed_db = move_toward(bed_db, target, (BED_FALL_DB_PER_SECOND if target < bed_db else BED_RISE_DB_PER_SECOND) * delta)

# --- Rain ---

func _render_rain() -> void:
	var streams := {}
	for layer: String in RainMix.LAYERS:
		streams[layer] = SoundKit.rain_loop(layer)
	_rain_streams = streams

func place() -> RainMix.Place:
	if indoors:
		return RainMix.Place.INDOORS
	return RainMix.Place.WATER if on_water else RainMix.Place.STREET

# Today's weather (Calendar.WEATHERS): how hard it rains, and whether there's a storm
func set_weather(weather: String) -> void:
	rain = Calendar.RAIN.get(weather, 1.0)
	storming = weather == "storm"

# Where each rain layer should sit right now, with the ambience setting applied
func rain_targets_db() -> Dictionary:
	var targets := RainMix.layers_db(rain, place())
	for layer: String in targets:
		if targets[layer] > SILENT_DB:
			targets[layer] += RAIN_DB + rain_offset_db + bed_db + Audio.hushed_weather_db() + (_gust if layer == "heavy" else 0.0)
	return targets

func loudest_rain_db() -> float:
	var loudest := SILENT_DB
	for player: AudioStreamPlayer in rain_players.values():
		if player.playing:
			loudest = maxf(loudest, player.volume_db)
	return loudest

func _process_rain(delta: float) -> void:
	if _rain_task >= 0 and WorkerThreadPool.is_task_completed(_rain_task):
		WorkerThreadPool.wait_for_task_completion(_rain_task)
		_rain_task = -1
		for layer: String in RainMix.LAYERS:
			var player: AudioStreamPlayer = rain_players[layer]
			player.stream = _rain_streams[layer]
			player.play(rng.randf_range(0.0, player.stream.get_length()))
		_rain_streams = {}
	if absf(_gust - _gust_target) < 0.05:
		_gust_target = rng.randf_range(-GUST_DB, GUST_DB)
	_gust = move_toward(_gust, _gust_target, delta * 0.4)
	var targets := rain_targets_db()
	for layer: String in RainMix.LAYERS:
		var player: AudioStreamPlayer = rain_players[layer]
		_set_volume(player, move_toward(player.volume_db, targets[layer], maxf(delta * RAIN_FADE_DB_PER_SECOND, VOLUME_STEP_DB)))
	_set_volume(hum_player, (HUM_INDOORS_DB if indoors else HUM_DB) + rain_offset_db + bed_db + Audio.hushed_weather_db())

# A playing player's volume reaches the audio server through a lock it shares with the mixer, so it's only
# touched when it has moved by enough to hear
func _set_volume(player: AudioStreamPlayer, db: float) -> void:
	if absf(player.volume_db - db) >= VOLUME_STEP_DB:
		player.volume_db = db

# --- Indoors ---

# Under a roof the rain drops to a patter, and the barge and the canal (in Audio) drop away
func set_indoors(on: bool) -> void:
	Audio.set_indoors(on)
	indoors = on
