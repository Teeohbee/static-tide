class_name DeckMachine
extends Node
# Moves the console and lifting gear with the haul: levers, dials, the drum and the line in the water

const PUSHES := 0.5  # Radians a lever leans
const LEVER_TAKES := 0.07  # Seconds
const DRUM_RADIUS := 0.165
const LINE_LEANS := 0.055  # Radians for each metre the load is across
const LINE_TRAILS := 0.03  # And for each metre a second it's moving
const SHIVERS := 0.02

var hull: Node3D
var load_dial: GaugeFace
var worth_dial: GaugeFace
var levers: Array[float] = [0.0, 0.0]  # How far each is over: the hook's from -1 to 1, the lift's 0 to 1
var _time := 0.0

func _ready() -> void:
	_part("line").rotation_order = EULER_ORDER_XYZ

func _part(part_name: String) -> Node3D:
	return hull.get_node(part_name) as Node3D

func follow(haul: SteerHaul, hold: bool, move: float, delta: float) -> void:
	_time += delta
	var ease_to := 1.0 - exp(-delta / LEVER_TAKES)
	levers[0] = lerpf(levers[0], clampf(move, -1.0, 1.0), ease_to)
	levers[1] = lerpf(levers[1], 1.0 if hold else 0.0, ease_to)
	for i in 2:
		_part(["hook_lever", "lift_lever"][i]).basis = Basis(Vector3.UP, DeckKit.TURNED) * lever_leans(levers, i)
	load_dial.share = clampf(haul.tension * 0.8 + haul.hurt * 0.35, 0.0, 1.0) if haul.hooked else 0.04
	worth_dial.share = haul.condition
	if haul.hooked:
		_part("drum").rotate_x(-haul.speed / DRUM_RADIUS * delta)
	var leans := 0.0
	if haul.hooked:
		leans = haul.across * LINE_LEANS + haul.across_speed * LINE_TRAILS + haul.hurt * SHIVERS * sin(_time * 50.0)
	var line := _part("line")
	var across := Basis(Vector3.UP, DeckKit.TURNED) * Vector3.BACK
	line.basis = line.basis.slerp(Basis(across, leans), 1.0 - exp(-delta * 9.0))

# The hook's lever goes side to side, the lift's comes towards you
static func lever_leans(over: Array[float], i: int) -> Basis:
	return Basis(Vector3.BACK, -over[0] * PUSHES) if i == 0 else Basis(Vector3.RIGHT, over[1] * PUSHES)
