class_name DeckMachine
extends Node
# Moves the console and lifting gear with the haul: levers, dials, the drum and the line in the water

const PUSHES := 0.5  # Radians a lever leans
const LEVER_TAKES := 0.07  # Seconds
const DRUM_RADIUS := 0.165
const LINE_LEANS := 0.055  # Radians for each metre the load is across
const LINE_TRAILS := 0.03  # And for each metre a second it's moving
const SHIVERS := 0.02
const RISES := 1.5  # Seconds
const STARTS := -0.7  # Height of the hook as it breaks the surface
const ENDS := 2.0
const SWINGS_OUT := 0.9  # Seconds
const SWINGS_IN := 1.4
const PAYS_OUT := 3.0  # Metres a second at the drum

var hull: Node3D
var rhoda: Rhoda
var load_dial: GaugeFace
var worth_dial: GaugeFace
var levers: Array[float] = [0.0, 0.0]  # How far each is over: the hook's from -1 to 1, the lift's 0 to 1
var water := DeckWater.new()
var _time := 0.0
var _catch: Node3D
var _line_leans := 0.0
var _hangs := 0.0  # The catch's tilt
var _rose := 0.0
var _arm := 0.0  # 0 stowed to 1 out over the side

func _ready() -> void:
	hull.add_child(water)

func lower(going: WinchDrop, delta: float) -> void:
	_time += delta
	_swing(1.0, SWINGS_OUT, delta)
	_ease_levers(0.0, -0.6 if going.is_paying_out() else 0.0, delta)
	load_dial.share = 0.04
	worth_dial.share = 1.0
	if going.is_paying_out():
		rhoda.part("drum").rotate_x(PAYS_OUT / DRUM_RADIUS * delta)
	rhoda.hang_the_line(going.height(), Basis(Vector3.RIGHT, 0.03 * sin(_time * 1.9)))

func _swing(to: float, takes: float, delta: float) -> void:
	_arm = move_toward(_arm, to, delta / takes)
	rhoda.swing(_arm)

func follow(haul: SteerHaul, hold: bool, move: float, delta: float) -> void:
	_time += delta
	_swing(1.0, SWINGS_OUT * 0.4, delta)
	_ease_levers(clampf(move, -1.0, 1.0), 1.0 if hold else 0.0, delta)
	load_dial.share = clampf(haul.tension * 0.8 + haul.hurt * 0.35, 0.0, 1.0) if haul.hooked else 0.04
	worth_dial.share = haul.condition
	rhoda.part("drum").rotate_x(-haul.speed / DRUM_RADIUS * delta)
	water.stir(haul.lift / SteerHaul.DEEP, haul.across)
	var leans := 0.0
	if haul.hooked:
		leans = haul.across * LINE_LEANS + haul.across_speed * LINE_TRAILS + haul.hurt * SHIVERS * sin(_time * 50.0)
	var across := Basis(Vector3.UP, DeckKit.TURNED) * Vector3.BACK
	_line_leans = lerpf(_line_leans, leans, 1.0 - exp(-delta * 9.0))
	rhoda.hang_the_line(WinchDrop.UNDER, Basis(across, _line_leans))

# Under way: the hook's hauled up out of the water and the levers go with the helm
func stow(rudder: float, throttle: float, delta: float) -> void:
	_time += delta
	_swing(0.0, SWINGS_IN, delta)
	_ease_levers(rudder, maxf(throttle, 0.0), delta)
	load_dial.share = 0.04
	_line_leans = 0.0
	rhoda.hang_the_line(Rhoda.STOWED, Basis(Vector3.RIGHT, 0.03 * sin(_time * 1.9)))

# Hangs what was lifted on the line, just under the water
func surface(haul: SteerHaul, catch: Node3D) -> void:
	drop()
	_catch = catch
	_hangs = haul.tilt
	_rose = 0.0
	hull.add_child(_catch)
	water.break_surface(SteerHaul.bounds(haul.outline()).size.x * SalvageModel.SMALLER)
	_bring_up(haul, 0.0)

func drop() -> void:
	water.settle()
	if _catch != null:
		_catch.queue_free()
		_catch = null

# The catch stays where it's put, and the line lets it go
func hand_over() -> void:
	_catch = null

func _bring_up(haul: SteerHaul, delta: float) -> void:
	_time += delta
	_swing(1.0, SWINGS_OUT * 0.4, delta)
	_rose = minf(_rose + delta / RISES, 1.0)
	_hangs = lerpf(_hangs, haul.hangs_at() + 0.04 * sin(_time * 1.7), 1.0 - exp(-delta * 1.6))
	var at := lerpf(STARTS, ENDS, 1.0 - pow(1.0 - _rose, 3.0))
	rhoda.hang_the_line(at, Basis.IDENTITY)
	var line := rhoda.part("line").position
	_catch.transform = hung_from(Vector3(line.x, at, line.z), _hangs)
	_ease_levers(0.0, 0.0, delta)
	if _rose < 1.0:
		rhoda.part("drum").rotate_x(-3.0 * (1.0 - _rose) * delta / DRUM_RADIUS)
	load_dial.share = 0.3

func hold_up(haul: SteerHaul, delta: float) -> void:
	if _catch != null:
		_bring_up(haul, delta)

func _ease_levers(to_hook: float, to_lift: float, delta: float) -> void:
	var ease_to := 1.0 - exp(-delta / LEVER_TAKES)
	levers[0] = lerpf(levers[0], to_hook, ease_to)
	levers[1] = lerpf(levers[1], to_lift, ease_to)
	for i in 2:
		rhoda.part(["hook_lever", "lift_lever"][i]).basis = Basis(Vector3.UP, DeckKit.TURNED) * lever_leans(levers, i)

static func hung_from(end: Vector3, tilt: float) -> Transform3D:
	var hangs := Transform3D(Basis(Vector3.UP, DeckKit.TURNED) * Basis(Vector3.BACK, -tilt), end)
	return hangs.translated_local(Vector3.DOWN * SteerHaul.STROP * SalvageModel.SMALLER)

# The hook's lever goes side to side, the lift's comes towards you
static func lever_leans(over: Array[float], i: int) -> Basis:
	return Basis(Vector3.BACK, -over[0] * PUSHES) if i == 0 else Basis(Vector3.RIGHT, over[1] * PUSHES)
