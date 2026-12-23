extends Node
# The fisher's head and neck under the mockup's cameras and lights, to diff against the mockup's head-only render.
#   godot --path . res://tools/head_check.tscn -- --cam=close --light=hard --out=/path/head.png [--figure] [--who=ID]
# --who shows one of the cast whole instead, framed on the face: player, or any id HarbourCast.play knows.
# The mockup faces +z, the figure -z, so its cameras and lights turn half round; three.js intensities are per pi.

const CAMS := {
	"close": [Vector3(0.55, 1.68, 0.95), Vector3(0.02, 1.66, 0.04), 26.0],
	"close_low": [Vector3(0.42, 1.55, 0.78), Vector3(0.0, 1.67, 0.03), 28.0],
	"hero": [Vector3(1.1, 0.95, 2.5), Vector3(0, 1.25, 0), 32.0],
	"front": [Vector3(0.0, 1.66, 1.0), Vector3(0.0, 1.66, 0.0), 26.0],
	"profile": [Vector3(0.95, 1.66, 0.0), Vector3(0.0, 1.66, 0.0), 26.0],
	"back": [Vector3(0.0, 1.66, -1.0), Vector3(0.0, 1.66, 0.0), 26.0],
}
# key [colour, three.js intensity, from], rim the same, fill [sky, ground, intensity]
const LIGHTS := {
	"hard": [[0xfff1dc, 3.6, Vector3(2.6, 2.4, 0.9)], [0xb8dcff, 3.2, Vector3(-2.4, 1.6, -1.0)], [0x5070b0, 0x100808, 0.22]],
	"neon": [[0xffc9a8, 2.6, Vector3(2.2, 2.2, 1.2)], [0xff3b8b, 4.2, Vector3(-2.2, 1.4, -1.6)], [0x3a4ea0, 0x050408, 0.35]],
	"day": [[0xfff4e0, 3.2, Vector3(1.4, 3.0, 2.0)], [0xbfe3ff, 1.0, Vector3(-1.5, 2.0, -1.5)], [0x9fc0ff, 0x302618, 0.55]],
	"dusk": [[0xffb15a, 3.2, Vector3(1.4, 2.4, 2.2)], [0x4fd1c5, 2.6, Vector3(-1.8, 2.0, -1.6)], [0x6a5a9a, 0x0a0810, 0.3]],
}
const BACKGROUND := 0x14182a
const SIZE := 800
const BONE_TO_FACE := 0.11

func _ready() -> void:
	var cam_name := "close"
	var light_name := "hard"
	var out_path := "/tmp/head.png"
	var whole := false
	var who := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cam="):
			cam_name = arg.trim_prefix("--cam=")
		elif arg.begins_with("--light="):
			light_name = arg.trim_prefix("--light=")
		elif arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
		elif arg.begins_with("--who="):
			who = arg.trim_prefix("--who=")
		elif arg == "--figure":
			whole = true
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var L: Array = LIGHTS[light_name]
	vp.add_child(_environment(L[2]))
	var planed := FigureKit.make(FisherFigure.spec(FigureKit.Pose.STAND))
	vp.add_child(planed)
	var figure := planed
	var rise := 0.0
	if who != "":
		whole = true
		figure = HarbourCast.fisher() if who == "player" else HarbourCast.play(who)
		vp.add_child(figure)
		var skeleton := HarbourFigure.skeleton_of(figure)
		var head_at := skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin
		rise = head_at.y - (planed.get_meta("segments").head as Node3D).global_position.y - BONE_TO_FACE
		vp.remove_child(planed)
		planed.free()
	for child in figure.find_children("Body*", "GeometryInstance3D", true, false):
		(child as GeometryInstance3D).set_instance_shader_parameter("lift", 0.0)
	if not whole:
		var head: Node3D = figure.get_meta("segments").head
		for mi: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
			mi.visible = head.is_ancestor_of(mi)
	vp.add_child(_light(L[0], true))
	vp.add_child(_light(L[1], false))
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.fov = CAMS[cam_name][2]
	vp.add_child(cam)
	cam.look_at_from_position(_flip(CAMS[cam_name][0]) + Vector3.UP * rise, _flip(CAMS[cam_name][1]) + Vector3.UP * rise, Vector3.UP)
	cam.current = true
	_capture.call_deferred(vp, out_path)

# A half turn about y, the same as the head's
static func _flip(p: Vector3) -> Vector3:
	return Vector3(-p.x, p.y, -p.z)

func _environment(fill: Array) -> WorldEnvironment:
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type sky;\nuniform vec3 top;\nuniform vec3 bottom;\nvoid sky() { COLOR = mix(bottom, top, 0.5 * EYEDIR.y + 0.5); }"
	mat.shader = sh
	# Sky ambient ignores ambient_light_energy
	mat.set_shader_parameter("top", _lin(fill[0]) * fill[2] / PI)
	mat.set_shader_parameter("bottom", _lin(fill[1]) * fill[2] / PI)
	var sky := Sky.new()
	sky.sky_material = mat
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.hex(BACKGROUND << 8 | 0xff)
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = e
	return we

static func _lin(hex: int) -> Vector3:
	var c := Color.hex(hex << 8 | 0xff).srgb_to_linear()
	return Vector3(c.r, c.g, c.b)

func _light(spec: Array, shadows: bool) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.light_color = Color.hex(int(spec[0]) << 8 | 0xff)
	l.light_energy = float(spec[1]) / PI
	l.shadow_enabled = shadows
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.shadow_bias = 0.2  # Swept against the mockup's PCF soft shadows
	l.shadow_normal_bias = 1.0
	l.directional_shadow_max_distance = 4.0
	l.look_at_from_position(_flip(spec[2]), Vector3.ZERO, Vector3.UP)
	return l

func _capture(vp: SubViewport, out_path: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out_path)
	print("saved ", out_path)
	get_tree().quit()
