class_name HomePassageMode
extends ZoneMode
# RHODA pulling away from Home's edge or coming alongside. A, back or pause skips it.

const SETS_OFF_TO := Vector3(13.0, 0, 16.0)
const SETS_OFF_HEADING := -2.2
const LEAVES := 3.8  # Seconds
const COMES_FROM := Vector3(-14.0, 0, 17.5)
const COMES_IN_HEADING := -1.15
const ARRIVES := 4.2
const LEAVING_EYES: Array[Vector3] = [Vector3(-7.5, 3.4, 14.0), Vector3(-6.2, 4.4, 15.0)]
const ARRIVING_EYE := Vector3(12.5, 4.0, 18.0)
const LOOKS_AT := Vector3(0, 2.0, 0)  # Over the tug's middle

signal over

var passage: Passage
var _is_leaving := false

func leave() -> void:
	_is_leaving = true
	_start(Passage.new(RooftopPlan.TUG, RooftopPlan.TUG_HEADING, SETS_OFF_TO, SETS_OFF_HEADING, LEAVES, false))

func arrive() -> void:
	_is_leaving = false
	_start(Passage.new(COMES_FROM, COMES_IN_HEADING, RooftopPlan.TUG, RooftopPlan.TUG_HEADING, ARRIVES, true))

func _start(way: Passage) -> void:
	passage = way
	zone.barge.can_move = true
	zone.barge.fisher.visible = true
	zone.camera_rig.hold = true
	_place()

func process(_delta: float, input: WardInput) -> void:
	if passage != null and (input.act_pressed or input.just_pressed("back") or input.just_pressed("pause")):
		passage.skip()

# Runs under a fade too, so she's already moving as the picture opens and still is as it goes
func advance(delta: float) -> void:
	if passage == null or zone.fx.is_shut():
		return
	passage.step(delta)
	_place()
	if passage.is_fading() if _is_leaving else passage.is_over():
		over.emit()

func finish() -> void:
	passage = null
	zone.barge.can_move = false
	zone.barge.velocity = Vector3.ZERO
	zone.camera_rig.hold = false

func _place() -> void:
	zone.barge.position = passage.at()
	zone.barge.heading = passage.heading()
	zone.barge.velocity = passage.velocity()
	zone.barge.power = 1.0
	var t := smoothstep(0.0, 1.0, passage.time / passage.seconds)
	var rests := (zone.camera_rig as HomeCamera).rests_at(RooftopPlan.TUG, RooftopPlan.TUG_HEADING)
	var eye := LEAVING_EYES[0].lerp(LEAVING_EYES[1], t) if _is_leaving else ARRIVING_EYE.lerp(rests.origin, t)
	var watching := Transform3D(Basis.looking_at(passage.at() + LOOKS_AT - eye), eye)
	zone.camera.global_transform = watching if _is_leaving else watching.interpolate_with(rests, smoothstep(0.7, 1.0, t))
