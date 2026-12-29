class_name MooredTug
extends Barge
# RHODA at Home. When she comes and goes you're stood at the console, as you are at sea.

func _init() -> void:
	hull_shape = OpenWater.new()

func _ready() -> void:
	super()
	rod_mount.visible = false
	fisher.visible = false
	HaulTug.stand_at_the_console(self)

func _pose_the_fisher(_delta: float) -> void:
	if fisher.visible:
		HaulTug.hold_the_levers(self, [0.0, 0.3])
