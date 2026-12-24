class_name DeckKit
extends WardKit
# The tug with her working deck cleared for the sonar, its console, lamp and davit. The hull's frame: bow to -z, starboard +x.

const CONSOLE_AT := Vector3(0.35, 0.0, 3.0)
const TURNED := -0.64  # The screen faces aft and to port
# In the console's own frame, the screen facing +z
const SCREEN_AT := Vector3(0, 2.04, 0.335)
const SCREEN := Vector2(1.12, 0.84)
const DIALS: Array[Vector3] = [Vector3(0.82, 2.31, 0.31), Vector3(0.82, 2.005, 0.31)]
const DIAL := 0.23
const LEVERS: Array[Vector3] = [Vector3(-0.56, 1.495, 0.47), Vector3(-0.30, 1.495, 0.5)]
const LAMP := Vector3(-0.98, 2.36, 0.62)
# In the hull's frame
const SPOT := Vector3(3.27, 0, 3.94)  # Where the line goes in
const HEAD := Vector3(3.27, 2.75, 3.94)
const LINE_OUT := Vector3(0.12, 0, 0)  # The line's side of the sheave
const LINE_LONG := 3.0
const WINCH := Vector3(0.52, 0.95, 3.88)
const WORK_LAMP := Vector3(2.9, 2.35, 3.9)
const WORK_LIGHT := 2.6
const SCREEN_LIGHT := Vector3(-0.19, 1.95, 3.72)  # Just in front of the sonar's screen
const SCREEN_GLOWS := 1.5

func _init() -> void:
	super(77)
	on_the_boat = true

static func console() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, TURNED), CONSOLE_AT)

static func lamp_at() -> Vector3:
	return console() * LAMP

# A light on the hull as the shaders take it: where it is in the world, and how bright
static func light_on(hull: Node3D, at: Vector3, bright: float) -> Vector4:
	var p := hull.global_transform * at
	return Vector4(p.x, p.y, p.z, bright)

func build() -> void:
	push(0, 0, 0, PI / 2.0)
	begin_part("tug")
	WardTug._hull(self)
	WardTug._deck(self)
	WardTug._tyres(self)
	WardTug._wheelhouse(self)
	end_part()
	pop()
	begin_part("deck")
	_canopy()
	_davit()
	_winch()
	_leads()
	push(CONSOLE_AT.x, 0, CONSOLE_AT.z, TURNED)
	_cabinet()
	_monitor()
	_hanging_lamp()
	pop()
	end_part()
	for i in 2:
		var at := console() * LEVERS[i]
		push(at.x, at.y, at.z, TURNED)
		begin_part("deck")
		box(Vector3(0, 0.02, 0), Vector3(0.17, 0.05, 0.24), "nboard", Role.TANK, EXACT)
		box(Vector3(0, 0.048, 0), Vector3(0.03, 0.01, 0.2), "steel", Role.METAL, EXACT)
		end_part()
		begin_part(["hook_lever", "lift_lever"][i])
		_lever(["sheet3", "nred"][i])
		end_part()
		pop()

func _canopy() -> void:
	for x: float in [-1.1, 1.15]:
		pillar(Vector3(x, 0.6, 2.25), 0.04, 0.04, 2.15, "wood2", Role.WOOD)
	pillar(Vector3(1.15, 0.6, 3.75), 0.04, 0.04, 2.0, "wood2", Role.WOOD)
	for i in 5:
		box(Vector3(0.02, 2.80 - i * 0.035, 2.2 + i * 0.4), Vector3(2.6, 0.05, 0.42), ["wood2", "rust"][i % 2], Role.SHEET, {"exact": true, "turn_x": 0.09})

func _cabinet() -> void:
	box(Vector3(0.1, 1.0, -0.05), Vector3(1.7, 0.86, 0.7), "wood", Role.WOOD, EXACT)
	box(Vector3(0.1, 1.46, 0.08), Vector3(1.84, 0.07, 1.05), "wood2", Role.WOOD, EXACT)
	_recorder()
	tube(Vector3(-0.42, 0.79, 0.3), Vector3(-0.42, 0.79, 0.335), 0.17, 0.155, "cloth1", Role.TANK, {"sides": 18, "exact": true})
	tube(Vector3(-0.42, 0.79, 0.33), Vector3(-0.42, 0.79, 0.342), 0.125, 0.125, "nboard", Role.TANK, {"sides": 18, "exact": true})
	for i in 3:
		box(Vector3(-0.42, 0.86 - i * 0.07, 0.345), Vector3(0.2 - absf(i - 1.0) * 0.04, 0.022, 0.012), "cloth1", Role.TANK, EXACT)
	for i in 4:
		box(Vector3(0.05 + i * 0.12, 0.79, 0.305), Vector3(0.05, 0.24, 0.02), "nboard", Role.TANK, EXACT)
	for i in 3:
		box(Vector3(0.1, 1.3 - i * 0.12, 0.31), Vector3(1.7, 0.12, 0.03), ["sheet3", "sheet2", "cloth2"][i], Role.SHEET, EXACT)

# Paper off the sounder, with the last thing it saw
func _recorder() -> void:
	box(Vector3(0.82, 1.55, 0.42), Vector3(0.36, 0.11, 0.3), "sheet1", Role.TANK, EXACT)
	box(Vector3(0.82, 1.607, 0.45), Vector3(0.26, 0.012, 0.03), "nboard", Role.TANK, EXACT)
	push(0.82, 1.6, 0.58, 0.0, 0.42)
	box(Vector3.ZERO, Vector3(0.22, 0.006, 0.26), "cloth1", Role.TANK, EXACT)
	for i in 6:
		box(Vector3(sin(i * 1.9) * 0.05, 0.005, -0.10 + i * 0.04), Vector3(0.05 + 0.07 * absf(cos(i * 1.3)), 0.004, 0.012), "wood2", Role.TANK, EXACT)
	pop()

func _lever(paint: String) -> void:
	tube(Vector3(0, 0.04, 0), Vector3(0, 0.12, 0), 0.016, 0.014, "steel", Role.METAL, {"sides": 7, "exact": true})
	ball(Vector3(0, 0.15, 0), Vector3.ONE * 0.046, paint, Role.TANK, {"sides": 10})

func _monitor() -> void:
	var middle := Vector3(0.19, SCREEN_AT.y, 0.0)
	box(middle, Vector3(1.80, 0.88, 0.58), "rust", Role.TANK, EXACT)
	box(middle, Vector3(1.70, 0.98, 0.5), "rust", Role.TANK, EXACT)
	_frame(middle + Vector3(0, 0, 0.29), Vector2(1.74, 0.92), 0.055, "rust")
	_frame(SCREEN_AT + Vector3(0, 0, -0.005), SCREEN + Vector2(0.05, 0.05), 0.05, "cloth1")
	box(SCREEN_AT - Vector3(0, 0, 0.03), Vector3(SCREEN.x + 0.04, SCREEN.y + 0.04, 0.04), "nboard", Role.TANK, EXACT)
	for dial in DIALS:
		tube(dial - Vector3(0, 0, 0.04), dial - Vector3(0, 0, 0.012), DIAL * 0.5 + 0.03, DIAL * 0.5 + 0.018, "cloth1", Role.TANK, {"sides": 20, "exact": true})
	var knobs := Vector3(DIALS[0].x, SCREEN_AT.y - 0.33, 0.29)
	for side: float in [-1.0, 1.0]:
		var knob := knobs + Vector3(side * 0.07, 0, 0)
		tube(knob, knob + Vector3(0, 0, 0.07), 0.052, 0.044, "nboard", Role.TANK, {"sides": 10, "exact": true})
		box(knob + Vector3(0, 0.02, 0.075), Vector3(0.012, 0.04, 0.012), "cloth1", Role.TANK, EXACT)

# A fat rounded rim
func _frame(at: Vector3, size: Vector2, thick: float, paint: String) -> void:
	var half := size * 0.5
	var corners := [Vector3(-half.x, -half.y, 0), Vector3(half.x, -half.y, 0), Vector3(half.x, half.y, 0), Vector3(-half.x, half.y, 0)]
	for i in 4:
		tube(at + corners[i], at + corners[(i + 1) % 4], thick, thick, paint, Role.TANK, {"sides": 8, "exact": true})
		ball(at + corners[i], Vector3.ONE * thick, paint, Role.TANK, {"sides": 8})

func _hanging_lamp() -> void:
	tube(LAMP + Vector3(0, 0.4, 0), LAMP + Vector3(0, 0.12, 0), 0.015, 0.015, "cable", Role.CABLE)
	pillar(LAMP + Vector3(0, 0.05, 0), 0.15, 0.05, 0.09, "sheet1", Role.METAL, {"sides": 10})
	lamp(LAMP, 0.07)

func _davit() -> void:
	const FOOT := Vector3(1.28, 0.72, 4.02)
	const ELBOW := Vector3(1.62, 2.5, 4.02)
	tube(FOOT, ELBOW, 0.085, 0.07, "sheet3", Role.METAL, {"sides": 8})
	tube(ELBOW, HEAD, 0.07, 0.05, "sheet3", Role.METAL, {"sides": 8})
	tube(FOOT.lerp(ELBOW, 0.55), ELBOW.lerp(HEAD, 0.42), 0.032, 0.032, "steel", Role.METAL, {"sides": 6})
	for at: float in [0.3, 0.36, 0.42]:
		tube(FOOT.lerp(ELBOW, at), FOOT.lerp(ELBOW, at + 0.03), 0.094, 0.094, "cloth2", Role.METAL, {"sides": 8})
	_sheave(HEAD, 0.13)
	_sheave(ELBOW + Vector3(-0.04, 0.1, 0), 0.10)
	var turn := Vector3(1.12, 1.1, 4.14)
	_sheave(turn, 0.09)
	tube(WINCH + Vector3(0.3, 0.16, 0), turn + Vector3(0, -0.09, 0), 0.012, 0.012, "cloth1", Role.CABLE, EXACT)
	tube(turn + Vector3(0.09, 0, 0), ELBOW + Vector3(-0.14, 0.1, 0.0), 0.012, 0.012, "cloth1", Role.CABLE, EXACT)
	tube(ELBOW + Vector3(-0.04, 0.2, 0), HEAD + Vector3(0, 0.12, 0), 0.012, 0.012, "cloth1", Role.CABLE, EXACT)
	var hangs := HEAD + LINE_OUT
	push(hangs.x, hangs.y, hangs.z)
	begin_part("line")
	tube(Vector3.ZERO, Vector3(0, -LINE_LONG, 0), 0.013, 0.013, "cloth1", Role.CABLE, EXACT)
	end_part()
	pop()
	pillar(WORK_LAMP + Vector3(0, 0.05, 0), 0.24, 0.07, 0.17, "sheet1", Role.METAL, {"sides": 12})
	tube(WORK_LAMP + Vector3(0, 0.2, 0), WORK_LAMP + Vector3(0, 0.36, 0), 0.02, 0.02, "steel", Role.METAL)
	lamp(WORK_LAMP + Vector3(0, 0.02, 0), 0.1)
	cable(ELBOW + Vector3(0, -0.08, 0.06), WORK_LAMP + Vector3(0, 0.3, 0), 0.16)

func _sheave(at: Vector3, radius: float) -> void:
	tube(at - Vector3(0, 0, 0.055), at + Vector3(0, 0, 0.055), radius, radius, "steel", Role.METAL, {"sides": 12, "exact": true})
	tube(at - Vector3(0, 0, 0.07), at + Vector3(0, 0, 0.07), radius * 0.35, radius * 0.35, "sheet2", Role.METAL, {"sides": 8, "exact": true})

func _winch() -> void:
	push(WINCH.x, WINCH.y, WINCH.z)
	box(Vector3(0.04, -0.3, 0), Vector3(0.95, 0.08, 0.42), "hull2", Role.METAL, EXACT)
	begin_part("drum")
	for x: float in [-0.12, 0.38]:
		tube(Vector3(x - 0.025, 0, 0), Vector3(x + 0.025, 0, 0), 0.25, 0.25, "sheet2", Role.TANK, {"sides": 16, "exact": true})
		for i in 6:
			var out := Vector2.from_angle(TAU * i / 6.0) * 0.2
			box(Vector3(x, out.x, out.y), Vector3(0.07, 0.05, 0.05), "steel", Role.METAL, EXACT)
	tube(Vector3(-0.1, 0, 0), Vector3(0.36, 0, 0), 0.15, 0.15, "cloth1", Role.CABLE, {"sides": 8, "exact": true})
	for i in 6:
		tube(Vector3(-0.07 + i * 0.075, 0, 0), Vector3(-0.055 + i * 0.075, 0, 0), 0.165, 0.165, "rope", Role.CABLE, {"sides": 8, "exact": true})
	for i in 4:
		var out := Vector2.from_angle(TAU * i / 4.0) * 0.16
		box(Vector3(0.13, out.x, out.y), Vector3(0.44, 0.03, 0.03), "rope", Role.CABLE, EXACT)
	end_part()
	box(Vector3(-0.32, -0.02, 0), Vector3(0.3, 0.42, 0.36), "sheet1", Role.TANK, EXACT)
	for i in 3:
		box(Vector3(-0.32, 0.08 - i * 0.08, 0.185), Vector3(0.2, 0.03, 0.02), "nboard", Role.TANK, EXACT)
	pop()

# Fat leads from the console to the winch, the lamp and the thing that listens under the hull
func _leads() -> void:
	var back := console()
	cable(back * Vector3(0.1, 0.95, 0.32), WINCH + Vector3(-0.3, 0.17, -0.12), 0.08, 0.026)
	cable(back * Vector3(0.95, 1.7, 0.1), Vector3(1.2, 2.45, 3.75), 0.10, 0.02)
	cable(Vector3(1.15, 2.45, 2.25), Vector3(1.2, 2.45, 3.75), 0.12, 0.02)
	tube(Vector3(1.5, 1.5, 3.3), Vector3(1.62, -1.2, 3.3), 0.04, 0.04, "steel", Role.METAL, {"sides": 7})
	tube(Vector3(1.5, 1.5, 3.3), Vector3(1.49, 1.62, 3.3), 0.07, 0.07, "sheet2", Role.TANK, {"sides": 8})
