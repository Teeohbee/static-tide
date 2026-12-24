class_name FindsLook
extends NightLook
# The night's look, with the signs, the lamp the tug sweeps and the light on the hook

const SIGNS := 16
const BEAM_REACH := 62.0
const HOOK_LIGHT := 4.5

enum Sort { SHAPE, STILL, TIDE, LAMP }

const SORTS := {Sort.SHAPE: "A shape below", Sort.STILL: "Still water", Sort.TIDE: "The tide's V", Sort.LAMP: "Sweep the lamp"}

var sort := Sort.STILL
var signs: Array[Vector3] = []  # x, z, how wide
var tide := Vector2(0.9, -0.44).normalized()  # Always runs the same way, so it can be learned
var beam_way := Vector2(0, -1)
var hook_at := Vector3.INF  # Where the hook's light is, while hauling

func _init() -> void:
	super()
	_picture = FindsPicture.new()

func _apply() -> void:
	super()
	var numbers := PackedFloat32Array()
	for i in SIGNS:
		var it := signs[i] if i < signs.size() else Vector3.ZERO
		numbers.append_array([it.x, it.y, it.z, float(sort) if i < signs.size() else 0.0])
	numbers.append_array([tide.x, tide.y, 0, 0])
	var lit := 1.0 if sort == Sort.LAMP and hook_at == Vector3.INF else 0.0
	numbers.append_array([beam_way.x, beam_way.y, lit, BEAM_REACH])
	var from := tug.global_position if tug != null else Vector3.ZERO
	numbers.append_array([from.x, 3.2, from.z, 0])
	numbers.append_array([hook_at.x, hook_at.z, 1, 0] if hook_at != Vector3.INF else [0, 0, 0, 0])
	(_picture as FindsPicture).show_signs(numbers)

func _tug_lamp() -> Vector4:
	if hook_at == Vector3.INF:
		return super()
	return Vector4(hook_at.x, hook_at.y, hook_at.z, HOOK_LIGHT)
