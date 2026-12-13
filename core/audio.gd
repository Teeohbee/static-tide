extends Node
# The Audio autoload: every sound effect goes through here. Cues are named sounds, rendered once in code by
# SoundKit (some with a few variations); play_cue picks a variation with a little pitch jitter, so repeats don't
# sound mechanical, on the next of a small pool of players. Every Button in the game clicks without knowing about
# Audio. The rain and the music stay in Ambience. Ported from Deadcast's Audio cue manager, with its samples
# swapped for sounds made in code.

const SFX_BUS := "Sfx"
const BUS_NAMES: Array[String] = [SFX_BUS]

# Each cue: the sound SoundKit makes ("chime" with its notes, note length in seconds and loudness, or
# "footstep"), how many variations to render, the bus, the player's volume, and its pitch with how far either
# way a play may wander from it.
const CUES := {
	# Interface
	"ui_move": {"sound": "chime", "notes": [1800.0], "note_length": 0.025, "volume": 0.08,
		"bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.03},
	"ui_select": {"sound": "chime", "notes": [988.0, 1480.0], "note_length": 0.05, "volume": 0.16,
		"bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.02},
	"ui_deny": {"sound": "chime", "notes": [220.0, 196.0], "note_length": 0.06, "volume": 0.16,
		"bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.02},
	# One syllable of a voice, played at the speaker's pitch (see play_voice)
	"voice": {"sound": "chime", "notes": [600.0], "note_length": 0.035, "volume": 0.07,
		"bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.11},
	# Fishing. The tunes stay in tune with the score, so they don't jitter.
	"blip": {"sound": "chime", "notes": [1200.0], "note_length": 0.04, "volume": 0.15,
		"bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.04},
	"bite": {"sound": "chime", "notes": [880.0, 1320.0], "note_length": 0.08, "volume": 0.4,
		"bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.0},
	"catch_fish": {"sound": "chime", "notes": [523.0, 659.0, 784.0, 1047.0], "note_length": 0.1, "volume": 0.35,
		"bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.0},
	"data_catch": {"sound": "chime", "notes": [1568.0, 1047.0, 1568.0, 2093.0], "note_length": 0.06, "volume": 0.25,
		"bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.0},
	"lose": {"sound": "chime", "notes": [392.0, 294.0], "note_length": 0.14, "volume": 0.3,
		"bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.0},
}

const VOICE_BASE_HZ := 600.0  # The voice cue's note; play_voice pitches it to the speaker
const CUE_PLAYER_COUNT := 8
# Ignore a repeat of the same cue inside this window, so two things asking for the same click in one frame
# (a menu opening as a button is pressed) don't stack into one loud click
const MINIMUM_SECONDS_BETWEEN_REPEATS := 0.06
const CUE_HISTORY_LIMIT := 32

# The cues played, oldest first, for tests and debugging
var cue_history: Array[String] = []
var cue_players: Array[AudioStreamPlayer] = []
var last_cue_player: AudioStreamPlayer  # The player the last cue went to, for tests

var _streams_by_cue: Dictionary = {}  # Cue name -> Array of AudioStreamWAV variations
var _next_cue_player_index := 0
var _last_played_seconds_by_cue: Dictionary = {}
# Seconds of frames since Audio started: the repeat guard's clock. It counts frame time rather than the wall
# clock, so a headless test at a fixed frame rate sees the same timing as the game.
var _clock_seconds := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_buses()
	_create_cue_players()
	_render_cues()
	get_tree().node_added.connect(_on_node_added)

func _process(delta: float) -> void:
	_clock_seconds += delta

# --- Public ---

# Plays a named cue. pitch_multiplier moves the whole cue up or down (a voice uses it for the speaker's pitch).
func play_cue(cue_name: String, pitch_multiplier: float = 1.0) -> void:
	if not CUES.has(cue_name):
		push_warning("Audio: unknown cue '%s'" % cue_name)
		return
	if _played_too_recently(cue_name):
		return
	var cue: Dictionary = CUES[cue_name]
	var variations: Array = _streams_by_cue[cue_name]
	var player := _take_next_cue_player()
	player.stream = variations.pick_random()
	player.bus = cue.bus
	player.volume_db = cue.volume_db
	var pitch_variation: float = cue.pitch_variation
	var jittered_pitch: float = cue.pitch + randf_range(-pitch_variation, pitch_variation)
	player.pitch_scale = jittered_pitch * pitch_multiplier
	player.play()
	last_cue_player = player
	_remember_cue(cue_name)

# One syllable of dialogue near the speaker's pitch, in Hz
func play_voice(speaker_pitch_hz: float) -> void:
	play_cue("voice", speaker_pitch_hz / VOICE_BASE_HZ)

# Stops every cue at once, for the end of a test suite (and one day a clean quit). A stopped sound is only tidied
# away by the audio server a moment later, so anything quitting straight after should give it a few frames first
# (see tests/audio_settle.gd).
func silence() -> void:
	for player in cue_players:
		player.stop()

func streams_for_cue(cue_name: String) -> Array:
	return _streams_by_cue.get(cue_name, [])

func clear_cue_history() -> void:
	cue_history.clear()
	_last_played_seconds_by_cue.clear()

# --- Setup ---

func _create_buses() -> void:
	for bus_name in BUS_NAMES:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var new_bus_index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(new_bus_index, bus_name)
		AudioServer.set_bus_send(new_bus_index, "Master")

func _create_cue_players() -> void:
	for player_number in CUE_PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		add_child(player)
		cue_players.append(player)

func _render_cues() -> void:
	for cue_name: String in CUES:
		var cue: Dictionary = CUES[cue_name]
		var variations: Array[AudioStreamWAV] = []
		var variation_count: int = cue.get("variations", 1)
		for variation_number in variation_count:
			variations.append(_render_cue_variation(cue, variation_number))
		_streams_by_cue[cue_name] = variations

func _render_cue_variation(cue: Dictionary, variation_number: int) -> AudioStreamWAV:
	match cue.sound:
		"footstep":
			return SoundKit.footstep(variation_number + 1)
		_:
			return SoundKit.chime(cue.notes, cue.note_length, cue.volume)

# --- Event handlers ---

# Every Button anywhere in the game clicks when pressed, so menus built in code get sound without knowing about
# Audio
func _on_node_added(node: Node) -> void:
	# A button re-enters the tree when it's moved to another parent, so hook it only once
	if node is BaseButton and not (node as BaseButton).pressed.is_connected(_on_button_pressed):
		(node as BaseButton).pressed.connect(_on_button_pressed)

func _on_button_pressed() -> void:
	play_cue("ui_select")

# --- Helpers ---

func _played_too_recently(cue_name: String) -> bool:
	var last_played_seconds: float = _last_played_seconds_by_cue.get(cue_name, -1000.0)
	return _clock_seconds - last_played_seconds < MINIMUM_SECONDS_BETWEEN_REPEATS

func _remember_cue(cue_name: String) -> void:
	_last_played_seconds_by_cue[cue_name] = _clock_seconds
	cue_history.append(cue_name)
	if cue_history.size() > CUE_HISTORY_LIMIT:
		cue_history.remove_at(0)

# Players are taken in turn, skipping any still sounding, so a new cue only cuts one off when all eight are busy
# (and then it cuts off the one started longest ago). Cutting a sound off also leaves its playback for the audio
# server to tidy up, which it can't do if the game quits first.
func _take_next_cue_player() -> AudioStreamPlayer:
	var chosen_index := _next_cue_player_index
	for offset in cue_players.size():
		var candidate_index := (_next_cue_player_index + offset) % cue_players.size()
		if not cue_players[candidate_index].playing:
			chosen_index = candidate_index
			break
	_next_cue_player_index = (chosen_index + 1) % cue_players.size()
	return cue_players[chosen_index]
