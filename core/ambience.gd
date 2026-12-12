extends Node
# Sound, all made in code: steady rain with the odd heavier gust, a low city hum, slow ambient synth
# music (see Score) drifting through a big reverb, and small tones for the moments that matter (a bite,
# a catch, a snapped line).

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

# --- Music ---
const MUSIC_BUS := "Music"
const LEAD_BUS := "MusicLead"
const MUSIC_DB := -4.0  # the whole score, under the rain
const PAD_DB := -12.0
const BASS_DB := -13.0
const LEAD_DB := -14.0
const SILENT_DB := -60.0
var music_volume_db := MUSIC_DB:
	set(v):
		music_volume_db = v
		var idx := AudioServer.get_bus_index(MUSIC_BUS)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, v)
var chord := ""
var _render_task := -1
var _rendered := {}
var _pad_wav: AudioStreamWAV
var _bass_wav: AudioStreamWAV
var _lead_wav: AudioStreamWAV
var _voice_sets: Array = [[], []]  # two sets of pad + bass players, so one fades out as the other fades in
var _set := 0
var _lead_players: Array[AudioStreamPlayer] = []
var _chord_left := 0.0
var _lead_left := 0.0
var _lead_queue: Array = []  # [seconds from now, semitones]
var _lowpass: AudioEffectLowPassFilter
var _cutoff := 1400.0
var _cutoff_target := 1400.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_music_buses()
	# Rendering the score's loops takes a moment in GDScript, so it runs off the main thread
	_render_task = WorkerThreadPool.add_task(_render_music, false, "Render music")
	rain_player = AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	stream.buffer_length = 0.25
	rain_player.stream = stream
	rain_player.volume_db = -10.0
	add_child(rain_player)
	rain_player.play()
	playback = rain_player.get_stream_playback()
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		sfx_players.append(p)
	for set_i in 2:
		for v in 5:  # four pad voices, then the bass
			var p := AudioStreamPlayer.new()
			p.bus = MUSIC_BUS
			p.volume_db = SILENT_DB
			add_child(p)
			_voice_sets[set_i].append(p)
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.bus = LEAD_BUS
		p.volume_db = LEAD_DB
		add_child(p)
		_lead_players.append(p)

func _exit_tree() -> void:
	if _render_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_render_task)
		_render_task = -1

func _process(delta: float) -> void:
	_process_music(delta)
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

# --- Music ---

# Pads go to a Music bus: a slowly moving low-pass, a gentle chorus for width and a long, dark reverb.
# Lead notes go through an echo first, then into the same room.
func _build_music_buses() -> void:
	if AudioServer.get_bus_index(MUSIC_BUS) >= 0:
		return
	AudioServer.add_bus()
	var music := AudioServer.bus_count - 1
	AudioServer.set_bus_name(music, MUSIC_BUS)
	AudioServer.set_bus_send(music, "Master")
	AudioServer.set_bus_volume_db(music, music_volume_db)
	_lowpass = AudioEffectLowPassFilter.new()
	_lowpass.cutoff_hz = _cutoff
	_lowpass.resonance = 0.6
	AudioServer.add_bus_effect(music, _lowpass)
	var chorus := AudioEffectChorus.new()
	chorus.voice_count = 2
	chorus.wet = 0.35
	chorus.dry = 0.9
	AudioServer.add_bus_effect(music, chorus)
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.95
	reverb.damping = 0.65
	reverb.spread = 1.0
	reverb.hipass = 0.15
	reverb.dry = 0.65
	reverb.wet = 0.5
	AudioServer.add_bus_effect(music, reverb)
	AudioServer.add_bus()
	var lead := AudioServer.bus_count - 1
	AudioServer.set_bus_name(lead, LEAD_BUS)
	AudioServer.set_bus_send(lead, MUSIC_BUS)
	var echo := AudioEffectDelay.new()
	echo.dry = 1.0
	echo.tap1_active = true
	echo.tap1_delay_ms = 620.0
	echo.tap1_level_db = -9.0
	echo.tap1_pan = -0.4
	echo.tap2_active = true
	echo.tap2_delay_ms = 930.0
	echo.tap2_level_db = -13.0
	echo.tap2_pan = 0.4
	echo.feedback_active = true
	echo.feedback_delay_ms = 1240.0
	echo.feedback_level_db = -12.0
	echo.feedback_lowpass = 2500.0
	AudioServer.add_bus_effect(lead, echo)

func _render_music() -> void:
	_rendered = {"pad": Score.render_pad(), "bass": Score.render_bass(), "lead": Score.render_lead()}

static func _wav(data: PackedByteArray, loop_seconds: float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = Score.MIX_RATE
	wav.data = data
	if loop_seconds > 0.0:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(loop_seconds * Score.MIX_RATE)
	return wav

func _process_music(delta: float) -> void:
	if _pad_wav == null:
		if _render_task < 0 or not WorkerThreadPool.is_task_completed(_render_task):
			return
		WorkerThreadPool.wait_for_task_completion(_render_task)
		_render_task = -1
		_pad_wav = _wav(_rendered.pad, Score.PAD_LOOP)
		_bass_wav = _wav(_rendered.bass, Score.PAD_LOOP)
		_lead_wav = _wav(_rendered.lead, 0.0)
		_rendered = {}
		_lead_left = rng.randf_range(10.0, 16.0)  # let the pads settle before anything plays over them
		play_chord(Score.FIRST_CHORD)
		return
	# The filter wanders a little brighter and darker over time, so held chords still move
	if _lowpass:
		if absf(_cutoff - _cutoff_target) < 20.0:
			_cutoff_target = rng.randf_range(700.0, 2400.0)
		_cutoff = move_toward(_cutoff, _cutoff_target, delta * 35.0)
		_lowpass.cutoff_hz = _cutoff
	_chord_left -= delta
	if _chord_left <= 0.0:
		play_chord(Score.next_chord(chord, rng))
	_lead_left -= delta
	if _lead_left <= 0.0 and _lead_queue.is_empty():
		var at := 0.0
		for n in Score.lead_phrase(chord, rng):
			_lead_queue.append([at, n])
			at += rng.randf_range(Score.LEAD_STEP.x, Score.LEAD_STEP.y)
		_lead_left = at + rng.randf_range(Score.LEAD_GAP.x, Score.LEAD_GAP.y)
	for q in _lead_queue:
		q[0] -= delta
	while not _lead_queue.is_empty() and _lead_queue[0][0] <= 0.0:
		_play_lead(_lead_queue.pop_front()[1])

# Melt from whatever is playing into chord_name over Score.CROSSFADE seconds
func play_chord(chord_name: String) -> void:
	if _pad_wav == null:
		return
	chord = chord_name
	_chord_left = Score.chord_length(rng)
	for p: AudioStreamPlayer in _voice_sets[_set]:
		if p.playing:
			_fade(p, SILENT_DB, Score.CROSSFADE, 0.0).tween_callback(p.stop)
	_set = 1 - _set
	var scales := Score.pad_scales(chord_name)
	scales.append(Score.bass_scale(chord_name))
	var players: Array = _voice_sets[_set]
	for v in players.size():
		var p: AudioStreamPlayer = players[v]
		var is_bass := v == players.size() - 1
		p.stream = _bass_wav if is_bass else _pad_wav
		p.pitch_scale = scales[v]
		p.volume_db = SILENT_DB
		p.play(rng.randf_range(0.0, Score.PAD_LOOP))  # start each voice somewhere else in the loop
		# the bass and the low voices arrive first, the top of the chord last
		_fade(p, BASS_DB if is_bass else PAD_DB, Score.CROSSFADE, 0.0 if is_bass else v * 0.6)

# Fades in amplitude rather than decibels, so two chords crossing keep the level up instead of dipping
func _fade(p: AudioStreamPlayer, to_db: float, seconds: float, delay: float) -> Tween:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_method(func(a: float) -> void: p.volume_db = linear_to_db(maxf(a, 0.001)),
		db_to_linear(p.volume_db), db_to_linear(to_db), seconds).set_trans(Tween.TRANS_SINE)
	return tween

func _play_lead(semitones: int) -> void:
	for p in _lead_players:
		if not p.playing:
			p.stream = _lead_wav
			p.pitch_scale = Score.lead_scale(semitones)
			p.volume_db = LEAD_DB + rng.randf_range(-3.0, 0.0)
			p.play()
			return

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

# Under a roof the rain drops to a patter
func set_indoors(on: bool) -> void:
	if rain_player:
		create_tween().tween_property(rain_player, "volume_db", -22.0 if on else -10.0, 0.6)

func ui_move() -> void:
	chime([1800.0], 0.025, 0.08)

func ui_select() -> void:
	chime([988.0, 1480.0], 0.05, 0.16)

func ui_deny() -> void:
	chime([220.0, 196.0], 0.06, 0.16)

# One syllable of a voice: a soft blip near the speaker's pitch
func voice(pitch: float) -> void:
	chime([pitch * rng.randf_range(0.9, 1.12)], 0.035, 0.07)
