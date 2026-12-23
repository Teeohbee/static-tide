class_name FisherFigure
extends Node3D
# The fisher on foot: the same model that fishes from the barge's bow (HarbourCast.fisher), feet at the origin,
# facing -z.
#
# Animation hook: animate(stride, phase, speed, delta) is called every frame by the Walker. stride is 0 standing
# still and 1 at a full walk; phase counts steps, each whole number a foot coming down (even the left, odd the
# right); speed is metres a second. Each foot is planted for one step while the body passes over it and swings
# through the next, the legs solved to reach it, so it doesn't slide. At a jog a foot is down for half a step and
# the body is in the air for the rest. Standing, the fisher idles (FigureIdle).

const SPEC := {
	"archetype": "broad_coat", "build": 0.8,
	"skin": Color8(0xa8, 0x67, 0x3f), "ear": Color8(0x95, 0x58, 0x3a),
	"coat": Color(0.85, 0.62, 0.12), "coat_len": 0.55, "hat": "knit", "hat_color": Color8(0x2a, 0x8a, 0x80), "hat_band": Color8(0x21, 0x70, 0x68),
	"trousers": Color(0.06, 0.12, 0.14), "shoes": Color(0.1, 0.08, 0.06), "hair": Color8(0x1a, 0x14, 0x11),
	"scarf": Color(0.08, 0.3, 0.32), "lift": 0.06, "head": "fisher",
}
const FIDGET := "sky"
const ARM_AT_EASE := {"upper_arm_r": Vector3(0.05, 0, 0.16), "forearm_r": Vector3(0.3, 0, 0)}
const LIFT := 0.1  # How high a swinging foot comes up
const ARM_SWING := 0.35
const LEAN := 0.08
const JOG_CONTACT := 0.5  # The share of a step a jogging foot is down for
const JOG_LIFT := 0.24
const JOG_HOP := 0.04
const JOG_CROUCH := 0.08  # Knees bent throughout, so the head stays nearly level
const JOG_KNEE := 0.95
const JOG_ARM_SWING := 0.75
const JOG_ELBOW := 1.4
const JOG_LEAN := 0.2
const SOFT_KNEE := 0.985  # How much of the leg's length a walking step uses, so the knee never locks
const CLIP_GONE_BY := 0.5  # The stride by which the walk has taken over from the idle clip
const SETTLE_SPEED := 0.15  # Below this the feet settle back under the body

var stand: Node3D
var idle: FigureIdle
var _segs: Dictionary
var _pelvis_rest: Vector3
var _legs := {}
var _rig: HarbourFigure

static func spec(pose: int) -> Dictionary:
	var s := SPEC.duplicate()
	s["pose"] = pose
	return s

func _init() -> void:
	stand = HarbourCast.fisher()
	add_child(stand)
	_segs = stand.get_meta("segments")
	_pelvis_rest = _segs.pelvis.position
	for side: String in ["l", "r"]:
		var thigh: Node3D = _segs["thigh_" + side]
		var shin: Node3D = _segs["shin_" + side]
		var hip := _pelvis_rest + thigh.position
		var knee := shin.position
		var ankle: Vector3 = shin.get_meta("tip")
		_legs[side] = {"hip": hip, "knee": knee, "ankle": ankle, "foot": hip + knee + ankle,
			"reach": Vector2((knee + ankle).y, (knee + ankle).z).length()}
	idle = FigureIdle.attach(stand, FIDGET)
	idle.auto = false
	_rig = HarbourFigure.rig_of(stand)
	_rig.hush_arm("r")  # The clip holds up a rod this one leaves aboard
	_rig.stance = ARM_AT_EASE

func animate(stride: float, phase: float, speed := -1.0, delta := 0.0) -> void:
	if speed < 0.0:
		speed = stride * Walker.SPEED
	var w := clampf(stride, 0.0, 1.0)
	var length := Walker.step_length(speed)
	var jog := Walker.jog_share(speed)
	var contact := lerpf(1.0, JOG_CONTACT, jog)
	var lift := lerpf(LIFT, JOG_LIFT, jog)
	var airborne := maxf(fposmod(phase, 1.0) - contact, 0.0) / maxf(1.0 - contact, 0.001)
	var hop := JOG_HOP * sin(airborne * PI) * jog
	var plant := smoothstep(0.0, SETTLE_SPEED, speed)  # Feet travel with the body, settling only as it stops
	var feet := {}
	var drop := JOG_CROUCH * jog
	for side: String in ["l", "r"]:
		var leg: Dictionary = _legs[side]
		var c := fposmod(phase - (0.0 if side == "l" else 1.0), 2.0)
		var offset: Vector3
		if c < contact:
			offset = Vector3(0, 0, length * (c - contact * 0.5))
		else:
			var u := (c - contact) / (2.0 - contact)
			offset = Vector3(0, lift * sin(u * PI), length * contact * (0.5 - smoothstep(0.0, 1.0, u)))
		var foot: Vector3 = leg.foot + offset * plant
		feet[side] = foot
		var dz: float = foot.z - leg.hip.z
		var reach: float = leg.reach * lerpf(1.0, lerpf(SOFT_KNEE, JOG_KNEE, jog), plant)
		drop = maxf(drop, leg.hip.y - (foot.y + sqrt(maxf(reach * reach - dz * dz, 0.0))))
	var swing := cos(fposmod(phase, 2.0) * PI) * w
	var lean := lerpf(LEAN, JOG_LEAN, jog)
	var arm := lerpf(ARM_SWING, JOG_ARM_SWING, jog)
	var elbow := lerpf(0.25, JOG_ELBOW, jog)
	var gait := {
		"torso": Vector3(-lean * w, 0.05 * swing, 0),
		"head": Vector3(lean * 0.7 * w, -0.05 * swing, 0),
		"upper_arm_l": Vector3(-arm * swing, 0, 0),
		"upper_arm_r": Vector3(arm * swing, 0, 0),
		"forearm_l": Vector3(elbow * w, 0, 0),
		"forearm_r": Vector3(elbow * w, 0, 0),
	}
	for side: String in ["l", "r"]:
		var leg: Dictionary = _legs[side]
		var hip: Vector3 = leg.hip - Vector3(0, drop, 0)
		var angles := _solve_leg(leg.knee, leg.ankle, feet[side] - hip)
		gait["thigh_" + side] = Vector3(angles.x, 0, 0)
		gait["shin_" + side] = Vector3(angles.y, 0, 0)
	var pose := idle.step(delta)
	for seg: String in pose:
		gait[seg] = gait.get(seg, Vector3.ZERO) + (pose[seg] as Vector3) * (1.0 - w)
	_rig.still = smoothstep(0.0, CLIP_GONE_BY, w)
	FigurePose.apply(stand, gait)
	_segs.pelvis.position = _pelvis_rest - Vector3(0, drop - hop, 0)
	_segs.torso.scale.y = lerpf(idle.breath(), 1.0, w)

# Thigh and shin turns (about x, from rest) that put the ankle at target, measured from the hip, knee forward.
# knee is the rest hip-to-knee, ankle the rest knee-to-ankle.
static func _solve_leg(knee: Vector3, ankle: Vector3, target: Vector3) -> Vector2:
	var thigh0 := Vector2(knee.y, knee.z)
	var shin0 := Vector2(ankle.y, ankle.z)
	var a := thigh0.length()
	var b := shin0.length()
	var d := Vector2(target.y, target.z)
	var dist := clampf(d.length(), absf(a - b) + 0.000001, a + b - 0.000001)
	var dir := d.normalized()
	var bend := acos(clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0))
	var one := dir.rotated(bend) * a
	var other := dir.rotated(-bend) * a
	var thigh := one if one.y < other.y else other
	var shin := dir * dist - thigh
	var th := thigh.angle() - thigh0.angle()
	var sh := shin.angle() - shin0.angle() - th
	return Vector2(wrapf(th, -PI, PI), wrapf(sh, -PI, PI))
