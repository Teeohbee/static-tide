class_name MooredTug
extends Barge
# RHODA at Home. When she comes and goes you're at the tiller, as you are at sea.

const HARD_OVER := 0.5  # Radians a second she turns with the tiller right over

var _was_heading := 0.0

func _init() -> void:
	hull_shape = OpenWater.new()

func _ready() -> void:
	super()
	rod_mount.visible = false
	fisher.visible = false
	HarbourFigure.rig_of(fisher_figure).stance = FEET_APART

func _pose_the_fisher(delta: float) -> void:
	var turning := angle_difference(_was_heading, heading) / maxf(delta, 0.001)
	_was_heading = heading
	if fisher.visible:
		HaulTug.man_the_tug(self, 0.0, Vector2(clampf(-turning / HARD_OVER, -1.0, 1.0), 0.0), [0.0, 0.0], delta)
