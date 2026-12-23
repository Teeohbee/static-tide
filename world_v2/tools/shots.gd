extends Node3D
# Stills of the new ward from the reference's own cameras, at its own moment:
#   godot --path . res://world_v2/tools/shots.tscn -- --out=<folder> [--set=wide|views|all] [--only=<name>,<name>]
# --game draws the water and rain the way the game does. --eye=<name>:x,y,z,yaw,pitch,hour,rain (any number of times)
# takes stills from anywhere instead.
# Then world_v2/tools/compare.sh <folder> puts each beside its reference.

const TIMES := {"1-dawn": 6.25, "2-midday": 12.5, "3-dusk": 19.25, "4-night": 23.5, "midday": 12.5, "dusk": 19.25, "night": 23.5}
const WIDE_EYE := [0, 6, 22, 0, 0.018]
# x, y, z, yaw, pitch
const VIEWS := {
	"side-right": [23, 8.5, 24, 0.66, 0.02], "side-left": [-34, 11, 22, -0.95, -0.05], "above-front": [1, 37, 21, 0.02, -0.92],
	"above-corner": [24, 34, 20, 0.74, -0.72], "above-plan": [1, 80, -14, 0, -1.571], "water-at-the-boat": [4.2, 1.2, 11, 0.22, 0.10],
	"water-facing-the-city": [1.2, 1.3, -19, -0.05, 0.20],
}
const VIEW_SHOTS := ["above-corner-midday", "above-corner-night", "above-front-midday", "above-front-night", "above-plan-midday",
	"side-left-midday", "side-left-night", "side-right-dusk", "side-right-midday", "side-right-night", "water-at-the-boat-midday",
	"water-at-the-boat-night-rain", "water-at-the-boat-night", "water-facing-the-city-midday", "water-facing-the-city-night"]
const HALF_HEIGHT := 0.54  # At one metre
const MOMENT := 14.0
const SETTLE := 4

var _look := WardLook.new()
var _camera := Camera3D.new()
var _view := SubViewport.new()

func _ready() -> void:
	var out := "user://shots"
	var which := "wide"
	var only := PackedStringArray()
	var own := []
	_look.lines_on_the_lens = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--set="):
			which = arg.trim_prefix("--set=")
		elif arg == "--game":
			_look.lines_on_the_lens = false
		elif arg.begins_with("--eye="):
			var words := arg.trim_prefix("--eye=").split(":")
			var numbers := Array(words[1].split_floats(","))
			own.append([words[0], numbers[5], numbers[6] > 0.5, numbers.slice(0, 5)])
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(out)
	var ward: WardSet = (load("res://world_v2/ward_set.tscn") as PackedScene).instantiate()
	add_child(ward)
	_view.size = Vector2i(1920, 1080)
	_view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_camera.fov = rad_to_deg(2.0 * atan(HALF_HEIGHT))
	_camera.near = 0.5
	_camera.far = 1600.0
	_view.add_child(_camera)
	_look.time = MOMENT
	_look.clock_running = false
	add_child(_look)
	_look.follow(_camera)
	ward.animate(MOMENT)
	_look.lamps_moved()
	var shots := []
	if which != "views":
		for time: String in ["1-dawn", "2-midday", "3-dusk", "4-night"]:
			for weather: String in ["dry", "rain"]:
				shots.append(["%s-%s" % [time, weather], time, weather == "rain", WIDE_EYE])
	if which != "wide":
		for shot: String in VIEW_SHOTS:
			var words := shot.trim_suffix("-rain").rsplit("-", true, 1)
			shots.append([shot, words[1], shot.ends_with("-rain"), VIEWS[words[0]]])
	if not own.is_empty():
		shots = own
	for shot: Array in shots:
		if only.is_empty() or shot[0] in only:
			await _take(shot, out)
	get_tree().quit()

func _take(shot: Array, out: String) -> void:
	_look.hour = TIMES[shot[1]] if shot[1] is String else shot[1]
	_look.rain = 1.0 if shot[2] else 0.0
	var eye: Array = shot[3]
	_camera.position = Vector3(eye[0], eye[1], eye[2])
	_camera.basis = Basis.from_euler(Vector3(eye[4], eye[3], 0), EULER_ORDER_YXZ)
	for i in SETTLE:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_view.get_texture().get_image().save_png("%s/%s.png" % [out, shot[0]])
	print("saved ", shot[0])
