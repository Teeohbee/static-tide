class_name HaulPilot
extends Node
# Takes the prototype's pictures and plays it by itself. After `--`: --stills=<folder>, and --only=<text> for just those with that
# in their names; --plays=<skill> plays a night through a made-up pad, with --film=<folder> for a picture at every turn of it,
# --takes=<count> to go home sooner, and --full, --lamp and --swell for its switches. Godot's --fixed-fps 20 plays it faster.

const SETTLES := 12  # Frames
const FROM := Vector2(-380, 84)
const BEARING := 96.0  # Degrees, 90 east
const DUSK := 19.6
const NIGHT := 21.8
const SIGNS: Array[Vector3] = [Vector3(30, 11, 3.2), Vector3(60, -9, 6.0)]  # Metres off, degrees to starboard, and how wide

var sail: Node3D
var pictures := ""
var only := ""
var film := ""
var pad: HaulPad
var _seconds := 0.0
var _seen := {}

static func asked_for(for_sail: Node3D) -> HaulPilot:
	var pilot := HaulPilot.new()
	pilot.sail = for_sail
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stills="):
			pilot.pictures = arg.trim_prefix("--stills=")
		if arg.begins_with("--only="):
			pilot.only = arg.trim_prefix("--only=")
		if arg.begins_with("--film="):
			pilot.film = arg.trim_prefix("--film=")
		if arg.begins_with("--plays="):
			for_sail.rng.seed = 11
			pilot.pad = HaulPad.new(SteerPlayer.Skill[arg.trim_prefix("--plays=").to_upper()], for_sail.rng)
			for more in OS.get_cmdline_user_args():
				if more.begins_with("--takes="):
					pilot.pad.takes = int(more.trim_prefix("--takes="))
		if arg == "--full":
			for_sail.wants_full = true
		if arg == "--lamp":
			for_sail.haul_look().signs = HaulLook.Signs.LAMP_ONLY
		if arg == "--swell":
			for_sail.weather.turn_to("swell")
	if pilot.pictures == "" and pilot.pad == null:
		pilot.free()
		return null
	return pilot

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280, 800)
	if pictures != "":
		_take_pictures.call_deferred()
	else:
		sail.cast_off()

func _process(delta: float) -> void:
	if pad == null:
		return
	_seconds += delta
	pad.play(sail, delta)
	var night: HaulNight = sail.night
	var haul := night.current.haul if night.current != null else null
	var moment := "%d-%s" % [night.results.size(), ["1-sailing", "2-hauling", "4-up", "5-home"][night.stage]]
	if haul != null and night.stage == HaulNight.Stage.HAULING:
		moment += "-%d" % (floori(haul.lift / 12.0) if haul.hooked else -1)
	if night.stage == HaulNight.Stage.SAILING and night.can_hook(sail.at(), sail.speed()):
		moment += "-beside"
	if not _seen.has(moment):
		_seen[moment] = _seconds
		print("%6.1f s  %s  at %s, %.2f h" % [_seconds, moment, sail.at().round(), sail.hour])
	if film != "" and _seen[moment] < INF and _seconds - _seen[moment] > (1.6 if "hauling" in moment else 2.4):
		_seen[moment] = INF
		_save(film.path_join(moment + ".png"))
	if night.stage == HaulNight.Stage.HOME and _seconds > 20.0 and _seen[moment] == INF or _seconds > 900.0:
		get_tree().quit()

func _save(path: String) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(path)

func _take_pictures() -> void:
	sail.set_process(false)
	for signs: HaulLook.Signs in HaulLook.Signs.values():
		for sea: String in ["calm", "swell"]:
			for at_night: bool in [false, true]:
				for lit in SIGNS.size():
					await _still_water(signs, sea, at_night, lit)
	for sea: String in ["calm", "swell"]:
		for look_back: Array in [["washline", Vector2(-470, 137), 74.0, NIGHT], ["halfway", Vector2(-250, 72), 78.0, NIGHT], ["close", Vector2(-90, 48), 62.0, 29.3]]:
			var picture := "home-%s-%s" % [look_back[0], sea]
			if only != "" and not only in picture:
				continue
			_put_the_tug(look_back[1], look_back[2])
			(sail.look as HaulLook).still.clear()
			sail.weather.turn_to(sea)
			await _snap(picture, look_back[3])
	get_tree().quit()

func _still_water(signs: HaulLook.Signs, sea: String, at_night: bool, lit: int) -> void:
	var picture := "%s-%s-%s-lamp%d" % [["afar", "lamp"][signs], sea, "night" if at_night else "dusk", roundi(SIGNS[lit].x)]
	if only != "" and not only in picture:
		return
	_put_the_tug(FROM, BEARING)
	var look := sail.look as HaulLook
	look.signs = signs
	look.still.clear()
	for sign_at in SIGNS:
		var way := _towards(BEARING + sign_at.y)
		look.still.append(Vector3(FROM.x + way.x * sign_at.x, FROM.y + way.y * sign_at.x, sign_at.z))
	look.beam_way = _towards(BEARING + SIGNS[lit].y)
	sail.weather.turn_to(sea)
	await _snap(picture, NIGHT if at_night else DUSK)

static func _towards(bearing: float) -> Vector2:
	return Vector2(sin(deg_to_rad(bearing)), -cos(deg_to_rad(bearing)))

func _put_the_tug(at: Vector2, bearing: float) -> void:
	sail.barge.position = Vector3(at.x, 0, at.y)
	sail.barge.heading = -deg_to_rad(bearing)
	sail.barge.velocity = Vector3.ZERO

func _snap(picture: String, hour: float) -> void:
	sail.show_hour(hour)
	sail._move_the_city()
	sail.sea.time = 40.0
	sail._blow(0.0, true)
	for settle in 2:
		sail.rig.snap(CameraRig.Shot.SAIL)
		for frame in SETTLES:
			await get_tree().process_frame
	_save(pictures.path_join(picture + ".png"))
