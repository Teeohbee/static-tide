extends Node
# Sound, all made in code: steady rain with the odd heavier gust, a low city hum, and small tones for the
# moments that matter (a bite, a catch, a snapped line).

const MIX_RATE := 22050.0

var rain_player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var sfx_players: Array[AudioStreamPlayer] = []
var _brown := 0.0
var _pink := 0.0
var _hum_phase := 0.0
var _gust := 0.0
var _gust_target := 0.3
var _drip_left := 0.0
var _drip_phase := 0.0
var _drip_freq := 0.0
var _drip_env := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rain_player = AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	stream.buffer_length = 0.25
	rain_player.stream = stream
	rain_player.volume_db = -8.0
	add_child(rain_player)
	rain_player.play()
	playback = rain_player.get_stream_playback()
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		sfx_players.append(p)

func _process(_delta: float) -> void:
	if playback == null:
		return
	var frames := playback.get_frames_available()
	for i in frames:
		var white := rng.randf() * 2.0 - 1.0
		_brown = clampf(_brown + white * 0.02, -1.0, 1.0) * 0.998
		_pink = _pink * 0.86 + white * 0.14
		if i % 512 == 0:
			if rng.randf() < 0.002:
				_gust_target = rng.randf_range(0.2, 0.7)
		_gust = lerpf(_gust, _gust_target, 0.00002)
		var rain := _pink * (0.35 + _gust * 0.4) + _brown * 0.25
		# The odd drip off an awning, plinking into a puddle
		_drip_left -= 1.0
		if _drip_left <= 0.0:
			_drip_left = rng.randf_range(0.15, 0.9) * MIX_RATE
			_drip_freq = rng.randf_range(900.0, 2200.0)
			_drip_env = 0.12
		_drip_phase += _drip_freq / MIX_RATE
		_drip_freq *= 0.9997
		_drip_env *= 0.9992
		var drip := sin(_drip_phase * TAU) * _drip_env
		_hum_phase += 55.0 / MIX_RATE
		var hum := sin(_hum_phase * TAU) * 0.025
		var s := rain + drip + hum
		playback.push_frame(Vector2(s, s))

# A short chime of notes, in Hz, each lasting note_length seconds
func chime(notes: Array, note_length := 0.12, volume := 0.35) -> void:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(MIX_RATE)
	var data := PackedByteArray()
	var per_note := int(note_length * MIX_RATE)
	var tail := int(0.25 * MIX_RATE)
	data.resize((per_note * notes.size() + tail) * 2)
	var idx := 0
	for n in notes.size():
		var count := per_note + (tail if n == notes.size() - 1 else 0)
		for i in count:
			var t := float(i) / MIX_RATE
			var env := exp(-t * 7.0)
			var v := (sin(TAU * notes[n] * t) * 0.7 + sin(TAU * notes[n] * 2.0 * t) * 0.2) * env * volume
			data.encode_s16(idx * 2, int(clampf(v, -1, 1) * 32767))
			idx += 1
	wav.data = data
	for p in sfx_players:
		if not p.playing:
			p.stream = wav
			p.play()
			return

func bite() -> void:
	chime([880.0, 1320.0], 0.08, 0.4)

func catch_fish() -> void:
	chime([523.0, 659.0, 784.0, 1047.0], 0.1)

func data_catch() -> void:
	chime([1568.0, 1047.0, 1568.0, 2093.0], 0.06, 0.25)

func lose() -> void:
	chime([392.0, 294.0], 0.14, 0.3)

func blip() -> void:
	chime([1200.0], 0.04, 0.15)

# --- Interface sounds ---

func ui_move() -> void:
	chime([1800.0], 0.025, 0.08)

func ui_select() -> void:
	chime([988.0, 1480.0], 0.05, 0.16)

func ui_deny() -> void:
	chime([220.0, 196.0], 0.06, 0.16)

# One syllable of a voice: a soft blip near the speaker's pitch
func voice(pitch: float) -> void:
	chime([pitch * rng.randf_range(0.9, 1.12)], 0.035, 0.07)
