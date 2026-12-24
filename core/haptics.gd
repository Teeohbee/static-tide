extends Node
# The Haptics autoload: every rumble goes through here, as named cues, the way sounds go through Audio. A cue is a
# weak (high-frequency) and strong (low-frequency) motor strength and how long it lasts. play() sends a one-shot;
# hold() is for continuous ones (the line's strain, the engine) and is called every frame they last: once the calls
# stop the rumble stops by itself. The player's strength setting (GameSettings.rumble) scales everything, and 0
# sends nothing at all.

const CUES := {
	# Fishing
	"nibble": {"weak": 0.18, "strong": 0.0, "seconds": 0.06},
	"bite": {"weak": 0.45, "strong": 0.25, "seconds": 0.12},
	"bite_heavy": {"weak": 0.15, "strong": 0.95, "seconds": 0.45},
	"bite_rare": {"weak": 0.7, "strong": 0.35, "seconds": 0.3},
	"hook": {"weak": 0.55, "strong": 0.9, "seconds": 0.15},
	"run_start": {"weak": 0.45, "strong": 0.25, "seconds": 0.12},
	"strain": {"weak": 0.05, "strong": 0.45, "continuous": true},
	"snap": {"weak": 0.9, "strong": 0.7, "seconds": 0.35},
	"catch_small": {"weak": 0.25, "strong": 0.2, "seconds": 0.12},
	"catch_big": {"weak": 0.4, "strong": 0.6, "seconds": 0.3},
	"record": {"weak": 0.6, "strong": 0.5, "seconds": 0.4},
	# The night haul
	"haul_hit": {"weak": 0.5, "strong": 0.3, "seconds": 0.12},
	"haul_snap": {"weak": 0.9, "strong": 0.7, "seconds": 0.35},
	"haul_land": {"weak": 0.3, "strong": 0.35, "seconds": 0.2},
	"load_free": {"weak": 0.15, "strong": 0.5, "seconds": 0.16},
	"load_scrape": {"weak": 0.4, "strong": 0.1, "seconds": 0.12},
	"load_bump": {"weak": 0.5, "strong": 1.0, "seconds": 0.26},
	# The barge and the weather
	"dock": {"weak": 0.1, "strong": 0.35, "seconds": 0.2},
	"hull_bump": {"weak": 0.2, "strong": 0.5, "seconds": 0.15},
	"thunder": {"weak": 0.05, "strong": 0.4, "seconds": 0.8},
	"bow_slam": {"weak": 0.3, "strong": 0.7, "seconds": 0.22},
	"gust": {"weak": 0.22, "strong": 0.05, "seconds": 0.7},
	"climb": {"weak": 0.0, "strong": 0.16, "continuous": true, "min_strength": 2},
	"engine": {"weak": 0.0, "strong": 0.06, "continuous": true, "min_strength": 2},
}

const STRENGTH_SCALES: Array[float] = [0.0, 0.55, 1.0, 1.4]  # Off, low, normal, strong
const HOLD_FEED_SECONDS := 0.15  # A held cue stops this long after its last hold() call
const HOLD_PULSE_SECONDS := 0.2  # Each hold() keeps the motors going this long, so a missed frame doesn't stutter
const HISTORY_LIMIT := 32

var strength := 2  # GameSettings.rumble, set by the ward from the settings
# Where rumble goes: send(weak, strong, seconds) and stop(). Tests swap them for recorders.
var send: Callable = send_to_pad
var stop: Callable = stop_pad
var history: Array[String] = []  # The cues played, oldest first, for tests and debugging
var _held: Dictionary = {}  # Cue name -> seconds until it stops unless held again

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	for cue_name: String in _held.keys():
		_held[cue_name] -= delta
		if _held[cue_name] <= 0.0:
			release(cue_name)

static func is_continuous(cue_name: String) -> bool:
	return CUES.get(cue_name, {}).get("continuous", false)

# A one-shot rumble. scale moves it up or down (a bigger fish, a harder hit).
func play(cue_name: String, scale := 1.0) -> void:
	if not CUES.has(cue_name):
		push_warning("Haptics: unknown cue '%s'" % cue_name)
		return
	var cue: Dictionary = CUES[cue_name]
	if not _allowed(cue):
		return
	_send(cue, scale, float(cue.get("seconds", HOLD_PULSE_SECONDS)))
	_remember(cue_name)

# A continuous rumble at amount (0..1) of its strength; call it every frame it should last
func hold(cue_name: String, amount: float) -> void:
	if not CUES.has(cue_name):
		push_warning("Haptics: unknown cue '%s'" % cue_name)
		return
	var cue: Dictionary = CUES[cue_name]
	if not _allowed(cue):
		return
	if not _held.has(cue_name):
		_remember(cue_name)
	_held[cue_name] = HOLD_FEED_SECONDS
	_send(cue, clampf(amount, 0.0, 1.0), HOLD_PULSE_SECONDS)

func is_holding(cue_name: String) -> bool:
	return _held.has(cue_name)

func release(cue_name: String) -> void:
	if _held.erase(cue_name) and _held.is_empty():
		stop.call()

func release_all() -> void:
	for cue_name: String in _held.keys():
		release(cue_name)

func send_to_pad(weak: float, strong: float, seconds: float) -> void:
	for device in Input.get_connected_joypads():
		Input.start_joy_vibration(device, weak, strong, seconds)

func stop_pad() -> void:
	for device in Input.get_connected_joypads():
		Input.stop_joy_vibration(device)

func _allowed(cue: Dictionary) -> bool:
	return strength > 0 and strength >= int(cue.get("min_strength", 1))

func _send(cue: Dictionary, scale: float, seconds: float) -> void:
	var gain := STRENGTH_SCALES[clampi(strength, 0, STRENGTH_SCALES.size() - 1)] * scale
	var weak := clampf(float(cue.weak) * gain, 0.0, 1.0)
	var strong := clampf(float(cue.strong) * gain, 0.0, 1.0)
	if weak <= 0.0 and strong <= 0.0:
		return
	send.call(weak, strong, seconds)

func _remember(cue_name: String) -> void:
	history.append(cue_name)
	if history.size() > HISTORY_LIMIT:
		history.pop_front()
