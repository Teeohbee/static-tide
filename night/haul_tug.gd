class_name HaulTug
extends NightTug
# The tug with the console aboard: the fisher stands at it, and steers from its levers under way

# In the console's frame
const STANDS := Vector3(-0.60, 0.6, 0.90)
const HANDLE := Vector3(0, 0.14, 0)

const DIPS := 0.05  # Radians towards the line under a full load
const SITS := 0.06  # Metres
const JOLTS := 0.035

var machine: DeckMachine
var at_work := false
var pulled := 0.0  # The line's load, 0 to 1
var _dipped := 0.0
var _jolt := 0.0

func _ready() -> void:
	super()
	rod_mount.visible = false
	stand_at_the_console(self)

# She's steered standing, so there's no going to sit at the tiller
func go_to_helm() -> void:
	pass

func _process(delta: float) -> void:
	super(delta)
	if not at_work:
		machine.stow(_rudder, _throttle, delta)
	_dipped = lerpf(_dipped, pulled, 1.0 - exp(-delta * 4.0))
	_jolt *= exp(-3.5 * delta)
	hull.rotation.z -= _dipped * DIPS - _jolt * JOLTS * sin(bob_time * 14.0)
	hull.position.y -= _dipped * SITS

func knock(force: float) -> void:
	_jolt = maxf(_jolt, force)

func _pose_the_fisher(_delta: float) -> void:
	hold_the_levers(self, machine.levers)

static func stand_at_the_console(tug: Barge) -> void:
	tug.fisher.position = DeckKit.console() * STANDS
	tug.fisher.rotation.y = DeckKit.TURNED - 0.35
	HarbourFigure.rig_of(tug.fisher_figure).stance = FEET_APART

static func hold_the_levers(tug: Barge, over: Array[float]) -> void:
	FigurePose.apply(tug.fisher_figure, {"torso": Vector3(-0.12, 0, 0), "head": Vector3(-0.08, -0.3, 0)})
	var here := tug.fisher.transform.affine_inverse()
	for i in 2:
		var side: String = ["l", "r"][i]
		HarbourFigure.grip(tug.fisher_figure, side, here * (DeckKit.console() * (DeckKit.LEVERS[i] + DeckMachine.lever_leans(over, i) * HANDLE)), Vector3.UP, ELBOW_HINTS[side])
