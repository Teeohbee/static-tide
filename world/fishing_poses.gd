class_name FishingPoses
extends RefCounted
# The fisher at the rod, beat by beat: winding back to cast, the whip and follow-through, waiting with a glance at
# the float now and then, the strike, the fight (leaning back against the tension and toward a run, the right hand
# cranking the reel) and the landing (the fish lifted and held up a moment). step() gives the body's pose
# (FigurePose) for the frame; the arms aren't in it, the barge solves them onto the rod (FigurePose.reach).

enum Beat { WAIT, WIND, WHIP, HOOK, FIGHT, LAND }

const EASE := 14.0  # Per second, toward the beat's pose
const SNAP := 40.0  # The same through the whip and the strike, so their keys show
const CRANK_TURNS := 2.0  # A second, reeling flat out
const CRANK_RADIUS := 0.05
const GLANCE_EVERY := Vector2(5.0, 9.0)
const LAND_LIFT := 0.7  # Radians the rod comes up above rest to swing the catch in

const WAIT_POSE := {"torso": Vector3(0.0, 0.0, 0.0), "head": Vector3(-0.12, 0.0, 0.0)}
const WOUND := {"torso": Vector3(0.16, -0.24, 0.0), "head": Vector3(-0.1, 0.2, 0.0)}
const WHIP := {"length": 0.5, "loop": false, "keys": [
	[0.0, WOUND],
	[0.09, {"torso": Vector3(-0.2, 0.1, 0.0), "head": Vector3(-0.22, -0.06, 0.0)}],
	[0.22, {"torso": Vector3(-0.14, 0.05, 0.0), "head": Vector3(-0.2, 0.0, 0.0)}],
	[0.5, WAIT_POSE],
]}
const HOOK := {"length": 0.35, "loop": false, "keys": [
	[0.0, WAIT_POSE],
	[0.07, {"torso": Vector3(0.28, -0.06, 0.0), "head": Vector3(0.06, 0.0, 0.0)}],
	[0.35, {"torso": Vector3(0.12, 0.0, 0.0), "head": Vector3(-0.1, 0.0, 0.0)}],
]}
const LAND := {"length": 1.4, "loop": false, "keys": [
	[0.0, WAIT_POSE],
	[0.35, {"torso": Vector3(0.18, 0.08, 0.0), "head": Vector3(0.28, 0.15, 0.0)}],
	[0.9, {"torso": Vector3(0.14, 0.12, 0.0), "head": Vector3(0.1, 0.25, 0.0)}],
	[1.4, WAIT_POSE],
]}
const GLANCE := {"length": 2.0, "loop": false, "keys": [
	[0.0, WAIT_POSE],
	[0.4, {"torso": Vector3(-0.04, 0.0, 0.0), "head": Vector3(-0.38, 0.05, 0.0)}],
	[1.4, {"torso": Vector3(-0.04, 0.0, 0.0), "head": Vector3(-0.34, -0.04, 0.0)}],
	[2.0, WAIT_POSE],
]}

var beat := Beat.WAIT
var line_out := false  # Waiting on a float: glance at it now and then
var power := 0.0
var tension := 0.0
var lean := 0.0  # The fish's run, -1 left to 1 right
var reeling := 0.0
var crank := 0.0  # Radians the reel's handle has turned
var cranking := 0.0  # 1 while the right hand's on the handle in the fight, easing to 0 after
var _t := 0.0  # Seconds into the beat
var _pose := WAIT_POSE.duplicate()
var _glance_at := 0.0
var _rng := RandomNumberGenerator.new()

func _init(rng_seed := 1) -> void:
	_rng.seed = rng_seed
	_glance_at = _rng.randf_range(GLANCE_EVERY.x, GLANCE_EVERY.y)

func wait() -> void:
	_enter(Beat.WAIT)

func wind(p_power: float) -> void:
	power = clampf(p_power, 0.0, 1.0)
	if power > 0.0:
		_enter(Beat.WIND)
	elif beat == Beat.WIND:
		_enter(Beat.WAIT)

func whip() -> void:
	_enter(Beat.WHIP, true)

func hook() -> void:
	_enter(Beat.HOOK, true)

func fight(p_tension: float, p_lean: float, p_reeling: float) -> void:
	tension = clampf(p_tension, 0.0, 1.0)
	lean = clampf(p_lean, -1.0, 1.0)
	reeling = clampf(p_reeling, 0.0, 1.0)
	if beat != Beat.HOOK:
		_enter(Beat.FIGHT)

func land() -> void:
	_enter(Beat.LAND, true)

# This frame's body pose, from rest
func step(delta: float) -> Dictionary:
	_t += delta
	var clip := _clip()
	if not clip.is_empty() and _t >= float(clip["length"]):
		_enter(Beat.FIGHT if beat == Beat.HOOK else Beat.WAIT)
	if beat == Beat.FIGHT:
		crank += reeling * CRANK_TURNS * TAU * delta
	cranking = move_toward(cranking, 1.0 if beat == Beat.FIGHT else 0.0, delta * 4.0)
	var snap := beat == Beat.WHIP or beat == Beat.HOOK
	_pose = FigurePose.blend(_pose, target(), 1.0 - exp(-(SNAP if snap else EASE) * delta))
	return _pose

# Where this beat wants the body now, before easing
func target() -> Dictionary:
	match beat:
		Beat.WIND:
			return FigurePose.blend(WAIT_POSE, WOUND, power)
		Beat.FIGHT:
			return {
				"torso": Vector3(0.06 + 0.2 * tension, -0.1 * lean, -0.12 * lean * (0.4 + 0.6 * tension)),
				"head": Vector3(-0.1, -0.12 * lean, 0.0),
			}
		Beat.WAIT:
			if line_out and _t >= _glance_at:
				if _t - _glance_at >= float(GLANCE["length"]):
					_glance_at = _t + _rng.randf_range(GLANCE_EVERY.x, GLANCE_EVERY.y)
				else:
					return FigurePose.sample(GLANCE, _t - _glance_at)
			return WAIT_POSE
	return FigurePose.sample(_clip(), _t)

# How far above rest the rod is raised while landing: up, held a moment, back down
func rod_lift() -> float:
	if beat != Beat.LAND:
		return 0.0
	var up := smoothstep(0.0, 0.35, _t)
	var down := smoothstep(0.9, 1.4, _t)
	return LAND_LIFT * (up - down)

# The right hand's place on the reel's handle, from its grip, in the rod's own space: the rod runs along +y, the
# handle turning on the side toward the fisher (+z)
func crank_offset() -> Vector3:
	return Vector3(0.0, sin(crank), 1.0 - cos(crank)) * CRANK_RADIUS * cranking

func _clip() -> Dictionary:
	match beat:
		Beat.WHIP:
			return WHIP
		Beat.HOOK:
			return HOOK
		Beat.LAND:
			return LAND
	return {}

func _enter(p_beat: Beat, again := false) -> void:
	if beat == p_beat and not again:
		return
	beat = p_beat
	_t = 0.0
	if beat == Beat.WAIT:
		_glance_at = _rng.randf_range(GLANCE_EVERY.x, GLANCE_EVERY.y)
