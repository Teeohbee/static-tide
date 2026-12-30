extends SceneTree
# Records the weather (rain and hum), or a piece of music by itself, to a WAV so it can be heard without
# playing. It runs in real time.
#   godot --headless --audio-driver Dummy --path . -s res://tools/music_preview.gd -- out.wav 90 [heading_out]
# The third argument is one of Music.PIECES, which plays its first layer.
var recorder := AudioEffectRecord.new()
var seconds := 90.0
var out := "user://music_preview.wav"
var elapsed := 0.0
var piece := ""

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		seconds = float(args[1])
	if args.size() > 2:
		piece = args[2]
	AudioServer.add_bus_effect(0, recorder)
	recorder.set_recording_active(true)
	print("Recording %ds of ambience to %s" % [seconds, out])

func _process(delta: float) -> bool:
	if piece != "" and elapsed == 0.0:  # autoloads join the tree after _init
		root.get_node("Ambience").rain_offset_db = -80.0
		var first_layer: Array[float] = [1.0]
		root.get_node("Music").play(piece, 0.0, 0.0, first_layer)
	elapsed += delta
	if elapsed < seconds:
		return false
	recorder.set_recording_active(false)
	var wav := recorder.get_recording()
	if wav == null:
		push_error("Nothing was recorded: is the audio driver mixing?")
	else:
		wav.save_to_wav(out)
		print("Saved ", out)
	return true
