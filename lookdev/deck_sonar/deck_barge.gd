class_name DeckBarge
extends NightBarge
# The tug moored over a contact, with the fisher stood at the sonar instead of the tiller

# In the console's frame
const STANDS := Vector3(-0.66, 0.6, 0.98)
const KEYS := [Vector3(-0.5, 1.56, 0.5), Vector3(-0.2, 1.56, 0.5)]

func _ready() -> void:
	super()
	tiller.visible = false
	(hull.get_node("Locker") as Node3D).visible = false
	rod_mount.visible = false
	dressing.visible = false
	(hull.get_node("Tug") as Node3D).visible = false
	fisher.position = DeckKit.console() * STANDS
	fisher.rotation.y = DeckKit.TURNED - 0.35
	HarbourFigure.rig_of(fisher_figure).stance = FEET_APART

func _pose_the_fisher(_delta: float) -> void:
	FigurePose.apply(fisher_figure, {"torso": Vector3(-0.12, 0, 0), "head": Vector3(-0.08, -0.3, 0)})
	var here := fisher.transform.affine_inverse()
	for i in 2:
		FigurePose.reach(fisher_figure, ["l", "r"][i], here * (DeckKit.console() * (KEYS[i] as Vector3)), ELBOW_HINTS[["l", "r"][i]])
