class_name HaulPilot
extends Node
# Takes the prototype's pictures. After `--`: --stills=<folder>, and --only=<text> for just those with that in their names.

const SETTLES := 12  # Frames
const FROM := Vector2(-380, 84)
const BEARING := 96.0  # Degrees, 90 east
const DUSK := 19.6
const NIGHT := 21.8
const SIGNS: Array[Vector3] = [Vector3(30, 11, 3.2), Vector3(60, -9, 6.0)]  # Metres off, degrees to starboard, and how wide

var sail: Node3D
var pictures := ""
var only := ""

static func asked_for(for_sail: Node3D) -> HaulPilot:
	var pilot := HaulPilot.new()
	pilot.sail = for_sail
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stills="):
			pilot.pictures = arg.trim_prefix("--stills=")
		if arg.begins_with("--only="):
			pilot.only = arg.trim_prefix("--only=")
	if pilot.pictures == "":
		pilot.free()
		return null
	return pilot

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_take_pictures.call_deferred()

func _take_pictures() -> void:
	sail.set_process(false)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280, 800)
	for signs: HaulLook.Signs in HaulLook.Signs.values():
		for sea: String in ["calm", "swell"]:
			for at_night: bool in [false, true]:
				for lit in SIGNS.size():
					await _still_water(signs, sea, at_night, lit)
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
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(pictures.path_join(picture + ".png"))
