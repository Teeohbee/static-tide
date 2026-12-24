class_name DeckBarge
extends NightBarge
# The tug moored over a contact, with the fisher stood at the sonar instead of the tiller

# In the console's frame
const STANDS := Vector3(-0.60, 0.6, 0.90)
const HANDLE := Vector3(0, 0.14, 0)

const DIPS := 0.05  # Radians towards the line under a full load
const SITS := 0.06  # Metres
const JOLTS := 0.035

var machine: DeckMachine
var pulled := 0.0  # The line's load, 0 to 1
var _dipped := 0.0
var _jolt := 0.0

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

func _process(delta: float) -> void:
	super(delta)
	_dipped = lerpf(_dipped, pulled, 1.0 - exp(-delta * 4.0))
	_jolt *= exp(-3.5 * delta)
	hull.rotation.z -= _dipped * DIPS - _jolt * JOLTS * sin(bob_time * 14.0)
	hull.position.y -= _dipped * SITS

func knock(force: float) -> void:
	_jolt = maxf(_jolt, force)

func _pose_the_fisher(_delta: float) -> void:
	FigurePose.apply(fisher_figure, {"torso": Vector3(-0.12, 0, 0), "head": Vector3(-0.08, -0.3, 0)})
	var here := fisher.transform.affine_inverse()
	for i in 2:
		var side: String = ["l", "r"][i]
		HarbourFigure.grip(fisher_figure, side, here * (DeckKit.console() * (DeckKit.LEVERS[i] + _handle(i))), Vector3.UP, ELBOW_HINTS[side])

func _handle(i: int) -> Vector3:
	return DeckMachine.lever_leans(machine.levers, i) * HANDLE if machine != null else HANDLE
