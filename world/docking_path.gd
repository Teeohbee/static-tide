class_name DockingPath
extends RefCounted
# The barge easing into a mooring: a curve that leaves along the barge's heading and arrives along the mooring's,
# slow at both ends.

# t from 0 to 1; returns {position, heading}
static func pose(from_position: Vector3, from_heading: float, to_position: Vector3, to_heading: float, t: float) -> Dictionary:
	var s := smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))
	var gap := Vector3(to_position.x - from_position.x, 0, to_position.z - from_position.z)
	var reach := gap.length() * 0.6
	var leave := _forward(from_heading) * reach
	if leave.dot(gap) < 0.0:  # Facing away: no backing off first, head straight for it
		leave = gap * 0.6
	var arrive := _forward(to_heading) * reach
	if arrive.dot(gap) < 0.0:
		arrive = -arrive  # Come in along the quay whichever way the mooring faces
	var p := _hermite(from_position, leave, to_position, arrive, s)
	return {"position": Vector3(p.x, 0, p.z), "heading": lerp_angle(from_heading, to_heading, s)}

static func _forward(heading: float) -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

static func _hermite(p0: Vector3, m0: Vector3, p1: Vector3, m1: Vector3, s: float) -> Vector3:
	var s2 := s * s
	var s3 := s2 * s
	return (2 * s3 - 3 * s2 + 1) * p0 + (s3 - 2 * s2 + s) * m0 + (-2 * s3 + 3 * s2) * p1 + (s3 - s2) * m1
