class_name NightWake
extends BargeWake
# The wake laid over the swell

const LIFT := 0.05

var sea: NightSea

func update(speed_share: float, delta: float) -> void:
	super(speed_share, delta)
	var barge := get_parent_node_3d()
	for arm in _bow_arms:
		var at := barge.global_transform * Vector3(arm.position.x, 0, arm.position.z)
		var ahead := barge.global_transform * Vector3(arm.position.x, 0, arm.position.z - 0.8)
		arm.position.y = _over(at) + LIFT
		arm.rotation.x = atan((_over(ahead) - _over(at)) / 0.8)
	_spray.position.y = 0.25 + _over(barge.global_transform * Vector3(0, 0, BOW))

func _over(at: Vector3) -> float:
	return sea.height(Vector2(at.x, at.z))

func _draw_ribbon() -> void:
	_ribbon.clear_surfaces()
	var pieces := trail.ribbon()
	if pieces.size() < 2:
		return
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for piece in pieces:
		var middle: Vector3 = (piece.left + piece.right) * 0.5
		var fade := Color(1, 1, 1, piece.alpha * (1.0 + sea.swell * 1.6))
		for side: String in ["left", "right"]:
			var at: Vector3 = middle + (piece[side] - middle) * (1.0 + sea.swell * 0.5)
			at.y = _over(at) + LIFT
			_ribbon.surface_set_color(fade)
			_ribbon.surface_set_uv(Vector2(0.0 if side == "left" else 1.0, piece.life))
			_ribbon.surface_add_vertex(at)
	_ribbon.surface_end()
