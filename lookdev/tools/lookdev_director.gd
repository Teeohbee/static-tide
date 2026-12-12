extends Node3D
## Drives the look-dev scene: camera shots, slow drift, rain and quality toggles,
## and a screenshot mode for headless captures:
##   godot --path . res://lookdev/lookdev_rain_neon.tscn -- --capture=<dir> [--look=graded|retro_graded|raw|retro|anime|noir]

const SHOTS := [
	# name, camera position, look-at target, fov
	["third_person", Vector3(1.5, 2.5, 9.8), Vector3(-0.3, 1.5, -10.0), 60.0],
	["puddle_low", Vector3(5.4, 0.35, -6.0), Vector3(4.6, 1.6, -20.0), 58.0],
	["wide_canal", Vector3(-2.5, 9.0, 16.0), Vector3(0.5, 2.0, -24.0), 55.0],
	["neon_close", Vector3(-1.8, 2.0, -12.0), Vector3(-7.6, 4.4, -16.5), 50.0],
]

@export var drift := true

@onready var _camera: Camera3D = $Camera
@onready var _env: NightRainEnvironment = $NightRainEnvironment
@onready var _hud: Label = $HUD/Label

var _shot := 0
var _t := 0.0
var _capture_dir := ""
var _only := -1
var _use_fxaa := true
var _look := "graded"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture_dir = arg.trim_prefix("--capture=")
		elif arg.begins_with("--only="):
			_only = int(arg.trim_prefix("--only=")) - 1
		elif arg.begins_with("--look="):
			_look = arg.trim_prefix("--look=")
		elif arg == "--msaa":
			_use_fxaa = false
		elif arg == "--deck":
			_env.quality = NightRainEnvironment.Quality.STEAM_DECK
	if _use_fxaa:
		# MSAA (the project default) drops screen-space reflections off the canal
		# and dims thin neon tubes. FXAA keeps both. Pass --msaa to compare.
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	if _look != "raw":
		LookPresets.apply(_look, self, _env, $Grade/Rect)
	_set_shot(0)
	if _capture_dir != "":
		drift = false
		_hud.visible = false
		_capture_all.call_deferred()
	_update_hud()


func _set_shot(i: int) -> void:
	_shot = wrapi(i, 0, SHOTS.size())
	_t = 0.0
	_place_camera(0.0)


func _place_camera(offset: float) -> void:
	var s: Array = SHOTS[_shot]
	var pos: Vector3 = s[1]
	var target: Vector3 = s[2]
	var side := (target - pos).cross(Vector3.UP).normalized()
	_camera.global_position = pos + side * sin(offset) * 0.6 + Vector3.UP * sin(offset * 0.7) * 0.15
	_camera.look_at(target)
	_camera.fov = s[3]


func _process(delta: float) -> void:
	if drift:
		_t += delta * 0.15
		_place_camera(_t)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			_set_shot(event.keycode - KEY_1)
		KEY_SPACE, KEY_RIGHT:
			_set_shot(_shot + 1)
		KEY_R:
			_env.rain = 0.0 if _env.rain > 0.75 else (_env.rain + 0.5 if _env.rain > 0.0 else 0.35)
		KEY_Q:
			_env.quality = (NightRainEnvironment.Quality.HIGH
					if _env.quality == NightRainEnvironment.Quality.STEAM_DECK
					else NightRainEnvironment.Quality.STEAM_DECK)
		KEY_D:
			drift = not drift
		KEY_L:
			# toggle the low-res retro filter over the graded look
			var gm := ($Grade/Rect as ColorRect).material as ShaderMaterial
			gm.set_shader_parameter("mode", 0 if int(gm.get_shader_parameter("mode")) == 1 else 1)
		KEY_H:
			_hud.visible = not _hud.visible
	_update_hud()


func _update_hud() -> void:
	_hud.text = "Shot %d/%d: %s   [1-4/Space] shot   [R] rain %.0f%%   [Q] quality: %s   [D] drift   [L] retro filter   [H] hide" % [
		_shot + 1, SHOTS.size(), SHOTS[_shot][0], _env.rain * 100.0,
		"Steam Deck" if _env.quality == NightRainEnvironment.Quality.STEAM_DECK else "High"]


func _capture_all() -> void:
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	var suffix := ("_" + _look if _look != "graded" else "") + ("_deck" if _env.quality == NightRainEnvironment.Quality.STEAM_DECK else "")
	for i in SHOTS.size():
		if _only >= 0 and i != _only:
			continue
		_set_shot(i)
		# let particles, SSR history and volumetric fog settle
		for f in 90:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := _capture_dir.path_join("%02d_%s%s.png" % [i + 1, SHOTS[i][0], suffix])
		img.save_png(path)
		print("saved ", path)
	get_tree().quit()
