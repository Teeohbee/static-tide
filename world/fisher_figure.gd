class_name FisherFigure
extends Node3D
# The fisher on foot: the same FigureKit figure that fishes from the barge's bow (mustard raincoat, hood up),
# feet at the origin, facing -z.
#
# Animation hook: animate(stride, phase) is called every frame by the Walker. stride is 0 standing still and 1
# at a full walk; phase counts steps (one whole number per step). FigureKit figures are solid sculptures, so
# the walk is a two-frame flipbook: the mid-stride WALK pose, mirrored on every other step, and the STAND pose
# when still. Any figure with the same method plugs into the Walker.

const SPEC := {
	"archetype": "broad_coat",
	"skin": Color(0.62, 0.45, 0.34),
	"coat": Color(0.85, 0.62, 0.12), "coat_len": 0.55, "hat": "hood", "hat_color": Color(0.85, 0.62, 0.12),
	"trousers": Color(0.06, 0.12, 0.14), "shoes": Color(0.1, 0.08, 0.06), "hair": Color(0.08, 0.05, 0.04),
	"scarf": Color(0.08, 0.3, 0.32), "lift": 0.06,
}

var stand: Node3D
var walk: Node3D

static func spec(pose: int) -> Dictionary:
	var s := SPEC.duplicate()
	s["pose"] = pose
	return s

func _init() -> void:
	stand = FigureKit.make(spec(FigureKit.Pose.STAND))
	add_child(stand)
	walk = FigureKit.make(spec(FigureKit.Pose.WALK))
	walk.visible = false
	add_child(walk)

func animate(stride: float, phase: float) -> void:
	var moving := stride > 0.2
	stand.visible = not moving
	walk.visible = moving
	walk.scale.x = 1.0 if fposmod(phase, 2.0) < 1.0 else -1.0
