extends Node
# The Audio autoload: every sound effect goes through here. Cues are named sounds, rendered once in code by
# SoundKit or loaded from audio/ (some with a few variations); play_cue picks a variation with a little pitch
# jitter, so repeats don't sound mechanical, on the next of a small pool of players. Every Button in the game
# clicks without knowing about Audio, and every Walker's footfall steps. While a Barge is running, the
# engine she's fitted with plays and the water runs along her hull (TugSound). hold_cue keeps a loop going, such as
# the winch's. The rain and the music stay in Ambience. Ported from Deadcast's Audio cue manager.

const SFX_BUS := "Sfx"
const AMBIENT_BUS := "Ambient"  # The engine and the water, under everything
const VOICE_BUS := "Voice"
const STINGS_BUS := "Stings"  # What a find turns out to be, story beats: the music and ambience duck under these and voices
const BUS_NAMES: Array[String] = [SFX_BUS, AMBIENT_BUS, VOICE_BUS, STINGS_BUS]
# Each key bus's threshold, by measuring: a voice pulls the mix down 12 dB at its deepest, a find 9-15 and 5-6 on average
const DUCK_THRESHOLD_DB := {VOICE_BUS: -45.0, STINGS_BUS: -22.0}
const DUCK_RATIO := 2.0
const DUCK_RELEASE_MS := 400.0

# Each cue has a bus, a volume, and a pitch with how far either way a play may wander from it. Its sound is one of:
#   "sound"   made by SoundKit, with what that needs (a chime's notes, say) and how many "variations" to render
#   "files"   in audio/, each of them a variation
#   "layers"  loops in audio/ that play together, for a player of their own: these have only a bus
# "waits": true is for a long one that belongs to the night: it stops while the game is held, and ends with the scene
# "from" is the side one comes from, -1 left to 1 right, until place_cue moves it. It gets a bus of its own name, which feeds its "bus"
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
		"bus": VOICE_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.11},
	# Trade and visits: the till, a coin, a present, the shop door, a menu's swish in and out
	"sell": {"sound": "register", "bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.02},
	"buy": {"sound": "coin", "bus": SFX_BUS, "volume_db": -8.0, "pitch": 1.0, "pitch_variation": 0.04},
	"gift": {"sound": "gift", "bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.0},
	"door": {"sound": "door", "bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.05},
	"menu_open": {"sound": "noise_burst", "filter_hz": 2200.0, "attack": 0.05, "decay": 0.14,
		"bus": SFX_BUS, "volume_db": -14.0, "pitch": 1.0, "pitch_variation": 0.04},
	"menu_close": {"sound": "noise_burst", "filter_hz": 1200.0, "attack": 0.02, "decay": 0.14,
		"bus": SFX_BUS, "volume_db": -14.0, "pitch": 1.0, "pitch_variation": 0.04},
	# A small change of place: going ashore, boarding, a door (under ScreenFx.blink)
	"swell": {"sound": "noise_burst", "filter_hz": 520.0, "attack": 0.12, "decay": 0.22,
		"bus": SFX_BUS, "volume_db": -16.0, "pitch": 1.0, "pitch_variation": 0.04},
	# The hull meeting a quay
	"hull_bump": {"sound": "hull_bump", "bus": SFX_BUS, "volume_db": -6.0, "pitch": 1.0, "pitch_variation": 0.08},
	# The signs coming on at dusk
	"drone_drops": {"sound": "drone_drops", "bus": STINGS_BUS, "volume_db": -9.0, "pitch": 1.0, "pitch_variation": 0.03},
	"sign_lights": {"sound": "sign_lights", "bus": STINGS_BUS, "volume_db": -8.0, "pitch": 1.0, "pitch_variation": 0.0},
	"neon_buzz": {"sound": "buzz_up", "bus": AMBIENT_BUS, "volume_db": -10.0, "pitch": 1.0, "pitch_variation": 0.0},
	# A storm (Ambience plays it as each strike's thunder arrives, quieter the farther off)
	"thunder": {"sound": "thunder", "bus": AMBIENT_BUS, "volume_db": -2.0, "pitch": 1.0, "pitch_variation": 0.12},
	# The deck's sonar, out at sea
	"sonar_ping": {"sound": "chime", "notes": [1150.0], "note_length": 0.12, "volume": 0.05,
		"bus": SFX_BUS, "volume_db": -14.0, "pitch": 1.0, "pitch_variation": 0.0},
	# Hauling: the line going down, a hold on something, pulling it out of the silt and putting it back
	"lower_swing": {"files": ["lower-swing"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	"lower_ratchet": {"files": ["lower-ratchet"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	"lower_cable": {"files": ["lower-cable"], "waits": true, "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"lower_plip": {"files": ["lower-plip-1", "lower-plip-2", "lower-plip-3"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"lower_bed": {"files": ["lower-bed"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"hook_bite": {"files": ["hook-bite-1", "hook-bite-2"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	"silt_free": {"files": ["silt-free-1", "silt-free-2", "silt-free-3"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.04},
	"set_down": {"files": ["set-down-1", "set-down-2"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.04},
	# The winch and the cable: a growl and a click for each winch you can buy
	"winch_growl_old": {"layers": ["winch-growl-1"], "bus": SFX_BUS},
	"winch_growl_rebuilt": {"layers": ["winch-growl-2"], "bus": SFX_BUS},
	"winch_growl_tram": {"layers": ["winch-growl-3"], "bus": SFX_BUS},
	"winch_click_old": {"files": ["winch-click-1-1", "winch-click-1-2", "winch-click-1-3"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	"winch_click_rebuilt": {"files": ["winch-click-2-1", "winch-click-2-2", "winch-click-2-3"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	"winch_click_tram": {"files": ["winch-click-3-1", "winch-click-3-2", "winch-click-3-3"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	# The brake: ticking as it holds, whirring as it slips, and catching as you lift again
	"brake_tick": {"files": ["brake-tick-1", "brake-tick-2", "brake-tick-3"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.02},
	"brake_whirr": {"layers": ["brake-whirr"], "bus": SFX_BUS},
	"brake_catch": {"files": ["brake-catch-1", "brake-catch-2"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	"brake_catch_soft": {"files": ["brake-catch-1", "brake-catch-2"], "bus": SFX_BUS, "volume_db": -5.0, "pitch": 1.0, "pitch_variation": 0.03},
	"cable_strain": {"layers": ["cable-strain"], "bus": SFX_BUS},
	"silt_strain": {"layers": ["silt-strain"], "bus": SFX_BUS},
	# Knocks: a thud with a crack over it, longer the more it cost, or a clean ring when it cost nothing
	"bump": {"files": ["bump-1", "bump-2", "bump-3", "bump-4", "bump-5"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.04},
	"bump_soft": {"files": ["bump-1", "bump-2", "bump-3", "bump-4", "bump-5"], "bus": SFX_BUS, "volume_db": -2.5, "pitch": 1.0, "pitch_variation": 0.04},
	"bump_safe": {"files": ["bump-safe-1", "bump-safe-2"], "bus": SFX_BUS, "volume_db": -2.0, "pitch": 1.0, "pitch_variation": 0.02},
	"scrape": {"files": ["scrape-1", "scrape-2", "scrape-3", "scrape-4"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"crack_metal_1": {"files": ["crack-metal-1"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"crack_metal_2": {"files": ["crack-metal-2"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"crack_metal_3": {"files": ["crack-metal-3"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"crack_wood_1": {"files": ["crack-wood-1"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"crack_wood_2": {"files": ["crack-wood-2"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"crack_wood_3": {"files": ["crack-wood-3"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"crack_glass_1": {"files": ["crack-glass-1"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"crack_glass_2": {"files": ["crack-glass-2"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	"crack_glass_3": {"files": ["crack-glass-3"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.05},
	# The next gap: ticks from the end that would catch, a note when it's lined up, and the cable when it'll never fit
	"gap_tick_left": {"files": ["gap-tick-1", "gap-tick-2", "gap-tick-3"], "from": -0.8, "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"gap_tick_right": {"files": ["gap-tick-1", "gap-tick-2", "gap-tick-3"], "from": 0.8, "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"gap_lined_up": {"files": ["gap-lined-up"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"gap_groan": {"files": ["gap-groan-1", "gap-groan-2"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	# Finding your way: still water, the line ready to go down, and the buoy
	"still_hum": {"layers": ["still-hum"], "bus": SFX_BUS},
	"still_ready": {"files": ["still-ready"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"buoy_bell": {"files": ["buoy-bell-1", "buoy-bell-2", "buoy-bell-3"], "from": 0.0, "waits": true, "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	# Up and out of the water, what it turned out to be, and onto the foredeck
	"surface_rise": {"files": ["surface-rise"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	"surface_light": {"files": ["surface-light"], "waits": true, "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.02},
	"surface_mid": {"files": ["surface-mid"], "waits": true, "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.02},
	"surface_heavy": {"files": ["surface-heavy"], "waits": true, "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.02},
	"surface_drips": {"layers": ["surface-drips"], "bus": SFX_BUS},
	"found_salvage": {"files": ["sting-salvage-1", "sting-salvage-2", "sting-salvage-3", "sting-salvage-4", "sting-salvage-5"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_rui": {"files": ["sting-lost-rui"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_hex": {"files": ["sting-lost-hex"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_pell": {"files": ["sting-lost-pell"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_bo": {"files": ["sting-lost-bo"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_yuki": {"files": ["sting-lost-yuki"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_ines": {"files": ["sting-lost-ines"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_moon": {"files": ["sting-sign-moon"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_bath": {"files": ["sting-sign-bath"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_open": {"files": ["sting-sign-open"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_cat": {"files": ["sting-sign-cat"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_peach": {"files": ["sting-sign-peach"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"found_swallow": {"files": ["sting-sign-swallow"], "waits": true, "bus": STINGS_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.0},
	"stow_light": {"files": ["stow-light"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	"stow_mid": {"files": ["stow-mid"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	"stow_heavy": {"files": ["stow-heavy"], "bus": SFX_BUS, "volume_db": 0.0, "pitch": 1.0, "pitch_variation": 0.03},
	# Ashore
	"footstep": {"sound": "footstep", "variations": 4,
		"bus": SFX_BUS, "volume_db": -10.0, "pitch": 1.0, "pitch_variation": 0.08},
	"footstep_dry": {"sound": "footstep_dry", "variations": 4,  # Indoors: the same step without the splash
		"bus": SFX_BUS, "volume_db": -11.0, "pitch": 1.0, "pitch_variation": 0.08},
	# Loops in layers, which play together and are turned up and down one by one
	"engine_rusty": {"layers": ["engine-rusty-1", "engine-rusty-2", "engine-rusty-3", "engine-rusty-4"], "bus": AMBIENT_BUS},
	"engine_diesel": {"layers": ["engine-diesel-1", "engine-diesel-2", "engine-diesel-3", "engine-diesel-4"], "bus": AMBIENT_BUS},
	"engine_electric": {"layers": ["engine-electric-1", "engine-electric-2", "engine-electric-3", "engine-electric-4"], "bus": AMBIENT_BUS},
	"hull_water": {"layers": ["hull-wash", "hull-laps"], "bus": AMBIENT_BUS},
}
const FILES := "res://audio/%s.ogg"

const VOICE_BASE_HZ := 600.0  # The voice cue's note; play_voice pitches it to the speaker
const CUE_PLAYER_COUNT := 8
# Ignore a repeat of the same cue inside this window, so two things asking for the same click in one frame
# (a menu opening as a button is pressed) don't stack into one loud click
const MINIMUM_SECONDS_BETWEEN_REPEATS := 0.06
const CUE_HISTORY_LIMIT := 32
const CUT_DB_PER_SECOND := 240.0  # How fast stop_cue fades one out

const CLEAR_HZ := 20000.0  # What a placed cue is dulled above, unless told otherwise
const PLACE_STEPS := Vector2(0.05, 100.0)  # How far over and how many hertz at a time a cue is moved
const SILENT_DB := -60.0
const INDOORS_DUCK_DB := 14.0  # Inside Rui's shop the barge and the canal are out of earshot, nearly
# The loops glide to where they should be rather than jumping, in decibels and pitch a second
const LOOP_FADE_DB_PER_SECOND := 40.0
const LOOP_PITCH_PER_SECOND := 1.5
const LOOP_PITCH_STEP := 0.003  # 7 cents at the slowest loop, about the least an ear can tell
# A held loop fades out this long after the last hold_cue. Then it's out within a quarter of a second
const HOLD_FEED_SECONDS := 0.15
const HELD_FADE_DB_PER_SECOND := 240.0
const HELD_PITCH_PER_SECOND := 6.0

# How far each part of the sea drops as it hushes, in decibels
const HUSHED_WATER_DB := -16.0
const HUSHED_ENGINE_DB := -4.5
const HUSHED_WEATHER_DB := -9.0
const HUSHES_IN := 1.0  # Seconds, there or back

# One of the loops hold_cue plays
class HeldLoop:
	var player: AudioStreamPlayer
	var volume_db := SILENT_DB
	var pitch := 1.0
	var fed := 0.0  # Seconds until it fades unless it's held again

# The cues played, oldest first, for tests and debugging
var cue_history: Array[String] = []
var cue_players: Array[AudioStreamPlayer] = []
var last_cue_player: AudioStreamPlayer  # The player the last cue went to, for tests
var tracked_barge: Barge  # The barge whose engine and water we hear, or null when there isn't one
var tug := TugSound.new()
var engine_player: AudioStreamPlayer
var engine_cue := ""  # What it's playing
var water_player: AudioStreamPlayer
var indoors := false
var hushed := 0.0  # How hushed the sea is, gliding to what hush_the_sea asked for

var _hush := 0.0
var _hush_fed := 0.0  # Seconds until the sea comes back unless it's hushed again
var _glides := {}  # Loop player -> where its volume (x) and pitch (y) have glided to
var _streams_by_cue: Dictionary = {}  # Cue name -> Array of variations
var _last_variation := {}  # Cue name -> the stream it played last
var _cue_on := {}  # Cue player -> the cue it last played
var _cut: Array[AudioStreamPlayer] = []  # Fading out before their end
var _held := {}  # Cue name -> its HeldLoop, once it's been wanted
var _next_cue_player_index := 0
var _last_played_seconds_by_cue: Dictionary = {}
# Seconds of frames since Audio started: the repeat guard's clock. It counts frame time rather than the wall
# clock, so a headless test at a fixed frame rate sees the same timing as the game.
var _clock_seconds := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_buses()
	_create_cue_players()
	_create_loop_players()
	_render_cues()
	get_tree().node_added.connect(_on_node_added)

func _process(delta: float) -> void:
	_clock_seconds += delta
	_update_cues(delta)
	_update_held(delta)
	_update_hush(delta)
	_update_tug(delta)

# --- Public ---

# Plays a named cue. pitch_multiplier moves the whole cue up or down (a voice uses it for the speaker's pitch).
func play_cue(cue_name: String, pitch_multiplier: float = 1.0, volume_offset_db: float = 0.0) -> void:
	if not CUES.has(cue_name):
		push_warning("Audio: unknown cue '%s'" % cue_name)
		return
	if CUES[cue_name].has("layers"):
		push_warning("Audio: '%s' is a loop, not a cue to play" % cue_name)
		return
	if _played_too_recently(cue_name):
		return
	var cue: Dictionary = CUES[cue_name]
	var player := _take_next_cue_player()
	_cut.erase(player)
	_cue_on[player] = cue_name
	player.stream_paused = false
	player.stream = _pick_variation(cue_name)
	player.bus = cue_name if cue.has("from") else cue.bus
	player.volume_db = cue.volume_db + volume_offset_db - _louder_from(side_of(cue_name))
	var pitch_variation: float = cue.pitch_variation
	var jittered_pitch: float = cue.pitch + randf_range(-pitch_variation, pitch_variation)
	player.pitch_scale = jittered_pitch * pitch_multiplier
	player.play()
	last_cue_player = player
	_remember_cue(cue_name)

# Moves where a placed cue comes from, and what it's dulled above. The panner slides there, so do it before a play and not with it
func place_cue(cue_name: String, side: float, dulled_above_hz := CLEAR_HZ) -> void:
	var panner := _panner(cue_name)
	if panner == null:
		push_warning("Audio: '%s' isn't a placed cue" % cue_name)
		return
	var dull := AudioServer.get_bus_effect(AudioServer.get_bus_index(cue_name), 0) as AudioEffectLowPassFilter
	var pan := snappedf(side, PLACE_STEPS.x)
	var cutoff := snappedf(dulled_above_hz, PLACE_STEPS.y)
	if not is_equal_approx(panner.pan, pan):
		panner.pan = pan
	if not is_equal_approx(dull.cutoff_hz, cutoff):
		dull.cutoff_hz = cutoff

func side_of(cue_name: String) -> float:
	var panner := _panner(cue_name)
	return panner.pan if panner != null else 0.0

func _panner(cue_name: String) -> AudioEffectPanner:
	return AudioServer.get_bus_effect(AudioServer.get_bus_index(cue_name), 1) as AudioEffectPanner if CUES.get(cue_name, {}).has("from") else null

# The panner moves one speaker's share to the other, so left and right together get louder and mono stays the same
static func _louder_from(side: float) -> float:
	return linear_to_db(sqrt(1.0 + side * side))

# Fades a cue out before its end, wherever it's playing
func stop_cue(cue_name: String) -> void:
	for player in cue_players:
		if _cue_on.get(player) != cue_name or player in _cut:
			continue
		if player.stream_paused:
			_end(player)
		elif player.playing:
			_cut.append(player)

func is_cue_playing(cue_name: String) -> bool:
	return cue_players.any(func(player: AudioStreamPlayer) -> bool: return _cue_on.get(player) == cue_name and player.playing and player not in _cut)

# Plays a loop at amount (0 to 1) of its loudness. Call it every frame it should last
func hold_cue(cue_name: String, amount: float, pitch := 1.0) -> void:
	if not CUES.get(cue_name, {}).has("layers"):
		push_warning("Audio: '%s' isn't a loop to hold" % cue_name)
		return
	if not _held.has(cue_name):
		var made := HeldLoop.new()
		made.player = _make_loop_player(CUES[cue_name].bus)
		_held[cue_name] = made
	var held: HeldLoop = _held[cue_name]
	held.volume_db = maxf(linear_to_db(clampf(amount, 0.0, 1.0)), SILENT_DB)
	held.pitch = pitch
	held.fed = HOLD_FEED_SECONDS
	if not held.player.playing and held.volume_db > SILENT_DB:
		var stream: AudioStreamSynchronized = streams_for_cue(cue_name)[0]
		stream.set_sync_stream_volume(0, 0.0)
		held.player.pitch_scale = pitch
		_start_loop(held.player, stream)

func is_holding(cue_name: String) -> bool:
	return _held.has(cue_name) and (_held[cue_name] as HeldLoop).player.playing

func held_cues() -> Array:
	return _held.keys().filter(is_holding)

# Quietens the hull water, the engine and the weather, from 0 not at all to 1. Call it every frame it should last
func hush_the_sea(amount: float) -> void:
	_hush = clampf(amount, 0.0, 1.0)
	_hush_fed = HOLD_FEED_SECONDS

func hushed_weather_db() -> float:
	return HUSHED_WEATHER_DB * hushed

# One syllable of dialogue near the speaker's pitch, in Hz
func play_voice(speaker_pitch_hz: float) -> void:
	play_cue("voice", speaker_pitch_hz / VOICE_BASE_HZ)

# Stops every cue and loop at once, for the end of a test suite (and one day a clean quit). The barge's loops
# start again when a barge next enters the tree. A stopped sound is only tidied away by the audio server a moment
# later, so anything quitting straight after should give it a few frames first (see tests/audio_settle.gd).
func silence() -> void:
	tracked_barge = null
	for player in cue_players:
		_end(player)
	for held: HeldLoop in _held.values():
		held.player.stop()
	engine_player.stop()
	water_player.stop()

# Under a roof the barge and the canal drop away
func set_indoors(on: bool) -> void:
	indoors = on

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
	for cue_name: String in CUES:
		if CUES[cue_name].has("from"):
			_create_placed_bus(cue_name, CUES[cue_name])
	for ducked: String in [AMBIENT_BUS, Ambience.MUSIC_BUS, Ambience.WEATHER_BUS]:
		_duck_under(ducked, DUCK_THRESHOLD_DB.keys())

func _create_placed_bus(cue_name: String, cue: Dictionary) -> void:
	if AudioServer.get_bus_index(cue_name) != -1:
		return
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, cue_name)
	AudioServer.set_bus_send(bus, cue.bus)
	var dull := AudioEffectLowPassFilter.new()
	dull.cutoff_hz = CLEAR_HZ
	AudioServer.add_bus_effect(bus, dull)
	var panner := AudioEffectPanner.new()
	panner.pan = cue.from
	AudioServer.add_bus_effect(bus, panner)

# A muted key bus still feeds its compressors, so it stops ducking until it's heard again
func let_duck(key_bus: String, on: bool) -> void:
	for ducked: String in [AMBIENT_BUS, Ambience.MUSIC_BUS, Ambience.WEATHER_BUS]:
		var bus := AudioServer.get_bus_index(ducked)
		for i in AudioServer.get_bus_effect_count(bus):
			var effect := AudioServer.get_bus_effect(bus, i)
			if effect is AudioEffectCompressor and str(effect.sidechain) == key_bus:
				AudioServer.set_bus_effect_enabled(bus, i, on)

func _duck_under(bus_name: String, keys: Array) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectCompressor:
			return
	for key: String in keys:
		var duck := AudioEffectCompressor.new()
		duck.sidechain = key
		duck.threshold = DUCK_THRESHOLD_DB[key]
		duck.ratio = DUCK_RATIO
		duck.attack_us = 2000.0
		duck.release_ms = DUCK_RELEASE_MS
		AudioServer.add_bus_effect(bus, duck, 0)

func _create_cue_players() -> void:
	for player_number in CUE_PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		add_child(player)
		cue_players.append(player)

func _create_loop_players() -> void:
	engine_player = _make_loop_player(AMBIENT_BUS)
	water_player = _make_loop_player(AMBIENT_BUS)

func _make_loop_player(bus_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus_name
	player.volume_db = SILENT_DB
	add_child(player)
	return player

func _render_cues() -> void:
	for cue_name: String in CUES:
		_streams_by_cue[cue_name] = streams_of(CUES[cue_name])

func streams_of(cue: Dictionary) -> Array[AudioStream]:
	var streams: Array[AudioStream] = []
	if cue.has("layers"):
		streams.append(_layered(cue.layers))
	elif cue.has("files"):
		for file: String in cue.files:
			streams.append(load(FILES % file))
	else:
		var variation_count: int = cue.get("variations", 1)
		for variation_number in variation_count:
			streams.append(_render_cue_variation(cue, variation_number))
	return streams

func _layered(files: Array) -> AudioStreamSynchronized:
	var together := AudioStreamSynchronized.new()
	together.stream_count = files.size()
	for layer in files.size():
		together.set_sync_stream(layer, load(FILES % files[layer]))
		together.set_sync_stream_volume(layer, SILENT_DB)
	return together

func _render_cue_variation(cue: Dictionary, variation_number: int) -> AudioStreamWAV:
	match cue.sound:
		"footstep":
			return SoundKit.footstep(variation_number + 1)
		"footstep_dry":
			return SoundKit.footstep(variation_number + 1, false)
		"register":
			return SoundKit.register()
		"coin":
			return SoundKit.coin()
		"gift":
			return SoundKit.gift()
		"door":
			return SoundKit.door()
		"noise_burst":
			return SoundKit.noise_burst(cue.filter_hz, cue.attack, cue.decay)
		"hull_bump":
			return SoundKit.hull_bump()
		"thunder":
			return SoundKit.thunder()
		"drone_drops":
			return SoundKit.drone_drops()
		"sign_lights":
			return SoundKit.sign_lights()
		"buzz_up":
			return SoundKit.buzz_up()
		_:
			return SoundKit.chime(cue.notes, cue.note_length, cue.volume)

# --- Event handlers ---

# Every Button anywhere in the game clicks when pressed, so menus built in code get sound without knowing about
# Audio. The Walker (the fisher on foot) and the Barge are found the same way, so the ward needn't know either.
func _on_node_added(node: Node) -> void:
	# A node re-enters the tree when it's moved to another parent, so hook each signal only once
	if node is BaseButton and not (node as BaseButton).pressed.is_connected(_on_button_pressed):
		(node as BaseButton).pressed.connect(_on_button_pressed)
	if node is Walker and not (node as Walker).stepped.is_connected(_on_walker_stepped):
		(node as Walker).stepped.connect(_on_walker_stepped)
	if node is Barge:
		_track_barge(node as Barge)

func _on_button_pressed() -> void:
	play_cue("ui_select")

func _on_walker_stepped() -> void:
	play_cue("footstep_dry" if Ambience.indoors else "footstep")

func _on_barge_bumped(impact: float, _at: Vector3) -> void:
	play_cue("hull_bump", 1.0, linear_to_db(lerpf(0.35, 1.0, impact)))

func _track_barge(barge: Barge) -> void:
	tracked_barge = barge
	# One shot: the barge is hooked again each time it enters, so a barge moved between parents is never hooked twice
	barge.tree_exiting.connect(_on_barge_leaving.bind(barge), CONNECT_ONE_SHOT)
	if not barge.bumped.is_connected(_on_barge_bumped):
		barge.bumped.connect(_on_barge_bumped)

func _on_barge_leaving(barge: Barge) -> void:
	if barge != tracked_barge:
		return
	tracked_barge = null
	for cue_name: String in _cue_on.values():
		if _waits(cue_name):
			stop_cue(cue_name)

# --- Cues playing ---

func _pick_variation(cue_name: String) -> AudioStream:
	var variations: Array = _streams_by_cue[cue_name]
	if variations.size() > 1:
		variations = variations.filter(func(stream: AudioStream) -> bool: return stream != _last_variation.get(cue_name))
	var picked: AudioStream = variations.pick_random()
	_last_variation[cue_name] = picked
	return picked

static func _waits(cue_name: String) -> bool:
	return CUES[cue_name].get("waits", false)

func _is_game_held() -> bool:
	return get_tree().paused or tracked_barge != null and tracked_barge.is_held

func _update_cues(delta: float) -> void:
	var is_held := _is_game_held()
	for player: AudioStreamPlayer in _cue_on:
		if _waits(_cue_on[player]) and player.stream_paused != is_held and (player.playing or not is_held):
			player.stream_paused = is_held
	for player: AudioStreamPlayer in _cut.duplicate():
		player.volume_db -= CUT_DB_PER_SECOND * delta
		if player.volume_db <= SILENT_DB or not player.playing:
			_end(player)

func _end(player: AudioStreamPlayer) -> void:
	_cut.erase(player)
	_cue_on.erase(player)
	player.stream_paused = false
	player.stop()

# --- Loops ---

func _update_held(delta: float) -> void:
	for held: HeldLoop in _held.values():
		held.fed -= delta
		if not held.player.playing:
			continue
		var target_db := held.volume_db if held.fed > 0.0 else SILENT_DB
		_glide_loop(held.player, target_db, held.pitch, delta, HELD_FADE_DB_PER_SECOND, HELD_PITCH_PER_SECOND)
		if target_db <= SILENT_DB and held.player.volume_db <= SILENT_DB:
			held.player.stop()

func _update_hush(delta: float) -> void:
	_hush_fed -= delta
	hushed = move_toward(hushed, _hush if _hush_fed > 0.0 else 0.0, delta / HUSHES_IN)

func _start_loop(player: AudioStreamPlayer, stream: AudioStream) -> void:
	player.stream = stream
	player.volume_db = SILENT_DB
	_glides[player] = Vector2(SILENT_DB, player.pitch_scale)
	player.play()

func _is_tug_running() -> bool:
	return tracked_barge != null and tracked_barge.can_move and not tracked_barge.is_held and not get_tree().paused

# She plays on through a change of scene, and winds down to a stop when she's tied up, gone or held
func _update_tug(delta: float) -> void:
	var is_running := _is_tug_running()
	if is_running:
		_play_engine(TugSound.engine_at(tracked_barge.engine_level))
		tug.step(tracked_barge.velocity.length() / tracked_barge.max_speed, tracked_barge.power, delta)
	if not engine_player.playing:
		return
	var loud_db := Ambience.bed_db - (INDOORS_DUCK_DB if indoors else 0.0) if is_running else SILENT_DB
	_glide_loop(engine_player, loud_db + HUSHED_ENGINE_DB * hushed, TugSound.pitch(engine_cue, tug.revs), delta)
	_glide_loop(water_player, loud_db + HUSHED_WATER_DB * hushed, 1.0, delta)
	_mix_layers(engine_player, TugSound.engine_layers(engine_cue, tug.revs))
	_mix_layers(water_player, TugSound.water_layers(tug.way))
	if not is_running and engine_player.volume_db <= SILENT_DB:
		engine_player.stop()
		water_player.stop()

func _play_engine(cue_name: String) -> void:
	if engine_player.playing and engine_cue == cue_name:
		return
	engine_cue = cue_name
	_start_loop(engine_player, streams_for_cue(cue_name)[0])
	if not water_player.playing:
		_start_loop(water_player, streams_for_cue("hull_water")[0])

func _mix_layers(player: AudioStreamPlayer, layers_db: Array[float]) -> void:
	var together := player.stream as AudioStreamSynchronized
	for layer in layers_db.size():
		var db_behind := absf(together.get_sync_stream_volume(layer) - layers_db[layer])
		if db_behind >= Ambience.VOLUME_STEP_DB or (layers_db[layer] <= SILENT_DB and db_behind > 0.0):
			together.set_sync_stream_volume(layer, layers_db[layer])

# Writes a player only once it's a step behind its glide, or to reach silence exactly, which is what stops it
func _glide_loop(player: AudioStreamPlayer, target_db: float, target_pitch: float, delta: float, fade := LOOP_FADE_DB_PER_SECOND, bend := LOOP_PITCH_PER_SECOND) -> void:
	var glide: Vector2 = _glides[player]
	glide.x = move_toward(glide.x, maxf(target_db, SILENT_DB), fade * delta)
	glide.y = move_toward(glide.y, target_pitch, bend * delta)
	_glides[player] = glide
	var db_behind := absf(player.volume_db - glide.x)
	if db_behind >= Ambience.VOLUME_STEP_DB or (glide.x <= SILENT_DB and db_behind > 0.0):
		player.volume_db = glide.x
	if absf(player.pitch_scale - glide.y) >= LOOP_PITCH_STEP:
		player.pitch_scale = glide.y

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
		if not cue_players[candidate_index].playing and not cue_players[candidate_index].stream_paused:
			chosen_index = candidate_index
			break
	_next_cue_player_index = (chosen_index + 1) % cue_players.size()
	return cue_players[chosen_index]
