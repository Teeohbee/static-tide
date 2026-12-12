extends SceneTree
# Records the ambience (rain, hum and the music through its buses) to a WAV so it can be heard without
# playing. It runs in real time.
#   godot --headless --audio-driver Dummy --path . -s res://tools/music_preview.gd -- out.wav 90 [music]
# Pass music as a third argument to leave the rain out.
var recorder := AudioEffectRecord.new()
var seconds := 90.0
var out := "user://music_preview.wav"
var elapsed := 0.0
var music_only := false

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		seconds = float(args[1])
	music_only = args.size() > 2 and args[2] == "music"
	AudioServer.add_bus_effect(0, recorder)
	recorder.set_recording_active(true)
	print("Recording %ds of ambience to %s" % [seconds, out])

func _process(delta: float) -> bool:
	if music_only:  # autoloads join the tree after _init
		root.get_node("Ambience").rain_player.volume_db = -80.0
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
