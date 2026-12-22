class_name BiteSwirl
extends MeshInstance3D
# A bite, as the water shows it: a swirl round the float, and how the float moves in it. Each kind of bite
# (FishDb.bite_kind) has its own, so you can tell what's down there before you set the hook: a light fish tugs in
# quick jabs, a heavy one drags the float under and away, and a rare one circles with it, glowing.

const SHADER := preload("res://world/look/water/bite_swirl.gdshader")
const KINDS := {
	"light": {"radius": 0.65, "spin": 4.0, "strength": 0.6, "hollow": Color(0.01, 0.03, 0.05)},
	"heavy": {"radius": 1.35, "spin": 2.5, "strength": 0.8, "hollow": Color(0.0, 0.01, 0.02)},
	"rare": {"radius": 0.95, "spin": 5.5, "strength": 0.6, "hollow": Color(0.75, 0.42, 0.12)},
}
const OPEN_SECONDS := 0.15
const CLOSE_SECONDS := 0.6
const WATER_Y := 0.03
const FLECKS_A_METRE := 5.0

var kind := ""  # What's biting, or "" for nothing
var _seconds := 0.0
var _look: ShaderMaterial

func _init() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	mesh = plane
	_look = ShaderMaterial.new()
	_look.shader = SHADER
	material_override = _look
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

func open(bite_kind: String, at: Vector3) -> void:
	kind = bite_kind
	_seconds = 0.0
	visible = true
	global_position = Vector3(at.x, WATER_Y, at.z)
	_look.set_shader_parameter("hollow", KINDS[kind].hollow)
	_look.set_shader_parameter("grain", FLECKS_A_METRE * float(KINDS[kind].radius))
	_look.set_shader_parameter("strength", 0.0)

func close() -> void:
	kind = ""

func strength() -> float:
	return float(_look.get_shader_parameter("strength")) if visible else 0.0

func advance(delta: float) -> void:
	if not visible:
		return
	_seconds += delta
	var target := 0.0
	if kind != "":
		var look: Dictionary = KINDS[kind]
		target = look.strength
		scale = Vector3.ONE * float(look.radius) * lerpf(0.4, 1.0, ease(minf(_seconds / 0.4, 1.0), 0.4))
		_look.set_shader_parameter("turned", _seconds * float(look.spin))
	var shown := move_toward(strength(), target, delta / (OPEN_SECONDS if kind != "" else CLOSE_SECONDS))
	_look.set_shader_parameter("strength", shown)
	visible = kind != "" or shown > 0.0

# Where the float is, from where it sat: x across, y up, z away from the rod
func float_offset() -> Vector3:
	return offset_for(kind, _seconds)

static func offset_for(bite_kind: String, seconds: float) -> Vector3:
	match bite_kind:
		"light":
			return Vector3(0.0, -0.16 - 0.14 * sin(seconds * 24.0), 0.0)
		"heavy":
			var taken := smoothstep(0.0, 0.35, seconds)
			return Vector3(0.0, -0.6 * taken, 0.7 * smoothstep(0.1, 1.0, seconds))
		"rare":
			var out := 0.35 * smoothstep(0.0, 0.25, seconds)
			return Vector3(sin(seconds * 7.0) * out, -0.14, (1.0 - cos(seconds * 7.0)) * out)
	return Vector3.ZERO
