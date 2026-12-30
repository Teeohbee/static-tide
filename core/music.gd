extends Node
# The Music autoload: plays the finished music in audio/, one piece at a time. A new piece takes over from the last,
# which falls away under it. It's told what to play (NightMusic says, out at night) and knows nothing about the game.

const BUS := "Soundtrack"  # The Music bus is the old score's, with its filter, chorus and reverb
const FILES := "res://audio/music-%s.ogg"
const SILENT_DB := -60.0
const STEP_DB := 0.25  # A playing volume is only written once it's this far behind (see Audio)
const PITCH_STEP := 0.0002  # A third of a cent
const LAYERS_CHANGE := 0.8  # How fast a layer comes and goes, in full strength a second
const HUSHES_AT := 12.0  # Decibels a second
# A piece is the voices that play together, each of them layers that share a pitch and can't drift apart
const PIECES := {
	"title": [["title"]],
	"opening": [["opening"]],
	"opening_end": [["opening"]],
	"morning": [["morning"]],
	"home": [["home-day", "home-evening", "part-rui", "part-hex", "part-pell", "part-bo", "part-yuki", "part-ines", "part-bo-tune"],
		["hum-moon", "hum-bath", "hum-open", "hum-cat", "hum-peach", "hum-swallow"]],
	"heading_out": [["heading-out"]],
	"held": [["held-left-dark", "held-left-bright"], ["held-middle-dark", "held-middle-bright", "held-top"], ["held-right-dark", "held-right-bright"]],
	"homeward": [["homeward-guitar", "homeward-piano", "homeward-strings"]],
	"homeward_end": [["homeward-end"]],
	"night_1": [["night-01"]], "night_2": [["night-02"]], "night_3": [["night-03"]], "night_4": [["night-04"]],
	"night_5": [["night-05"]], "night_6": [["night-06"]], "night_7": [["night-07"]], "night_8": [["night-08"]],
	"night_9": [["night-09"]], "night_10": [["night-10"]], "night_11": [["night-11"]], "night_12": [["night-12"]],
}
const STARTS_AT := {"opening_end": 8.98}  # Seconds into its file, just ahead of the chord under the title card
const KEEPS_ITS_PLACE: Array[String] = ["homeward"]  # Waits where it was when another takes over, and carries on from there

class Playing:
	var players: Array[AudioStreamPlayer] = []
	var loud := 0.0  # 0 to 1, gliding to its target
	var target := 1.0
	var glides := 0.0  # A second
	var is_waiting := false  # Silent, with its place kept
	var is_forgotten := false  # Ends once it has fallen away, even if it would have waited
	var layers: Array[float] = []  # Every voice's in turn, gliding to wanted
	var wanted: Array[float] = []

var piece := ""  # What it was last asked for, until that's over
var held := false  # Everything stops where it is, as it does when the game's paused
var hush_db := 0.0  # Turns all of it down, on top of the setting

var _sounding := {}  # Piece -> its Playing: the piece itself, what's falling away, and what's waiting
var _streams := {}  # Piece -> a stream for each voice
var _hushed_db := 0.0
var _next := ""  # What starts on the next beat
var _next_in := 0.0
var _next_layers: Array[float] = []
var _next_falls := 0.0  # Seconds what's playing takes to make way for it

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	Audio.make_way_on(BUS)
	for name_of: String in PIECES:
		_streams[name_of] = PIECES[name_of].map(_stream_of)

func _process(delta: float) -> void:
	var is_held := _is_held()
	for sounding: Playing in _sounding.values():
		_hold(sounding, is_held or sounding.is_waiting)
	if is_held:
		return
	_hushed_db = move_toward(_hushed_db, hush_db, HUSHES_AT * delta)
	if _next != "":
		_next_in -= delta
		if _next_in <= 0.0:
			play(_next, 0.0, _next_falls, _next_layers)
	for name_of: String in _sounding.keys():
		_step(name_of, delta)

# --- What to play ---

# Takes over from what's playing. "" for nothing. The same piece again carries on
func play(name_of: String, rises := 0.0, falls := 1.5, layers: Array[float] = []) -> void:
	_next = ""
	if name_of == piece and (name_of == "" or _sounding.has(name_of)):
		return
	for other: String in _sounding:
		if other != name_of:
			_fall(_sounding[other], falls)
	piece = name_of
	if name_of == "":
		return
	if _sounding.has(name_of) and (_sounding[name_of] as Playing).is_forgotten:
		_end(name_of)
		piece = name_of
	if not _sounding.has(name_of):
		_start(name_of, layers)
	var starting: Playing = _sounding[name_of]
	starting.is_waiting = false
	_hold(starting, _is_held())
	starting.target = 1.0
	starting.glides = 1.0 / rises if rises > 0.0 else INF
	_step(name_of, 0.0)

# As play, but on the beat of what's playing now
func play_on_the_beat(name_of: String, beat: float, falls := 1.5, layers: Array[float] = []) -> void:
	if not _sounding.has(piece) or name_of == piece:
		play(name_of, 0.0, falls, layers)
		return
	var at: float = (_sounding[piece] as Playing).players[0].get_playback_position()
	_next = name_of
	_next_in = beat - fposmod(at, beat)
	_next_falls = falls
	_next_layers = layers

# How loud each layer of the piece should be, 0 to 1, and each voice's pitch
func mix(layers: Array[float], pitches: Array[float] = []) -> void:
	if not _sounding.has(piece):
		return
	var playing: Playing = _sounding[piece]
	playing.wanted = _for_each_layer(piece, layers)
	for voice in mini(pitches.size(), playing.players.size()):
		if absf(playing.players[voice].pitch_scale - pitches[voice]) >= PITCH_STEP:
			playing.players[voice].pitch_scale = pitches[voice]

# Ends all of it, whatever was waiting included, and sooner than it was already falling away
func stop(falls := 0.0) -> void:
	play("", 0.0, falls)
	for name_of: String in _sounding.keys():
		_fall(_sounding[name_of], falls)
		if falls <= 0.0:
			_end(name_of)
	forget()

# Whatever was waiting, or would have, starts from the top another time
func forget() -> void:
	for name_of: String in _sounding.keys():
		var playing: Playing = _sounding[name_of]
		playing.is_forgotten = true
		if playing.is_waiting:
			_end(name_of)

func is_sounding() -> bool:
	return _next != "" or _sounding.values().any(func(playing: Playing) -> bool: return not playing.is_waiting)

# --- Playing it ---

static func _stream_of(files: Array) -> AudioStream:
	if files.size() == 1:
		return load(FILES % files[0])
	var together := AudioStreamSynchronized.new()
	together.stream_count = files.size()
	for layer in files.size():
		together.set_sync_stream(layer, load(FILES % files[layer]))
		together.set_sync_stream_volume(layer, SILENT_DB)
	return together

# Silent, any that aren't given
static func _for_each_layer(name_of: String, given: Array[float]) -> Array[float]:
	var layers := given.duplicate()
	layers.resize(PIECES[name_of].reduce(func(count: int, voice: Array) -> int: return count + (voice.size() if voice.size() > 1 else 0), 0))
	return layers

func _start(name_of: String, layers: Array[float]) -> void:
	var starting := Playing.new()
	starting.wanted = _for_each_layer(name_of, layers)
	starting.layers = starting.wanted.duplicate()
	for stream: AudioStream in _streams[name_of]:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		player.stream = stream
		player.volume_db = SILENT_DB
		add_child(player)
		starting.players.append(player)
	_sounding[name_of] = starting
	_write(starting)
	for player in starting.players:
		player.play(STARTS_AT.get(name_of, 0.0))

static func _fall(falling: Playing, falls: float) -> void:
	var glides := 1.0 / falls if falls > 0.0 else INF
	falling.glides = glides if falling.target > 0.0 else maxf(falling.glides, glides)
	falling.target = 0.0

func _step(name_of: String, delta: float) -> void:
	var playing: Playing = _sounding[name_of]
	if playing.is_waiting:
		return
	playing.loud = playing.target if is_inf(playing.glides) else move_toward(playing.loud, playing.target, playing.glides * delta)
	for layer in playing.wanted.size():
		playing.layers[layer] = move_toward(playing.layers[layer], playing.wanted[layer], LAYERS_CHANGE * delta)
	_write(playing)
	if playing.target <= 0.0 and playing.loud <= 0.0:
		if name_of in KEEPS_ITS_PLACE and not playing.is_forgotten:
			playing.is_waiting = true
			_hold(playing, true)
		else:
			_end(name_of)
	elif not playing.players[0].playing and not playing.players[0].stream_paused:
		_end(name_of)

func _is_held() -> bool:
	return held or get_tree().paused

static func _hold(playing: Playing, on: bool) -> void:
	for player in playing.players:
		if player.stream_paused != on:
			player.stream_paused = on

func _end(name_of: String) -> void:
	for player in (_sounding[name_of] as Playing).players:
		player.stream_paused = false
		player.stop()
		player.queue_free()
	_sounding.erase(name_of)
	if piece == name_of:
		piece = ""

func _write(playing: Playing) -> void:
	var loud_db := _in_db(playing.loud, _hushed_db)
	var layer := 0
	for player in playing.players:
		if _is_behind(player.volume_db, loud_db):
			player.volume_db = loud_db
		var together := player.stream as AudioStreamSynchronized
		if together == null:
			continue
		for i in together.stream_count:
			var layer_db := _in_db(playing.layers[layer])
			if _is_behind(together.get_sync_stream_volume(i), layer_db):
				together.set_sync_stream_volume(i, layer_db)
			layer += 1

static func _in_db(loud: float, more := 0.0) -> float:
	return maxf(linear_to_db(loud) + more, SILENT_DB)

# Always reaches silence, full strength and a hush exactly
static func _is_behind(now_db: float, wants_db: float) -> bool:
	return absf(now_db - wants_db) >= STEP_DB or now_db != wants_db and wants_db in [SILENT_DB, 0.0]
