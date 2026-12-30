extends Node
# Sound, all made in code: the rain as four loops mixed for the weather and where you are (RainMix), the
# storm's thunder (ThunderClock), a city hum, and slow ambient synth music (see Score) drifting through a big
# reverb, which rests whenever Music plays a finished piece. The sound effects are cues in the Audio autoload.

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

# --- The bed: the rain, hum, music, engine and water, which step back so events have room ---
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

# --- Music ---
const MUSIC_BUS := "Music"
const LEAD_BUS := "MusicLead"
const WEATHER_BUS := "Weather"  # The rain and the hum, so they duck under voices like the rest
const RAIN_DB := -10.0  # The rain, as mixed; the ambience setting turns it down from here
const RAIN_FADE_DB_PER_SECOND := 20.0
const VOLUME_STEP_DB := 0.25
const GUST_DB := 2.5  # The heavy rain swells and eases by this much
const HUM_DB := -34.0
const HUM_INDOORS_DB := -40.0
const THUNDER_FAR_DB := -14.0  # The thunder cue turned down for the farthest strike
const MUSIC_DB := -4.0  # the whole score, under the rain
const PAD_DB := -12.0
const BASS_DB := -13.0
const LEAD_DB := -14.0
const PULSE_DB := -9.0
const CRACKLE_DB := -30.0
const SILENT_DB := -60.0
var music_volume_db := MUSIC_DB:
	set(v):
		music_volume_db = v
		_write_music_volume()
var _music_bus_db := MUSIC_DB  # What the Music bus was last given: music_volume_db with the bed on top
var chord := ""
var _render_task := -1
var _rendered := {}
var _pad_wav: AudioStreamWAV
var _bass_wav: AudioStreamWAV
var _lead_wav: AudioStreamWAV
var _voice_sets: Array = [[], [], []]  # pad + bass sets: one fading in, up to two fading out after quick changes
var _set := 0
var _lead_players: Array[AudioStreamPlayer] = []
var _chord_left := 0.0
var _lead_left := 0.0
var _lead_queue: Array = []  # [seconds from now, semitones]
var _lowpass: AudioEffectLowPassFilter
var _cutoff := 1400.0
var _cutoff_target := 1400.0
var _cutoff_speed := 35.0
var music_state := "night"  # Score.STATE_NAMES; the ward sets it
var haul_load := 0.0  # The haul's line load, 0 to 1, which the pulse quickens with
var crackle_player: AudioStreamPlayer
var _pulse_wav: AudioStreamWAV
var _pulse_players: Array[AudioStreamPlayer] = []
var _pulse_left := 0.0
var _pulse_step := 0
var motifs_played := 0
var _motif_pending := false
var _motif_left := 0.0  # Seconds until the motif's last note has sounded
var _fades := {}  # player -> its running fade, so a new fade replaces it rather than racing it

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_music_buses()
	_build_weather_bus()
	# Rendering the score's loops takes a moment in GDScript, so it runs off the main thread
	_render_task = WorkerThreadPool.add_task(_render_music, false, "Render music")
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
	for set_i in _voice_sets.size():
		for v in 5:  # four pad voices, then the bass
			var p := AudioStreamPlayer.new()
			p.bus = MUSIC_BUS
			p.volume_db = SILENT_DB
			add_child(p)
			_voice_sets[set_i].append(p)
	for i in 8:  # Enough that the motif's eight notes all ring out
		var p := AudioStreamPlayer.new()
		p.bus = LEAD_BUS
		p.volume_db = LEAD_DB
		add_child(p)
		_lead_players.append(p)
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.bus = MUSIC_BUS
		p.volume_db = PULSE_DB
		add_child(p)
		_pulse_players.append(p)
	crackle_player = AudioStreamPlayer.new()
	crackle_player.bus = MUSIC_BUS
	crackle_player.volume_db = SILENT_DB
	add_child(crackle_player)

func _exit_tree() -> void:
	if _render_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_render_task)
		_render_task = -1
	if _rain_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_rain_task)
		_rain_task = -1

func _process(delta: float) -> void:
	_process_bed(delta)
	_process_music(delta)
	_process_rain(delta)
	for event: Dictionary in thunder.advance(delta, storming):
		if event.kind == "flash":
			lightning.emit(event.closeness)
		else:
			Audio.play_cue("thunder", 1.0, lerpf(THUNDER_FAR_DB, 0.0, event.closeness))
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
	var behind := absf(_music_bus_db - music_volume_db - bed_db)
	if behind >= VOLUME_STEP_DB or (bed_db == 0.0 and behind > 0.0):
		_write_music_volume()

func _write_music_volume() -> void:
	_music_bus_db = music_volume_db + bed_db
	var idx := AudioServer.get_bus_index(MUSIC_BUS)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, _music_bus_db)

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
	_rendered = {"pad": Score.render_pad(), "bass": Score.render_bass(), "lead": Score.render_lead(),
		"pulse": Score.render_pulse(), "crackle": Score.render_crackle()}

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
		_pulse_wav = _wav(_rendered.pulse, 0.0)
		crackle_player.stream = _wav(_rendered.crackle, Score.PAD_LOOP)
		_rendered = {}
		if music_state == Score.NONE:
			return
		_lead_left = rng.randf_range(10.0, 16.0)  # let the pads settle before anything plays over them
		if _motif_pending:
			_queue_motif()
		play_chord(_state().first)
		_follow_crackle()
		_cutoff_target = rng.randf_range(_state().cutoff.x, _state().cutoff.y)
		_cutoff_speed = maxf(_state().sweep, absf(_cutoff_target - _cutoff) / Score.STATE_FADE)
		return
	if music_state == Score.NONE:
		return
	# The filter wanders a little brighter and darker over time, so held chords still move
	var state := _state()
	_motif_left = maxf(0.0, _motif_left - delta)
	if _lowpass:
		if absf(_cutoff - _cutoff_target) < 20.0:
			_cutoff_target = rng.randf_range(state.cutoff.x, state.cutoff.y)
			_cutoff_speed = state.sweep
		_cutoff = move_toward(_cutoff, _cutoff_target, delta * _cutoff_speed)
		_lowpass.cutoff_hz = _cutoff
	_chord_left -= delta
	if _chord_left <= 0.0:
		play_chord(Score.next_chord(chord, rng, music_state))
	if state.get("pulse", false):
		_pulse_left -= delta
		if _pulse_left <= 0.0:
			_play_pulse()
			_pulse_left += pulse_seconds()
	_lead_left -= delta
	if _lead_left <= 0.0 and _lead_queue.is_empty() and state.lead:
		var at := 0.0
		for n in Score.lead_phrase(chord, rng):
			_lead_queue.append([at, n])
			at += rng.randf_range(Score.LEAD_STEP.x, Score.LEAD_STEP.y)
		_lead_left = at + rng.randf_range(Score.LEAD_GAP.x, Score.LEAD_GAP.y)
	for q: Array in _lead_queue:
		q[0] -= delta
	while not _lead_queue.is_empty() and _lead_queue[0][0] <= 0.0:
		_play_lead(_lead_queue.pop_front()[1])

func _state() -> Dictionary:
	return Score.STATES.get(music_state, {})

# Melts into the new state's chords, filter and voices over Score.STATE_FADE; the same state again changes nothing.
# The score never plays over a piece from Music
func set_music_state(state: String) -> void:
	if Music.is_sounding():
		state = Score.NONE
	if state == music_state:
		return
	music_state = state
	if state == Score.NONE:
		rest_score()
		return
	if _pad_wav == null:
		if state == "ending":
			play_motif()
		return
	_cutoff_target = rng.randf_range(_state().cutoff.x, _state().cutoff.y)
	_cutoff_speed = maxf(_state().sweep, absf(_cutoff_target - _cutoff) / Score.STATE_FADE)
	_pulse_left = 0.0
	if not motif_playing():
		_lead_queue.clear()
		_lead_left = rng.randf_range(Score.LEAD_GAP.x, Score.LEAD_GAP.y)
	play_chord(_state().first, Score.STATE_FADE)
	_follow_crackle()
	if state == "ending":
		play_motif()

func rest_score(seconds := Score.STATE_FADE) -> void:
	music_state = Score.NONE
	_lead_queue.clear()
	_motif_pending = false
	_motif_left = 0.0
	for players: Array in _voice_sets + [_lead_players, [crackle_player]]:
		_fade_away(players, seconds)

func _fade_away(players: Array, seconds := Score.STATE_FADE) -> void:
	for p: AudioStreamPlayer in players:
		if p.playing:
			_fade(p, SILENT_DB, seconds, 0.0).tween_callback(p.stop)

# The score drops away under a story beat and comes back after; the music setting's level is kept
var hushed := false
var _unhushed_db := MUSIC_DB
var _hush_tween: Tween

func hush(on: bool, seconds := 1.5) -> void:
	if on == hushed:
		return
	hushed = on
	if on:
		_unhushed_db = music_volume_db
	if _hush_tween:
		_hush_tween.kill()
	_hush_tween = create_tween()
	_hush_tween.tween_property(self, "music_volume_db", SILENT_DB if on else _unhushed_db, seconds)

func motif_playing() -> bool:
	return _motif_pending or _motif_left > 0.0

# Mei's motif on the lead, as soon as the score can play it; asking again while it plays changes nothing
func play_motif() -> void:
	if motif_playing():
		return
	motifs_played += 1
	if _lead_wav == null:
		_motif_pending = true
		return
	_queue_motif()

func _queue_motif() -> void:
	_motif_pending = false
	_lead_queue.clear()
	var at := 0.0
	for note: Array in Score.MOTIF:
		_lead_queue.append([at, note[0]])
		at += note[1]
	_motif_left = at
	_lead_left = at + rng.randf_range(Score.LEAD_GAP.x, Score.LEAD_GAP.y)

func pulse_seconds() -> float:
	return Score.haul_pulse_seconds(haul_load)

func _follow_crackle() -> void:
	if _state().get("crackle", false):
		if not crackle_player.playing:
			crackle_player.volume_db = SILENT_DB
			crackle_player.play()
		_fade(crackle_player, CRACKLE_DB, Score.STATE_FADE, 0.0)
	elif crackle_player.playing:
		_fade(crackle_player, SILENT_DB, Score.STATE_FADE, 0.0).tween_callback(crackle_player.stop)

# Root, root, octave, root: the haul's ostinato on the chord's bass note
func _play_pulse() -> void:
	if _pulse_wav == null:
		return
	var p := _pulse_players[_pulse_step % _pulse_players.size()]
	p.stream = _pulse_wav
	p.pitch_scale = Score.bass_scale(chord) * (2.0 if _pulse_step % 4 == 2 else 1.0)
	p.play()
	_pulse_step += 1

# Melt from whatever is playing into chord_name, over Score.CROSSFADE seconds unless told otherwise
func play_chord(chord_name: String, seconds := Score.CROSSFADE) -> void:
	if _pad_wav == null:
		return
	chord = chord_name
	_chord_left = Score.chord_length(rng, music_state)
	_fade_away(_voice_sets[_set], seconds)
	_set = (_set + 1) % _voice_sets.size()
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
		var level: float = (BASS_DB if is_bass else PAD_DB) + _state().pad_db
		# the bass and the low voices arrive first, the top of the chord last
		_fade(p, maxf(level, SILENT_DB), seconds, 0.0 if is_bass else v * 0.6 * seconds / Score.CROSSFADE)

# Fades in amplitude rather than decibels, so two chords crossing keep the level up instead of dipping
func _fade(p: AudioStreamPlayer, to_db: float, seconds: float, delay: float) -> Tween:
	if _fades.has(p) and _fades[p].is_valid():
		_fades[p].kill()
	var tween := create_tween()
	_fades[p] = tween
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

# --- Indoors ---

# Under a roof the rain drops to a patter, and the barge and the canal (in Audio) drop away
func set_indoors(on: bool) -> void:
	Audio.set_indoors(on)
	indoors = on
