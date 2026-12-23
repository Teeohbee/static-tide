class_name CameraRig
extends RefCounted
# The game camera: where it wants to be for each kind of shot, and how it gets there. The ward decides which shot
# fits the moment (see Ward.camera_shot); the rig doesn't know about the ward's modes. Afloat it follows the barge
# from behind; ashore it follows the fisher and pulls in before it would go through a wall or a person. The right stick
# (look) carries the follow shots round and over what they follow, and only leans the framed ones.

enum Shot {
	TITLE,    # A slow drift along the canal behind the title screen
	SAIL,     # Behind and above the barge, turned with it
	FISHING,  # Off the side of the barge with open water, watching the line
	WALK,     # Behind the fisher on the quays, turned by the right stick
	FIRST_PERSON,  # Out of the fisher's own eyes, stood still on the quays
	SHOP,     # Inside Rui's shop: a fixed view from the door that pans a little
	TALK,     # Side on to the fisher and whoever they're talking to on the quay
	FISH_CAST,   # Low over the fisher's shoulder, looking down the cast line
	FISH_FLOAT,  # Watching the float from about six metres, with it on the left third so the overlay sits right
	FISH_FIGHT,  # Pulled back, following the float as the fish runs left and right
	FISH_LAND,   # Close on the bow as the fish comes out of the water
	REST,        # Low off the port bow, looking back at the cabin and its lamp: going to sleep and waking
}

const SAIL_OFFSET := Vector3(0, 6.0, 13.0)  # Behind and above the barge, turned with it
const FISHING_OFFSET := Vector3(8.0, 4.0, 1.5)  # Off the starboard side, to see the fisher and the line
const TURN_SPEED := 1.6  # How quickly the camera swings round behind the barge
const WALK_OFFSET := Vector3(0, 2.2, 4.6)  # Behind and a little above the fisher on foot
const FOLLOW_SPEED := 3.0  # How quickly the camera eases toward where it wants to be: 1 - exp(-k * dt), the same at any frame rate
const SAIL_FOCUS := Vector3(0, 4.6, -12.0)  # Far up the canal and at head height, so a third of the frame is facades and sky
const WALL_CLEARANCE := 1.9  # How close the sail camera comes to a tower, clear of its balconies
const ASHORE_CLEARANCE := 1.2  # Metres from a wall, unless the fisher is closer
const PAST_THE_AWNINGS := 2.5
const MAST_CLEARANCE := 2.6  # From the middle of the crane's mast
const PAST_THE_GALLERIES := 3.7
const AT_A_STALL := 1.5
const TALK_CLEARANCE := 0.9
const BARGE_TOP := 4.6
const LOOK_AHEAD := 3.0  # Metres the sail shot looks ahead of the barge at top speed
const TITLE_DRIFT_SPEED := 0.06
const REST_EYE := Vector3(-5.4, 2.6, -7.6)  # In the barge's frame
const REST_LOOK := Vector3(-0.2, 2.3, 0.2)  # The wheelhouse and the lamp on it
const CAST_EYE := Vector3(-1.5, 3.3, -0.7)  # The fishing shots, from the starboard side
const FLOAT_EYE := Vector3(1.9, 3.0, -2.6)
const FIGHT_EYE := Vector3(2.9, 3.9, 0.2)
const LAND_EYE := Vector3(2.2, 2.5, -5.6)
const ROOM_TO_SEE := 0.3
const FISH_EASE := 4.0  # The fishing shots ease as 1 - exp(-k * dt), so they settle the same at any frame rate
const FLOAT_THIRD := 0.25  # How far right of the float the float shot looks, per metre away: the float sits left

var camera: Camera3D
var barge: Barge
var walker: Walker
var walk_map: WalkMap  # The quays: where the camera may stand ashore
var yaw := 0.0  # Which way the follow shots look from, in radians about Y
var swing := 0.0  # How far round from astern the player has turned the sail shot
var tilt := 0.0  # How far over the follow shots have been raised, looking down; below 0 looks up
var glance := Vector2.ZERO  # A framed shot's lean: x to the left, y up
var _looked_at := Shot.TITLE  # The shot last looked round in
var _since_look := INF
const LOOK_SPEED := Vector2(2.4, 1.5)  # Radians a second
const WALK_TILT := Vector2(-0.35, 0.75)
const SAIL_TILT := Vector2(-0.22, 0.6)
const SAIL_PIVOT := Vector3(0, 3.0, 0)
const FIRST_PERSON_TILT := Vector2(-1.2, 1.1)
const EYES := Vector3(0, 1.62, 0)
const LOOK_UP_LIFT := 4.0  # Metres the walk shot's aim rises per radian looked up
const GLANCE := Vector2(0.35, 0.2)
const GLANCE_EASE := 6.0
const HAND_FOLLOW_SPEED := 10.0  # The follow speed with a hand on the stick, so the camera keeps up with it
const HAND_OFF_SECONDS := 0.6
const RECENTRE_AFTER := 2.5  # Seconds under way before the sail shot goes back astern
const RECENTRE_SPEED := 1.2
const DRIFT_SPEED := 0.8
const DRIFT_WITHIN := 1.8  # Never swings round to face the fisher
var hold := false  # Tools that place the camera themselves set this, and the rig leaves it alone
var talk_focus := Vector3.INF  # Who the fisher is talking to on the quay, for the TALK shot
var menu_beside := false  # A menu sits on the right: the talk shot puts the two of them on the left
const MENU_SHIFT := 1.0  # Metres the talk shot aims right of the pair when a menu is beside them
const SHOP_MENU_SHIFT := 1.6  # The same in Rui's shop, where the camera stands further back
const FISHER_CLEARANCE := 0.35  # The talk shot never looks at the speaker through the fisher's head
var push_in := 0.0  # The fishing shots lean this share of the way toward what they look at (a bite's push-in)
var _kick := 0.0  # A jolt tipping the camera up, in radians (the hook-set), dying away
var _kicked := 0.0  # How much of it the camera wears now
const KICK_FADE := 8.0  # Per second: a kick is all but gone in half a second
var _shake := 0.0  # A rattle of the camera's position (a hull bump), dying away
var _shaken := Vector3.ZERO  # The offset the camera wears now
var _shake_time := 0.0
const SHAKE_METRES := 0.08
const SHAKE_FADE := 12.0  # Per second: a shake is all but gone in a third of a second
var title_time := 0.0

func _init(rig_camera: Camera3D, rig_barge: Barge, rig_walker: Walker, rig_walk_map: WalkMap) -> void:
	camera = rig_camera
	barge = rig_barge
	walker = rig_walker
	walk_map = rig_walk_map

static func is_afloat(shot: Shot) -> bool:
	return shot in [Shot.TITLE, Shot.SAIL, Shot.FISHING, Shot.REST] or is_fishing(shot)

static func is_fishing(shot: Shot) -> bool:
	return shot in [Shot.FISH_CAST, Shot.FISH_FLOAT, Shot.FISH_FIGHT, Shot.FISH_LAND]

# Jumps straight to the shot, facing the way the barge points when afloat
func snap(shot: Shot) -> void:
	if is_afloat(shot):
		yaw = barge.heading
	_face_front()
	camera.global_transform = target(shot)
	_kicked = 0.0

func _face_front() -> void:
	swing = 0.0
	tilt = 0.0
	glance = Vector2.ZERO
	_since_look = INF

# push: the right stick, x right and y up
func look(push: Vector2, shot: Shot, delta: float) -> void:
	if shot != _looked_at:
		_looked_at = shot
		_face_front()
	_since_look = 0.0 if push != Vector2.ZERO else _since_look + delta
	var turn := push * LOOK_SPEED * delta
	match shot:
		Shot.TITLE:
			return
		Shot.WALK:
			yaw -= turn.x
			tilt = clampf(tilt - turn.y, WALK_TILT.x, WALK_TILT.y)
			if push == Vector2.ZERO:
				_drift_behind_the_fisher(delta)
		Shot.FIRST_PERSON:
			yaw -= turn.x
			tilt = clampf(tilt - turn.y, FIRST_PERSON_TILT.x, FIRST_PERSON_TILT.y)
		Shot.SAIL:
			swing = wrapf(swing - turn.x, -PI, PI)
			tilt = clampf(tilt - turn.y, SAIL_TILT.x, SAIL_TILT.y)
			if _since_look > RECENTRE_AFTER and barge.velocity.length() > 0.5:
				var left := exp(-RECENTRE_SPEED * delta)
				swing *= left
				tilt *= left
		_:
			glance = glance.lerp(Vector2(-push.x, push.y) * GLANCE, 1.0 - exp(-GLANCE_EASE * delta))

func _drift_behind_the_fisher(delta: float) -> void:
	if walker.speed() <= 0.5:
		return
	var weight := clampf(DRIFT_SPEED * delta, 0.0, 1.0)
	tilt = lerpf(tilt, 0.0, weight)
	if absf(angle_difference(yaw, walker.heading)) < DRIFT_WITHIN:
		yaw = lerp_angle(yaw, walker.heading, weight)

# Jolts the camera up by angle radians, easing back over half a second
func kick(angle: float) -> void:
	_kick += angle

# Rattles the camera, amount 0 to 1, settling over a third of a second
func shake(amount: float) -> void:
	_shake = maxf(_shake, clampf(amount, 0.0, 1.0))

# Eases toward the shot. Afloat, the camera also swings round behind the barge.
func update(delta: float, shot: Shot) -> void:
	if shot == Shot.TITLE:
		title_time += delta
	if hold:
		return
	if is_afloat(shot):
		yaw = lerp_angle(yaw, barge.heading, 1.0 - exp(-TURN_SPEED * delta))
	var ease := FISH_EASE if is_fishing(shot) else FOLLOW_SPEED
	ease = lerpf(HAND_FOLLOW_SPEED, ease, clampf(_since_look / HAND_OFF_SECONDS, 0.0, 1.0))
	var weight := 1.0 if shot == Shot.FIRST_PERSON else 1.0 - exp(-ease * delta)
	# Take the kick off, ease, then put what's left of it back, so the easing never chases the jolt
	camera.global_basis = camera.global_basis * Basis(Vector3.RIGHT, -_kicked)
	camera.global_position -= _shaken
	camera.global_transform = camera.global_transform.interpolate_with(target(shot), weight)
	_kick *= exp(-KICK_FADE * delta)
	_kicked = _kick
	camera.global_basis = camera.global_basis * Basis(Vector3.RIGHT, _kicked)
	_shake *= exp(-SHAKE_FADE * delta)
	_shake_time += delta
	var t := _shake_time
	_shaken = Vector3(sin(t * 53.0 + 0.7), sin(t * 41.0 + 1.9), sin(t * 47.0 + 3.1)) * _shake * SHAKE_METRES
	camera.global_position += _shaken

func target(shot: Shot) -> Transform3D:
	var framed := _target(shot)
	framed.basis = Basis(Vector3.UP, glance.x) * framed.basis * Basis(Vector3.RIGHT, glance.y)
	return framed

func _target(shot: Shot) -> Transform3D:
	match shot:
		Shot.TITLE:
			return _title_target()
		Shot.FISHING:
			return _fishing_target()
		Shot.WALK:
			return _walk_target()
		Shot.FIRST_PERSON:
			return Transform3D(Basis.from_euler(Vector3(-tilt, yaw, 0)), walker.global_position + EYES)
		Shot.SHOP:
			return _shop_target()
		Shot.TALK:
			return _talk_target()
		Shot.FISH_CAST:
			return _fish_cast_target()
		Shot.FISH_FLOAT:
			return _fish_float_target()
		Shot.FISH_FIGHT:
			return _fish_fight_target()
		Shot.FISH_LAND:
			return _fish_land_target()
		Shot.REST:
			return _rest_target()
	return _sail_target()

func _rest_target() -> Transform3D:
	var turn := Basis(Vector3.UP, barge.heading)
	var eye := barge.position + turn * REST_EYE
	return Transform3D(Basis.looking_at(barge.position + turn * REST_LOOK - eye), eye)

func _title_target() -> Transform3D:
	# Off the lookout, up the gap between the towers to the city
	var t := title_time * TITLE_DRIFT_SPEED
	var eye := Vector3(sin(t) * 3.0, 6.0 + sin(t * 0.7) * 0.6, 23.0 + cos(t) * 1.5)
	return Transform3D(Basis.looking_at(Vector3(0, 7.2, -40) - eye), eye)

# Behind the barge, pulled in before it would go into a building (turned side on in the side canal, say), and
# rising as it comes in so it looks down over the cabin. Under way it looks ahead the way the barge is going.
func _sail_target() -> Transform3D:
	var turn := Basis(Vector3.UP, yaw + swing) * Basis(Vector3.RIGHT, -tilt)
	var pivot := barge.position + SAIL_PIVOT
	var astern := turn * (SAIL_OFFSET - SAIL_PIVOT)
	var above := pivot + Vector3(0, astern.y, 0)
	var eye := pull_in(above, pivot + astern, is_open_astern)
	var past_the_plants := WardPlaces.off_the_wall(eye, PAST_THE_GALLERIES)
	if is_open_astern(past_the_plants):
		eye = past_the_plants
	var closeness := 1.0 - eye.distance_to(above) / Vector2(astern.x, astern.z).length()
	eye.y += closeness * 1.2
	var ahead := barge.velocity / maxf(barge.max_speed, 0.01) * LOOK_AHEAD
	ahead.y = 0.0
	var focus := pivot + turn * (SAIL_FOCUS - SAIL_PIVOT) + ahead.limit_length(LOOK_AHEAD)
	return Transform3D(Basis.looking_at(focus - eye), eye)

func _fishing_target() -> Transform3D:
	# Watch from whichever side of the barge has open water, so the quay and its clutter stay out of shot
	var offset := barge.basis * FISHING_OFFSET
	var other_side := barge.basis * (FISHING_OFFSET * Vector3(-1, 1, 1))
	if not is_open(barge.position + offset) and is_open(barge.position + other_side):
		offset = other_side
	var focus := barge.cast_point(6.0) + Vector3(0, 0.5, 0)
	var eye := pull_in(barge.position + Vector3(0, offset.y, 0), barge.position + offset, is_open_above)
	return Transform3D(Basis.looking_at(focus - eye), eye)

# --- Fishing from the bow ---

# Which side of the barge the fishing shots stand on: starboard, unless port sees more
func _open_side() -> float:
	var starboard := fishing_view(1.0)
	return -1.0 if starboard < ROOM_TO_SEE and fishing_view(-1.0) > starboard else 1.0

# How much room the fishing shots have from one side: from each one's eye to the fisher
func fishing_view(side: float) -> float:
	var fisher := _on_barge(Barge.BOW_DECK + Vector3(0, 1.2, 0))
	var room := INF
	for eye: Vector3 in [CAST_EYE, FLOAT_EYE, FIGHT_EYE, LAND_EYE]:
		room = minf(room, WardPlaces.sight_clearance(_on_barge(eye * Vector3(side, 1, 1)), fisher))
	return room

# A point on the barge, in its own frame (x to starboard, -z forward), turned with the barge's heading
func _on_barge(local: Vector3) -> Vector3:
	return barge.position + Basis(Vector3.UP, barge.heading) * local

# Where the float is, or where a middling cast would land before it's out
func _float_at() -> Vector3:
	if barge.line_out:
		return barge.bobber.global_position
	return barge.cast_point(15.0)

func _fish_cast_target() -> Transform3D:
	var side := _open_side()
	var eye := _on_barge(CAST_EYE * Vector3(side, 1, 1))  # Over the port shoulder, clear of the wheelhouse
	var focus := barge.cast_point(15.0) + Vector3(0, 0.4, 0)
	return _framed(eye, focus)

# Looking from eye at focus, leaned in by push_in
func _framed(eye: Vector3, focus: Vector3) -> Transform3D:
	var leaned := eye.lerp(focus, push_in)
	return Transform3D(Basis.looking_at(focus - leaned), leaned)

func _fish_float_target() -> Transform3D:
	var side := _open_side()
	var float_at := _float_at()
	var eye := _on_barge(FLOAT_EYE * Vector3(side, 1, 1))
	var toward := float_at - eye
	var right := toward.cross(Vector3.UP).normalized()
	var focus := float_at + right * toward.length() * FLOAT_THIRD
	return _framed(eye, focus)

func _fish_fight_target() -> Transform3D:
	var side := _open_side()
	var float_at := _float_at()
	var eye := _on_barge(FIGHT_EYE * Vector3(side, 1, 1))
	var focus := _on_barge(Barge.BOW_DECK).lerp(float_at, 0.65)
	return _framed(eye, focus)

func _fish_land_target() -> Transform3D:
	var side := _open_side()
	var eye := _on_barge(LAND_EYE * Vector3(side, 1, 1))
	var focus := _on_barge(Barge.BOW_DECK + Vector3(0, 0.9, -0.2))
	return _framed(eye, focus)

func _shop_target() -> Transform3D:
	var head := walker.global_position + Vector3(0, 1.3, 0)
	var eye := WardShop.at(WardShop.CAMERA) + Vector3(walker.position.x - WardShop.ORIGIN.x, 0, 0) * 0.35
	var focus := head.lerp(WardShop.at(Vector3(0, 1.2, -1.5)), 0.45)
	if menu_beside:
		focus += Basis.looking_at(focus - eye).x * SHOP_MENU_SHIFT
	return Transform3D(Basis.looking_at(focus - eye), eye)

func _talk_target() -> Transform3D:
	var head := walker.global_position + Vector3(0, 1.3, 0)
	var speaker := talk_focus + Vector3(0, 1.3, 0)
	var middle := (head + speaker) / 2.0
	var along := talk_focus - walker.global_position
	along.y = 0
	if along.length() > 0.01:
		along = along.normalized()
		var wishes := talk_eyes(middle, head, along)
		if WardPlaces.wall_clearance(speaker) < AT_A_STALL:
			wishes = stall_eyes(head, along) + wishes
		for wish in wishes:
			var want := WardPlaces.off_the_wall(wish, PAST_THE_AWNINGS)
			var eye := pull_in(middle, want, is_open_for_talk)
			if eye.distance_to(middle) > 2.4 and sees_both(eye, speaker, head):
				var focus := middle
				if menu_beside:
					focus += Basis.looking_at(middle - eye).x * MENU_SHIFT
				return Transform3D(Basis.looking_at(focus - eye), eye)
	return _walk_target()

# Where the talk shot would like to stand, best first: side on from either side, then over either shoulder, then from past
# the speaker
static func talk_eyes(middle: Vector3, head: Vector3, along: Vector3) -> Array[Vector3]:
	var across := along.cross(Vector3.UP).normalized()
	var eyes: Array[Vector3] = []
	for side: float in [1.0, -1.0]:
		eyes.append(middle + across * side * 3.4 + Vector3(0, 0.6, 0) - along * 1.2)
	for side: float in [1.0, -1.0]:
		eyes.append(head - along * 2.2 + across * side * 0.9 + Vector3(0, 0.45, 0))
	for side: float in [1.0, -1.0]:
		eyes.append(middle + across * side * 3.4 + Vector3(0, 0.6, 0) + along * 1.2)
	return eyes

# Someone behind a counter is seen from out over the rail, past the fisher's shoulder
static func stall_eyes(head: Vector3, along: Vector3) -> Array[Vector3]:
	var across := along.cross(Vector3.UP).normalized()
	return [head - along * 2.6 - across * 2.2 + Vector3(0, 0.4, 0), head - along * 2.6 + across * 2.2 + Vector3(0, 0.4, 0)]

# Whether the camera at eye sees the speaker past the fisher and both past the props and people on the quay
func sees_both(eye: Vector3, speaker: Vector3, fisher_head: Vector3) -> bool:
	if _distance_to_segment(fisher_head, eye, speaker) < FISHER_CLEARANCE:
		return false
	for sign: Array in WardPlaces.HANGING_SIGNS:
		if [speaker, fisher_head].any(func(head: Vector3) -> bool: return _distance_to_segment(sign[0], eye, head) < sign[1]):
			return false
	var mine := [Vector2(speaker.x, speaker.z), Vector2(fisher_head.x, fisher_head.z)]
	for circle: Array in walk_map.circles_near(walker.position.y):
		if mine.any(func(p: Vector2) -> bool: return p.distance_to(circle[0]) <= circle[1] + 0.05):
			continue
		for head_position: Vector3 in [speaker, fisher_head]:
			var a := Vector2(eye.x, eye.z)
			var b := Vector2(head_position.x, head_position.z)
			if Geometry2D.get_closest_point_to_segment(circle[0], a, b).distance_to(circle[0]) < circle[1]:
				return false
	return true

static func _distance_to_segment(p: Vector3, a: Vector3, b: Vector3) -> float:
	return Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p)

func _walk_target() -> Transform3D:
	var head := walker.global_position + Vector3(0, 1.3, 0)
	var turn := Basis(Vector3.UP, yaw)
	var behind := turn * Basis(Vector3.RIGHT, -tilt) * (WALK_OFFSET - Vector3(0, 1.3, 0))
	var eye := pull_in(walker.global_position + Vector3(0, 1.6, 0), WardPlaces.off_the_wall(head + behind, PAST_THE_AWNINGS))
	var closeness := _closeness(eye, head)
	eye = _out_of_the_clutter(eye, head)
	var focus := head + turn * Vector3(0, maxf(-tilt, 0.0) * LOOK_UP_LIFT, -1.2 - closeness)
	return Transform3D(Basis.looking_at(focus - eye), eye)

func _closeness(eye: Vector3, head: Vector3) -> float:
	return 1.0 - clampf(eye.distance_to(head) / WALK_OFFSET.length(), 0.0, 1.0)

# Pulled in close by a wall: up a little, to look down over the fisher's shoulder. Then wherever along that line, or a
# little above or below it, sees the fisher best, and never from inside an awning or some washing.
func _out_of_the_clutter(eye: Vector3, head: Vector3) -> Vector3:
	const NEAREST := 1.2
	const STEP := 0.3
	const TIGHT := 0.5
	const BAD_VIEW := 1.5
	const PER_METRE_IN := 0.5
	const PER_METRE_OFF := 0.6
	const PER_THING_IN_THE_WAY := 0.7
	var best := eye + Vector3(0, _closeness(eye, head), 0)
	if walk_map is not WardDecks:
		return best
	var decks := walk_map as WardDecks
	var away := eye.distance_to(head)
	var least := INF
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		if turn != 0.0 and least < BAD_VIEW:
			break
		var turned := head + (eye - head).rotated(Vector3.UP, turn)
		if turn != 0.0 and WardPlaces.wall_clearance(turned) < TIGHT:
			continue
		for lift: float in [0.0, 0.5, -0.5, -0.9]:
			for i in maxi(ceili((away - NEAREST) / STEP), 1):
				var point := head.lerp(turned, 1.0 - i * STEP / away)
				point.y += _closeness(point, head) + lift
				var cost := i * STEP * PER_METRE_IN + absf(lift) * PER_METRE_OFF + absf(turn)
				if cost >= least or decks.fills_the_lens(point) or _in_a_deck(point):
					continue
				for share: float in [0.25, 0.4, 0.55, 0.7, 0.85, 0.95]:
					cost += PER_THING_IN_THE_WAY * float(decks.fills_the_lens(head.lerp(point, share)))
				if cost < least:
					least = cost
					best = point
	return best

# The nearest turn to wanted_yaw that gives the walk camera its full distance, so it doesn't start inside the barge
func clear_yaw(wanted_yaw: float) -> float:
	var from := walker.global_position + Vector3(0, 1.6, 0)
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var want := WardPlaces.off_the_wall(walker.global_position + Basis(Vector3.UP, wanted_yaw + turn) * WALK_OFFSET, PAST_THE_AWNINGS)
		if pull_in(from, want).distance_to(want) < 0.3:
			return wanted_yaw + turn
	return wanted_yaw

# The furthest point toward want that the camera can see from without being inside a wall or a person
func pull_in(from: Vector3, want: Vector3, open_check := is_open) -> Vector3:
	var eye := from
	var steps := 24
	for i in range(1, steps + 1):
		var point := from.lerp(want, float(i) / steps)
		if not open_check.call(point):
			break
		eye = point
	return eye

# Whether the sail camera can be here: clear of the towers and of any deck overhead
func is_open_above(point: Vector3) -> bool:
	return WardPlaces.wall_clearance(point) > WALL_CLEARANCE and not _in_a_deck(point) \
		and Vector2(point.x, point.z).distance_to(WardPlaces.CRANE_MAST) > MAST_CLEARANCE

# The same, and not standing on a deck either
func is_open_astern(point: Vector3) -> bool:
	return is_open_above(point) and not (walk_map is WardDecks and (walk_map as WardDecks).is_on_a_deck(point))

# Whether the camera can stand here ashore: not in a person, the moored barge, a deck or a wall
func is_open(point: Vector3) -> bool:
	var flat := Vector2(point.x, point.z)
	for circle: Array in walk_map.circles_near(walker.position.y):
		if flat.distance_to(circle[0]) < circle[1] + 0.35:
			return false
	if point.y < BARGE_TOP and flat.distance_to(Vector2(walker.position.x, walker.position.z)) > 1.2:
		# The barge tied up alongside (but the fisher may be standing right by it)
		var forward := barge.forward()
		var along := clampf((point - barge.position).dot(forward), -2.9, 2.9)
		var nearest := barge.position + forward * along
		if flat.distance_to(Vector2(nearest.x, nearest.z)) < 1.7:
			return false
	return is_clear(point, minf(ASHORE_CLEARANCE, WardPlaces.wall_clearance(walker.position) - 0.1))

# The talk shot starts between two people, so it can't be stopped by them
func is_open_for_talk(point: Vector3) -> bool:
	return is_clear(point, minf(TALK_CLEARANCE, WardPlaces.wall_clearance(walker.position) - 0.1))

func is_clear(point: Vector3, from_walls: float) -> bool:
	return WardPlaces.wall_clearance(point) > from_walls and not _in_a_deck(point)

func _in_a_deck(point: Vector3) -> bool:
	return walk_map is WardDecks and (walk_map as WardDecks).is_in_a_deck(point)
