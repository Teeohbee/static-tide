extends Node
# Stills of a night out hauling, played by a simulated pad: one at each turn of the night.
# Headless it only prints how the night went.
#   godot --path . --fixed-fps 60 res://tools/haul_shots.tscn -- --out=<folder> [--weather=clear] [--takes=<count>]

const SETTLES := {HaulNight.Stage.SAILING: 2.4, HaulNight.Stage.HAULING: 1.6, HaulNight.Stage.UP: 1.3}
const GIVES_UP := 900.0

var folder := "user://haul_shots"
var pad: HaulPad
var _out: NightOut
var _seconds := 0.0
var _seen := {}

func _ready() -> void:
	GameState.save_file_path = "user://haul_shots_save.json"
	GameState.reset()
	var weather := "drizzle"
	var takes := HaulNight.HOLD
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			folder = arg.trim_prefix("--out=")
		elif arg.begins_with("--weather="):
			weather = arg.trim_prefix("--weather=")
		elif arg.begins_with("--takes="):
			takes = int(arg.trim_prefix("--takes="))
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_out = (load(NightOut.SCENE) as PackedScene).instantiate()
	add_child(_out)
	_out.focus_pause.allowed = func() -> bool: return false  # The window opens without the focus
	_out.rng.seed = 11
	_out.cast_off(weather)
	pad = HaulPad.new(SteerPlayer.Skill.AVERAGE, _out.rng)
	pad.takes = takes

func _process(delta: float) -> void:
	if _out.night.stage == HaulNight.Stage.HOME:
		print("%6.1f s  home with %d aboard, %d CR to sell" % [_seconds, _out.night.results.size(), GameState.haul_value()])
		get_tree().quit()
		return
	if _out.fx.is_busy():
		return
	_seconds += delta
	pad.play(_out, delta)
	var stage := _out.night.stage
	var moment := _moment()
	if not _seen.has(moment):
		_seen[moment] = _seconds
		print("%6.1f s  %s  at %s, hour %.1f" % [_seconds, moment, _out.barge.at().round(), _out.hour])
	if _seen[moment] < INF and _seconds - float(_seen[moment]) > float(SETTLES[stage]):
		_seen[moment] = INF
		if DisplayServer.get_name() != "headless":
			RenderingServer.force_draw(false)
			var picture := get_viewport().get_texture().get_image()
			picture.resize(1280, roundi(1280.0 * picture.get_height() / picture.get_width()))
			picture.save_png(folder.path_join(moment + ".png"))
	if _seconds > GIVES_UP:
		push_error("The night never ended")
		get_tree().quit(1)

func _moment() -> String:
	var night := _out.night
	var aboard := night.results.size()
	match night.stage:
		HaulNight.Stage.HAULING:
			_out.wants_full = aboard == 1
			var haul := night.current.haul
			return "%d-2-hauling-%s" % [aboard, "%02d" % floori(haul.lift / 12.0) if haul.hooked else "hook"]
		HaulNight.Stage.UP:
			return "%d-3-up" % aboard
	if night.is_homeward:
		return "%d-1-homeward-%d" % [aboard, floori(night.daybreak() * 5.0)]
	return "%d-1-sailing-%d" % [aboard, floori(_out.barge.position.length() / 60.0)]
