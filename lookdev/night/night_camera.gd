class_name NightCamera
extends CameraRig
# The game's sailing shot, kept out of NightMap's buildings instead of the ward's

const ROOM := 1.6

var map: NightMap

func _init(rig_camera: Camera3D, rig_barge: Barge, night_map: NightMap) -> void:
	super(rig_camera, rig_barge, null, null)
	map = night_map

func _sail_target() -> Transform3D:
	var turn := Basis(Vector3.UP, yaw + swing) * Basis(Vector3.RIGHT, -tilt)
	var pivot := barge.position + SAIL_PIVOT
	var astern := turn * (SAIL_OFFSET - SAIL_PIVOT)
	var above := pivot + Vector3(0, astern.y, 0)
	var eye := pull_in(above, pivot + astern, func(p: Vector3) -> bool: return map.clearance(Vector2(p.x, p.z), true) > ROOM)
	eye.y += (1.0 - eye.distance_to(above) / Vector2(astern.x, astern.z).length()) * 1.2
	var ahead := barge.velocity / maxf(barge.max_speed, 0.01) * LOOK_AHEAD
	var focus := pivot + turn * (SAIL_FOCUS - SAIL_PIVOT) + ahead.limit_length(LOOK_AHEAD)
	return Transform3D(Basis.looking_at(focus - eye), eye)
