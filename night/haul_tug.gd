class_name HaulTug
extends NightTug
# The tug with the console aboard: the fisher steers from the tiller, and steps over to the console to haul

# In the console's frame
const STANDS := Vector3(-0.60, 0.6, 0.90)
const HANDLE := Vector3(0, 0.14, 0)
const STEERS_FROM := Vector3(-0.53, 0.6, 3.6)  # In the hull's frame
const HAND_AT_REST := Vector3(0.27, 0.78, -0.06)
const STEPS_ACROSS := 0.7  # Seconds
const PUT_OVER := 0.6  # Radians the tiller's pushed to port, clear of the console
const STEP := {"thigh": 0.35, "shin": -0.6}

const DIPS := 0.05  # Radians towards the line under a full load
const SITS := 0.06  # Metres
const JOLTS := 0.035

var machine: DeckMachine
var at_work := false
var pulled := 0.0  # The line's load, 0 to 1
var _dipped := 0.0
var _jolt := 0.0
var _across := 0.0  # 0 at the tiller to 1 at the console

func _ready() -> void:
	super()
	rod_mount.visible = false
	HarbourFigure.rig_of(fisher_figure).stance = FEET_APART

# She's steered standing up, from her own tiller
func go_to_helm() -> void:
	pass

func _process(delta: float) -> void:
	super(delta)
	if not at_work:
		machine.stow(delta)
	_dipped = lerpf(_dipped, pulled, 1.0 - exp(-delta * 4.0))
	_jolt *= exp(-3.5 * delta)
	hull.rotation.z -= _dipped * DIPS - _jolt * JOLTS * sin(bob_time * 14.0)
	hull.position.y -= _dipped * SITS

func knock(force: float) -> void:
	_jolt = maxf(_jolt, force)

func _pose_the_fisher(delta: float) -> void:
	_across = move_toward(_across, 1.0 if at_work else 0.0, delta / STEPS_ACROSS)
	man_the_tug(self, _across, Vector2.ZERO if at_work else Vector2(_rudder, _throttle), machine.levers, delta)

# across is 0 at the tiller to 1 at the console, and helm the rudder and throttle
static func man_the_tug(tug: Barge, across: float, helm: Vector2, levers: Array[float], delta: float) -> void:
	var fisher_at := tug.fisher
	var figure := tug.fisher_figure
	var over := smoothstep(0.0, 1.0, across)
	var steering := tug.helm_pose.step(helm.x, helm.y, delta)
	tug.rhoda.steer(lerpf(tug.helm_pose.rudder * TILLER_SWING, PUT_OVER, over))
	fisher_at.position = STEERS_FROM.lerp(DeckKit.console() * STANDS, over)
	fisher_at.rotation.y = lerpf(0.0, DeckKit.TURNED - 0.35, over)
	var pose := FigurePose.blend({"torso": steering.torso, "head": steering.head}, {"torso": Vector3(-0.12, 0, 0), "head": Vector3(-0.08, -0.3, 0)}, over)
	var lifts := sin(across * TAU)
	for side: String in ["l", "r"]:
		var lift := maxf(lifts if side == "l" else -lifts, 0.0)
		pose["thigh_" + side] = Vector3(STEP.thigh * lift, 0, 0)
		pose["shin_" + side] = Vector3(STEP.shin * lift, 0, 0)
	FigurePose.apply(figure, pose)
	var here := fisher_at.transform.affine_inverse()
	var tiller_at := tug.rhoda.tiller_grip()
	var along := tiller_at.basis * (RhodaKit.TILLER_GRIP - RhodaKit.TILLER_BEND).normalized()
	HarbourFigure.grip(figure, "l", (here * tiller_at.origin).lerp(here * lever_at(levers, 0), over), (here.basis * along).slerp(Vector3.UP, over), ELBOW_HINTS.l)
	if across > 0.0:
		HarbourFigure.grip(figure, "r", HAND_AT_REST.lerp(here * lever_at(levers, 1), over), Vector3.UP, ELBOW_HINTS.r)
	else:
		HarbourFigure.let_go(figure, "r")
		FigurePose.reach(figure, "r", HAND_AT_REST, ELBOW_HINTS.r)

static func lever_at(levers: Array[float], i: int) -> Vector3:
	return DeckKit.console() * (DeckKit.LEVERS[i] + DeckMachine.lever_leans(levers, i) * HANDLE)
