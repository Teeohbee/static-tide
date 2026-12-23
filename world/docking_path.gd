class_name DockingPath
extends RefCounted
# The barge easing into a mooring: a curve that leaves along the barge's heading and arrives along the mooring's,
# slow at the end, and at the start too unless it comes in under way. It lies whichever way round is nearer.

const SWINGS := [0.6, 0.35, 0.1]  # How wide the curve swings, widest first
const CHECKS := 12
const SCRAPE := -0.35  # Metres into something that's too far, for a hull

# t from 0 to 1; returns {position, heading}
static func pose(from_position: Vector3, from_heading: float, to_position: Vector3, to_heading: float, t: float, swing := 0.6, under_way := 0.0) -> Dictionary:
	var u := clampf(t, 0.0, 1.0)
	var s := lerpf(smoothstep(0.0, 1.0, u), 1.0 - (1.0 - u) * (1.0 - u), under_way)
	var gap := Vector3(to_position.x - from_position.x, 0, to_position.z - from_position.z)
	var reach := gap.length() * swing
	var leave := _forward(from_heading) * reach
	if leave.dot(gap) < 0.0:  # Facing away: no backing off first, head straight for it
		leave = gap * swing
	var arrive := _forward(to_heading) * reach
	if arrive.dot(gap) < 0.0:
		arrive = -arrive  # Come in along the quay whichever way the mooring faces
	var p := _hermite(from_position, leave, to_position, arrive, s)
	return {"position": Vector3(p.x, 0, p.z), "heading": lerp_angle(from_heading, to_heading, s)}

# The end of the mooring's line nearer to how the barge already lies
static func way_round(from_heading: float, mooring: float) -> float:
	return mooring if absf(angle_difference(from_heading, mooring)) <= PI / 2 else wrapf(mooring + PI, -PI, PI)

# The widest swing that keeps clear of everything on the way in, or the clearest there is
static func clear_swing(from_position: Vector3, from_heading: float, to_position: Vector3, to_heading: float) -> float:
	var best: float = SWINGS[0]
	var most := -INF
	for swing: float in SWINGS:
		var room := INF
		for i in range(1, CHECKS):
			var at := pose(from_position, from_heading, to_position, to_heading, float(i) / CHECKS, swing)
			room = minf(room, WardPlaces.hull_clearance(at.position, at.heading))
		if room > SCRAPE:
			return swing
		if room > most:
			most = room
			best = swing
	return best

static func _forward(heading: float) -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

static func _hermite(p0: Vector3, m0: Vector3, p1: Vector3, m1: Vector3, s: float) -> Vector3:
	var s2 := s * s
	var s3 := s2 * s
	return (2 * s3 - 3 * s2 + 1) * p0 + (s3 - 2 * s2 + s) * m0 + (-2 * s3 + 3 * s2) * p1 + (s3 - s2) * m1
