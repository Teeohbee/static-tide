class_name RhodaKit
extends DeckKit
# RHODA, drawn from what's been bought for her. The hull's frame: bow to -z, starboard +x.

const FLAT := {"exact": true}
const STRIPES := ["sheet3", "sheet2", "cloth2"]
const AFT := 1.95
const FORE := -0.8

const LAMP_HEIGHT := 3.35  # Over the pilothouse roof
const DRIVES: Array[float] = [-0.72, 0.62]
const STEERS_AT := 4.3  # The motors turn about here, on the transom
const THRUST := Vector3(0, 0.36, 0.32)  # From where its drive turns
const TILLER_BEND := Vector3(-0.02, 1.22, -0.1)
const TILLER_GRIP := Vector3(-0.12, 1.5, -0.7)

var levels: Dictionary
var tier: int  # The winch's

func _init(p_levels: Dictionary) -> void:
	super()
	levels = p_levels
	tier = lv("haul_winch")

func lv(id: String) -> int:
	return Upgrades.level(levels, id)

func build() -> void:
	push(0, 0, 0, PI / 2.0)
	begin_part("tug")
	WardTug._hull(self)
	WardTug._deck(self)
	WardTug._tyres(self)
	end_part()
	pop()
	begin_part("deck")
	_bow_gear()
	_side_saddle()
	_motor()
	_hold()
	_winch()
	_wires()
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
		box(Vector3(0, 0.02, 0), Vector3(0.17, 0.05, 0.24), "nboard", Role.TANK, FLAT)
		end_part()
		begin_part(["hook_lever", "lift_lever"][i])
		_lever(["sheet3", "nred"][i])
		end_part()
		pop()

# --- Shapes ---

# A plan with rounded corners, as x and z: r_fore at the bow end, r_aft at the stern end
static func plan(x0: float, x1: float, z0: float, z1: float, r_fore: float, r_aft: float, steps := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner: Array in [[x1 - r_fore, z0 + r_fore, r_fore, -PI / 2.0], [x1 - r_aft, z1 - r_aft, r_aft, 0.0], [x0 + r_aft, z1 - r_aft, r_aft, PI / 2.0], [x0 + r_fore, z0 + r_fore, r_fore, PI]]:
		var n := steps if corner[2] > 0.02 else 0
		for i in n + 1:
			var a: float = corner[3] + (PI / 2.0 * i / n if n > 0 else PI / 4.0)
			out.append(Vector2(corner[0] + cos(a) * corner[2], corner[1] + sin(a) * corner[2]))
	return out

static func grown(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var middle := Vector2.ZERO
	for p in shape:
		middle += p / shape.size()
	var half := Vector2.ZERO
	for p in shape:
		half = half.max((p - middle).abs())
	var out := PackedVector2Array()
	for p in shape:
		out.append(middle + (p - middle) * (half + Vector2.ONE * by) / half)
	return out

# A flat outline drawn out along local z. narrow scales the far end, lean moves it
func extrude(shape: PackedVector2Array, length: float, paint: String, role: int, options := {}) -> void:
	start(paint, role, options)
	var narrow: float = options.get("narrow", 1.0)
	var lean: Vector2 = options.get("lean", Vector2.ZERO)
	var middle := Vector2.ZERO
	for p in shape:
		middle += p / shape.size()
	var n := shape.size()
	var faces: Array[Vector2] = []
	var around := 0.0
	for i in n:
		var edge := shape[(i + 1) % n] - shape[i]
		var out := edge.orthogonal().normalized()
		faces.append(out if out.dot(shape[i] + edge / 2.0 - middle) > 0.0 else -out)
		around += edge.length()
	var far := func(p: Vector2) -> Vector3:
		var q := middle + (p - middle) * narrow + lean
		return Vector3(q.x, q.y, length)
	var along := 0.0
	for i in n:
		var a := shape[i]
		var c := shape[(i + 1) % n]
		var na := faces[i] + faces[i - 1] if faces[i].dot(faces[i - 1]) > 0.7 else faces[i]
		var nc := faces[i] + faces[(i + 1) % n] if faces[i].dot(faces[(i + 1) % n]) > 0.7 else faces[i]
		var wide := a.distance_to(c)
		var q := vertex(Vector3(a.x, a.y, 0), Vector3(na.x, na.y, 0).normalized(), along, 0, around, length)
		vertex(Vector3(c.x, c.y, 0), Vector3(nc.x, nc.y, 0).normalized(), along + wide, 0, around, length)
		vertex(far.call(c), Vector3(nc.x, nc.y, 0).normalized(), along + wide, length, around, length)
		vertex(far.call(a), Vector3(na.x, na.y, 0).normalized(), along, length, around, length)
		quad(q, q + 1, q + 2, q + 3)
		along += wide
	for end in 2:
		var out := Vector3(0, 0, 1.0 if end else -1.0)
		var first := -1
		for p in shape:
			var index := vertex(far.call(p) if end else Vector3(p.x, p.y, 0), out, p.x, p.y, 3.0, 3.0)
			first = index if first < 0 else first
		for i in range(1, n - 1):
			triangle(first, first + i, first + i + 1)

# A plan stood up from y0 to y1
func block(shape: PackedVector2Array, y0: float, y1: float, paint: String, role := Role.TUG, options := {}) -> void:
	var laid := PackedVector2Array()
	for p in shape:
		laid.append(Vector2(p.x, -p.y))
	if options.has("lean"):
		options = options.duplicate()
		options.lean = Vector2(options.lean.x, -options.lean.y)
	push(0, y0, 0, 0, -PI / 2.0)
	extrude(laid, y1 - y0, paint, role, options)
	pop()

func bands(shape: PackedVector2Array, top: float, each: float, paints := STRIPES, out := 0.014) -> void:
	for i in paints.size():
		block(grown(shape, out), top - (i + 1) * each + each * 0.06, top - i * each, paints[i], Role.TUG)

# A pipe through points
func bend(points: Array, radius: float, paint: String, role := Role.METAL, sides := 8) -> void:
	for i in points.size() - 1:
		tube(points[i], points[i + 1], radius, radius, paint, role, {"sides": sides, "exact": true, "joined": i > 0, "open": i > 0 and i < points.size() - 2})

static func arc(middle: Vector3, across: Vector3, up: Vector3, from: float, to: float, steps: int) -> Array:
	return range(steps + 1).map(func(i: int) -> Vector3:
		var a := lerpf(from, to, float(i) / steps)
		return middle + across * cos(a) + up * sin(a))

# A lit window on a side wall
func porthole(side: float, x: float, y: float, z: float, r := 0.17) -> void:
	tube(Vector3(side * (x - 0.02), y, z), Vector3(side * (x + 0.05), y, z), r + 0.05, r + 0.045, "funnel", Role.METAL, {"sides": 12, "exact": true})
	tube(Vector3(side * (x + 0.02), y, z), Vector3(side * (x + 0.065), y, z), r, r, "lit", Role.LIT, {"sides": 12, "exact": true, "random": 0.12})

func name_sign(x: float, y: float, z: float, high: float) -> void:
	for side: float in [-1.0, 1.0]:
		box(Vector3(side * (x - 0.03), y + high * 0.5, z), Vector3(0.05, high + 0.13, high * 4.95 + 0.12), "nboard", Role.TANK, FLAT)
		push(side * x, y, z, side * PI / 2.0)
		neon_text("RHODA", Vector3(-high * 2.4, 0, 0.03), high, "nred", {"comes_on": 0.03, "gap": 0.98, "radius": 0.034, "power": 0.22})
		pop()

# --- Fittings ---

func _bow_gear() -> void:
	for i in 3:
		pillar(Vector3(0.42, 1.16 + i * 0.08, -3.0), 0.2 - i * 0.02, 0.2 - i * 0.02, 0.07, "rope", Role.CABLE, {"sides": 8, "exact": true})
	pillar(Vector3(0, 1.2, -3.55), 0.09, 0.11, 0.46, "hull2", Role.METAL, {"sides": 8})
	tube(Vector3(-0.22, 1.56, -3.55), Vector3(0.22, 1.56, -3.55), 0.05, 0.05, "hull2", Role.METAL)
	lamp(Vector3(0.62, 1.86, -3.0), 0.085, "njade", 0.4)
	lamp(Vector3(-0.62, 1.86, -3.0), 0.085, "nred", 0.4)
	for side: float in [-1.0, 1.0]:
		pillar(Vector3(side * 0.62, 1.45, -3.0), 0.035, 0.03, 0.36, "wood2", Role.WOOD)

func _flag_mast(at: Vector3, high: float) -> void:
	pillar(at, 0.05, 0.035, high, "wood2", Role.WOOD)
	tube(at + Vector3(-0.35, high * 0.72, 0), at + Vector3(0.35, high * 0.72, 0), 0.028, 0.028, "wood2", Role.WOOD)
	push(at.x, at.y + high, at.z, PI / 2.0)
	cloth(Vector3(-0.26, -0.02, 0), 0.5, 0.3, "cloth2", {"sway": 2.0})
	pop()

func _wires() -> void:
	var back := console()
	var plug: Vector3 = [Vector3(-0.27, 0.05, -0.08), Vector3(-0.3, 0.17, -0.06), Vector3(-0.4, 0.2, -0.12)][tier]
	cable(back * Vector3(0.1, 0.95, 0.32), WINCH + plug, 0.08, 0.026)
	cable(back * Vector3(0.95, 1.7, 0.1), Vector3(1.2, 2.45, 3.75), 0.10, 0.02)
	cable(Vector3(1.15, 2.45, 2.25), Vector3(1.2, 2.45, 3.75), 0.12, 0.02)
	tube(Vector3(1.5, 1.5, 3.3), Vector3(1.62, -1.2, 3.3), 0.04, 0.04, "steel", Role.METAL, {"sides": 7})
	tube(Vector3(1.5, 1.5, 3.3), Vector3(1.49, 1.62, 3.3), 0.07, 0.07, "sheet2", Role.TANK, {"sides": 8})

# --- The motor on the transom ---

func _motor() -> void:
	var level := lv("engine")
	for i in 2 if level == 2 else 1:
		push(DRIVES[i], 0, STEERS_AT)
		begin_part("motor_%d" % i)
		if level == 2:
			_drive(i)
		else:
			_outboard(level)
		if i == 0:
			_tiller()
		end_part()
		pop()

func _drive(i: int) -> void:
	box(Vector3(0, 0.62, 0), Vector3(0.2, 0.5, 0.26), "hull2", Role.METAL, FLAT)
	tube(Vector3(0, 0.36, -0.18), Vector3(0, 0.36, 0.32), 0.17, 0.24, "tank2", Role.TANK, {"sides": 12, "exact": true})
	tube(Vector3(0, 0.36, 0.2), Vector3(0, 0.36, 0.26), 0.25, 0.26, "sheet2", Role.TANK, {"sides": 12, "exact": true})
	push(THRUST.x, THRUST.y, THRUST.z)
	begin_part("thrust_%d" % i)
	tube(Vector3.ZERO, Vector3(0, 0, 0.04), 0.19, 0.17, "njade", Role.LAMP, {"sides": 12, "exact": true, "random": 0.03})
	glow(Vector3(0, 0, 0.3), "njade", 0.4, 0.03)
	end_part()
	pop()

func _outboard(level: int) -> void:
	var paint: String = ["rust", "cloth2"][level]
	var big: float = [0.85, 1.1][level]
	box(Vector3(0, 0.78, -0.02), Vector3(0.3, 0.42, 0.12), "hull2", Role.METAL, FLAT)
	tube(Vector3(0, 0.7, 0.16), Vector3(0, -0.75, 0.16), 0.075, 0.06, "steel", Role.METAL, {"sides": 7, "exact": true})
	var cowl := plan(-0.19 * big, 0.19 * big, 0.16 - 0.24 * big, 0.16 + 0.24 * big, 0.12 * big, 0.12 * big, 3)
	block(cowl, 0.72, 0.72 + 0.4 * big, paint, Role.TANK, {"narrow": 0.84})
	if level == 1:
		block(grown(cowl, 0.015), 0.76, 0.83, "sheet3", Role.TANK)
		block(grown(cowl, 0.0), 0.87, 0.92, "cloth1", Role.TANK)
	else:
		box(Vector3(0.02, 1.0, 0.16), Vector3(0.36, 0.14, 0.42), "tank", Role.SHEET, {"turn_y": 0.1})

func _tiller() -> void:
	var bar := TILLER_GRIP - TILLER_BEND
	bend([Vector3(0, 0.82, 0), TILLER_BEND, TILLER_GRIP + bar.normalized() * 0.09], 0.028, "wood2", Role.WOOD, 7)
	tube(TILLER_GRIP - bar.normalized() * 0.09, TILLER_GRIP + bar.normalized() * 0.1, 0.036, 0.036, "nboard", Role.TANK, {"sides": 8, "exact": true})

# --- What the engine breathes through, up where the cameras see it ---

func _flue(foot: Vector3, high: float, wide: float) -> void:
	var elbow := foot + Vector3(0, high * 0.55, 0)
	var kink := elbow + Vector3(-0.09, high * 0.12, 0.05)
	var top := kink + Vector3(0.02, high * 0.33, 0)
	bend([foot, elbow, kink, top], wide, "rust", Role.TUG)
	for joint: Vector3 in [elbow, kink]:
		ball(joint, Vector3.ONE * wide, "rust", Role.TUG, {"sides": 8, "joined": true})
	tube(foot + Vector3(0, high * 0.26, 0), foot + Vector3(0, high * 0.38, 0), wide * 1.2, wide * 1.2, "tank", Role.SHEET, {"sides": 8, "exact": true})
	tube(top + Vector3(0, 0.06, 0), top + Vector3(0, 0.17, 0), wide * 1.9, 0.02, "rust", Role.TUG, {"sides": 8, "exact": true})
	tube(top, top + Vector3(0, 0.08, 0), wide * 0.4, wide * 0.4, "steel", Role.METAL, FLAT)

func _striped_stack(foot: Vector3, high: float, wide: float, rake := 0.0) -> void:
	var up := Vector3(0, high, rake)
	tube(foot, foot + up, wide, wide * 0.94, "cloth2", Role.TUG, {"sides": 14, "exact": true})
	for i in 3:
		tube(foot + up * (0.50 + i * 0.12), foot + up * (0.615 + i * 0.12), wide * 1.035, wide * 1.03, ["sheet2", "sheet3", "cloth1"][i], Role.TUG, {"sides": 14, "exact": true})
	tube(foot + up * 0.87, foot + up * 1.02, wide * 1.1, wide * 1.14, "rubber", Role.TUG, {"sides": 14, "exact": true})

func _coil(foot: Vector3, high: float, wide: float, rake := 0.0) -> void:
	var up := Vector3(0, high, rake)
	tube(foot, foot + up * 0.3, wide * 1.08, wide * 1.08, "cloth2", Role.TUG, {"sides": 14, "exact": true})
	tube(foot + up * 0.28, foot + up * 0.92, wide * 0.72, wide * 0.72, "nboard", Role.TUG, {"sides": 12, "exact": true})
	for i in 3:
		var at := foot + up * (0.38 + i * 0.19)
		tube(at, at + up * 0.07, wide * 1.02, wide * 1.02, "njade", Role.LAMP, {"sides": 14, "exact": true, "random": 0.03})
		tube(at + up * 0.07, at + up * 0.14, wide * 1.12, wide * 1.12, "cloth1", Role.TUG, {"sides": 14, "exact": true})
	ball(foot + up * 0.95, Vector3(wide * 1.08, wide * 0.6, wide * 1.08), "cloth2", Role.TUG, {"sides": 12})

# --- Lamps on the roof. at is where the first one's foot goes ---

func _lamps(at: Vector3, apart: Vector3) -> void:
	var level := lv("lamp")
	if level == 0:
		pillar(at, 0.03, 0.03, 0.18, "steel")
		tube(at + Vector3(0, 0.22, 0.09), at + Vector3(0, 0.22, -0.1), 0.06, 0.11, "sheet1", Role.METAL, {"sides": 10, "exact": true})
		tube(at + Vector3(0, 0.22, -0.1), at + Vector3(0, 0.22, -0.125), 0.09, 0.09, "lamp", Role.LAMP, {"sides": 10, "exact": true, "random": 0.05})
		return
	_searchlight(at, 0.27, "sheet3", "ncream")
	if level == 2:
		_searchlight(at + apart, 0.22, "cloth2", "npink")

func _searchlight(at: Vector3, r: float, paint: String, light: String) -> void:
	var y := r + 0.2
	pillar(at, 0.09, 0.06, 0.16, "hull2", Role.METAL, {"sides": 8})
	for side: float in [-1.0, 1.0]:
		bend([at + Vector3(0, 0.14, 0), at + Vector3(side * (r + 0.05), 0.2, 0), at + Vector3(side * (r + 0.05), y, 0)], 0.028, "hull2", Role.METAL, 6)
	tube(at + Vector3(0, y, 0.2), at + Vector3(0, y, -0.2), r * 0.72, r, paint, Role.TANK, {"sides": 14, "exact": true})
	tube(at + Vector3(0, y, 0.28), at + Vector3(0, y, 0.2), r * 0.3, r * 0.72, paint, Role.TANK, {"sides": 14, "exact": true, "joined": true})
	tube(at + Vector3(0, y, -0.2), at + Vector3(0, y, -0.235), r * 0.9, r * 0.9, light, Role.LAMP, {"sides": 14, "exact": true, "random": 0.04})
	if light == "npink":
		for z: float in [-0.12, 0.12]:
			tube(at + Vector3(0, y, z), at + Vector3(0, y, z + 0.05), r * 1.06, r * 1.0, "npink", Role.LAMP, {"sides": 14, "exact": true, "random": 0.04})
	else:
		tube(at + Vector3(0, y, 0.0), at + Vector3(0, y, 0.06), r * 0.96, r * 0.93, "cloth1", Role.TANK, {"sides": 14, "exact": true})
	glow(at + Vector3(0, y, -0.5), light, 0.6, 0.04)

# --- The hold: boards that widen the foredeck, then hoops over it. The gangplank's gap is left on the port side ---

func _hold() -> void:
	var level := lv("hold")
	if level == 0:
		return
	for run: Array in [[1.0, -1.15, -3.0], [-1.0, -1.05, -1.5], [-1.0, -2.55, -3.0]]:
		var side: float = run[0]
		for i in 2:
			var from := _on_rail(side, run[1], 0.12 + i * 0.17)
			var to := _on_rail(side, run[2], 0.12 + i * 0.17)
			tube(from, to, 0.062, 0.062, ["sheet3", "sheet2"][i], Role.WOOD, {"sides": 6, "exact": true})
		for z: float in [run[1], run[2]]:
			tube(_on_rail(side, z, -0.1), _on_rail(side, z, 0.38), 0.045, 0.045, "hull2", Role.METAL)
	if level < 2:
		return
	for z: float in [-1.35, -2.75]:
		var foot := _on_rail(1.0, z, 0.0)
		var ring := [Vector3(foot.x, foot.y, z)]
		ring.append_array(arc(Vector3(0, 2.1, z), Vector3(foot.x, 0, 0), Vector3(0, 0.62, 0), 0.0, PI, 10))
		ring.append(Vector3(-foot.x, foot.y, z))
		bend(ring, 0.06, "sheet3", Role.METAL, 7)
	for a: float in [0.55, PI / 2.0, PI - 0.55]:
		var x := cos(a)
		var y := 2.1 + sin(a) * 0.62
		tube(Vector3(x * _on_rail(1.0, -1.35, 0).x, y, -1.2), Vector3(x * _on_rail(1.0, -2.75, 0).x, y, -2.9), 0.04, 0.04, "sheet2", Role.METAL)

func _on_rail(side: float, z: float, up: float) -> Vector3:
	var t := (4.2 - z) / WardTug.LENGTH
	return Vector3(side * (WardTug.half_width(t) * 1.03 - 0.02), WardTug.sheer(t) + up, z)

# --- The lifting arm's rope, winch and lamp ---

func _begin_the_arm() -> void:
	push(ARM.x, ARM.y, ARM.z)
	begin_part("arm")
	push(-ARM.x, -ARM.y, -ARM.z)

func _end_the_arm() -> void:
	pop()
	end_part()
	pop()

func _run_to_the_winch(over: Vector3, foot: Vector3) -> void:
	_sheave(foot, 0.09)
	tube(WINCH + Vector3(0.3, 0.16, 0), foot + Vector3(0, -0.09, 0), 0.012, 0.012, "cloth1", Role.CABLE, FLAT)
	tube(foot + Vector3(0.09, 0, 0), over + Vector3(-0.1, 0, 0), 0.012, 0.012, "cloth1", Role.CABLE, FLAT)

func _hang_from_the_arm(over: Vector3) -> void:
	var big: float = [0.11, 0.14, 0.21][tier]
	_sheave(HEAD, big)
	_sheave(over, 0.10)
	tube(over + Vector3(0, 0.1, 0), HEAD + Vector3(0, big, 0), 0.012, 0.012, "cloth1", Role.CABLE, FLAT)
	var hangs := HEAD + LINE_OUT
	push(hangs.x, hangs.y, hangs.z)
	begin_part("line")
	tube(Vector3.ZERO, Vector3(0, -LINE_LONG, 0), 0.013, 0.013, "cloth1", Role.CABLE, FLAT)
	if tier == 2:
		for i in 3:
			tube(Vector3(0, -LINE_LONG + 0.1 + i * 0.34, 0), Vector3(0, -LINE_LONG + 0.4 + i * 0.34, 0), 0.075, 0.075, ["tarp2", "cloth1", "tarp2"][i], Role.CLOTH, {"sides": 8, "exact": true})
	end_part()
	begin_part("hook")
	_hook()
	end_part()
	pop()
	pillar(WORK_LAMP + Vector3(0, 0.05, 0), 0.24, 0.07, 0.17, "sheet1", Role.METAL, {"sides": 12})
	tube(WORK_LAMP + Vector3(0, 0.2, 0), WORK_LAMP + Vector3(0, 0.42, 0.04), 0.02, 0.02, "steel", Role.METAL)
	lamp(WORK_LAMP + Vector3(0, 0.02, 0), 0.1)

func _hook() -> void:
	const BEND := 0.1
	const MIDDLE := Vector3(0, -0.3, 0)
	pillar(Vector3(0, -0.14, 0), 0.075, 0.05, 0.16, "sheet3", Role.METAL, {"sides": 8})
	tube(Vector3(0, -0.12, 0), MIDDLE + Vector3(0, BEND, 0), 0.028, 0.028, "steel", Role.METAL, FLAT)
	for i in 6:
		var from := PI / 2.0 - i * PI / 4.0
		var to := from - PI / 4.0
		tube(MIDDLE + Vector3(cos(from), sin(from), 0) * BEND, MIDDLE + Vector3(cos(to), sin(to), 0) * BEND, 0.03, 0.03, "steel", Role.METAL, {"exact": true, "sides": 6, "joined": i > 0})

func _arm_paint() -> String:
	return ["rust", "sheet3", "sheet3"][tier]

func _fat() -> float:
	return [0.72, 1.0, 1.35][tier]

func _lashing(a: Vector3, c: Vector3, at: float, r: float) -> void:
	for i in 3:
		tube(a.lerp(c, at + i * 0.06), a.lerp(c, at + i * 0.06 + 0.03), r, r, ["rope", "cloth2", "hull2"][tier], Role.METAL, {"sides": 8, "exact": true})

func _winch() -> void:
	var big: float = [0.85, 1.0, 1.28][tier]
	push(WINCH.x, WINCH.y + (big - 1.0) * 0.25, WINCH.z)
	box(Vector3(0.04, -0.3, 0), Vector3(0.95, 0.08, 0.42), "hull2", Role.METAL, FLAT)
	begin_part("drum")
	for x: float in [-0.12, 0.38]:
		tube(Vector3(x - 0.025, 0, 0), Vector3(x + 0.025, 0, 0), 0.25 * big, 0.25 * big, ["rust", "sheet2", "sheet3"][tier], Role.TANK, {"sides": 14, "exact": true})
		for i: int in [3, 5, 8][tier]:
			var out := Vector2.from_angle(TAU * i / float([3, 5, 8][tier])) * 0.2 * big
			box(Vector3(x, out.x, out.y), Vector3(0.07, 0.05, 0.05), "steel", Role.METAL, FLAT)
	tube(Vector3(-0.1, 0, 0), Vector3(0.36, 0, 0), 0.155 * big, 0.155 * big, "cloth1", Role.CABLE, {"sides": 8, "exact": true})
	for i in 5:
		tube(Vector3(-0.065 + i * 0.088, 0, 0), Vector3(-0.045 + i * 0.088, 0, 0), 0.17 * big, 0.17 * big, "rope", Role.CABLE, {"sides": 8, "exact": true})
	end_part()
	match tier:
		0:  # A hand wheel and a bare gearbox
			box(Vector3(-0.27, -0.1, 0), Vector3(0.2, 0.32, 0.26), "rust", Role.TANK, FLAT)
			for i in 8:
				var a := TAU * i / 8.0
				var c := TAU * (i + 1) / 8.0
				tube(Vector3(-0.42, cos(a) * 0.17, sin(a) * 0.17), Vector3(-0.42, cos(c) * 0.17, sin(c) * 0.17), 0.018, 0.018, "steel", Role.METAL, {"exact": true, "sides": 5, "joined": i > 0})
			for i in 2:
				var out := Vector3(0, cos(i * PI / 2.0), sin(i * PI / 2.0)) * 0.17
				tube(Vector3(-0.42, 0, 0) - out, Vector3(-0.42, 0, 0) + out, 0.014, 0.014, "steel", Role.METAL, FLAT)
		1:  # A motor under a round cover
			tube(Vector3(-0.5, -0.02, 0), Vector3(-0.17, -0.02, 0), 0.2, 0.2, "sheet1", Role.TANK, {"sides": 12, "exact": true})
			for i in 3:
				tube(Vector3(-0.46 + i * 0.09, -0.02, 0), Vector3(-0.43 + i * 0.09, -0.02, 0), 0.215, 0.215, "cloth1", Role.TANK, {"sides": 12, "exact": true})
		2:  # The tram's controller, with its brass handle and headlamp
			var case := plan(-0.52, -0.17, -0.2, 0.2, 0.09, 0.09, 3)
			block(case, -0.27, 0.2, "cloth2", Role.TANK)
			block(grown(case, 0.02), 0.2, 0.26, "sheet3", Role.METAL)
			tube(Vector3(-0.345, 0.26, 0), Vector3(-0.345, 0.32, 0), 0.03, 0.03, "funnel", Role.METAL, FLAT)
			tube(Vector3(-0.345, 0.32, 0), Vector3(-0.47, 0.32, 0.12), 0.022, 0.022, "funnel", Role.METAL, FLAT)
			tube(Vector3(-0.345, 0.0, 0.19), Vector3(-0.345, 0.0, 0.25), 0.11, 0.12, "funnel", Role.METAL, {"sides": 12, "exact": true})
			tube(Vector3(-0.345, 0.0, 0.25), Vector3(-0.345, 0.0, 0.265), 0.09, 0.09, "ncream", Role.LAMP, {"sides": 12, "exact": true, "random": 0.04})
	pop()

func _planter(side: float, x: float, y: float, z: float, long: float) -> void:
	if lv("planters") == 0:
		return
	box(Vector3(side * (x + 0.11), y, z), Vector3(0.24, 0.2, long), "sheet2", Role.WOOD, FLAT)
	box(Vector3(side * (x + 0.11), y + 0.08, z), Vector3(0.27, 0.05, long + 0.03), "cloth1", Role.WOOD, FLAT)
	var count := roundi(long / 0.36)
	for i in count:
		plant(Vector3(side * (x + 0.11), y + 0.08, z + ((i + 0.5) / count - 0.5) * long), 0.3, 21 + i * 3 + int(side))

func _deck_chair(at: Vector3, turn: float) -> void:
	if lv("deck_chair") == 0:
		return
	push(at.x, at.y, at.z, turn)
	for side: float in [-0.24, 0.24]:
		tube(Vector3(side, 0.02, 0.3), Vector3(side, 0.42, -0.34), 0.02, 0.02, "wood", Role.WOOD)
		tube(Vector3(side, 0.02, -0.28), Vector3(side, 0.82, 0.42), 0.02, 0.02, "wood", Role.WOOD)
	for i in 3:
		var x := (i - 1) * 0.15
		var paint: String = STRIPES[i]
		box(Vector3(x, 0.32, -0.03), Vector3(0.148, 0.025, 0.55), paint, Role.CLOTH, {"exact": true, "turn_x": 0.25})
		box(Vector3(x, 0.55, 0.3), Vector3(0.148, 0.55, 0.025), paint, Role.CLOTH, {"exact": true, "turn_x": 0.45})
	pop()

func _umbrella(at: Vector3, high: float, r := 0.72) -> void:
	if lv("deck_chair") == 0:
		return
	pillar(at, 0.028, 0.024, high, "wood2", Role.WOOD)
	const RIBS := 8
	for i in RIBS:
		start("cloth1" if i % 2 else "sheet2", Role.CLOTH, {"joined": i > 0})
		var a := Vector3(cos(TAU * i / RIBS) * r, -0.3, sin(TAU * i / RIBS) * r)
		var c := Vector3(cos(TAU * (i + 1) / RIBS) * r, -0.3, sin(TAU * (i + 1) / RIBS) * r)
		var n := (c.cross(a)).normalized()
		n = n if n.y > 0.0 else -n
		var top := at + Vector3(0, high + 0.05, 0)
		for face: float in [1.0, -1.0]:
			var q := vertex(top, n * face, 0, 0)
			vertex(top + a, n * face, 1, 0)
			vertex(top + c, n * face, 0, 1)
			triangle(q, q + 1, q + 2)
	ball(at + Vector3(0, high + 0.07, 0), Vector3.ONE * 0.05, "sheet3", Role.WOOD, {"sides": 6})

# Bare tubes on a frame, so it reads from both sides
func _koi(at: Vector3, turn: float, size := 1.0) -> void:
	if lv("koi_sign") == 0:
		return
	push(at.x, at.y, at.z, turn)
	for x: float in [-0.26, 0.26]:
		pillar(Vector3(x * size, 0, 0), 0.022, 0.022, 0.4 * size, "hull2", Role.METAL)
	var middle := Vector3(0, 0.52 * size, 0)
	var body: Array[Vector3] = []
	for i in 13:
		var a := TAU * i / 12.0
		body.append(middle + Vector3(cos(a) * 0.42 - 0.06, sin(a) * 0.2, 0) * size)
	neon(body, 0.03, "npink", 0.04)
	neon([middle + Vector3(0.34, 0, 0) * size, middle + Vector3(0.62, 0.2, 0) * size, middle + Vector3(0.56, 0, 0) * size, middle + Vector3(0.62, -0.2, 0) * size, middle + Vector3(0.34, 0, 0) * size] as Array[Vector3], 0.03, "npink", 0.04)
	neon([middle + Vector3(-0.12, 0.19, 0) * size, middle + Vector3(0.02, 0.34, 0) * size, middle + Vector3(0.14, 0.18, 0) * size] as Array[Vector3], 0.026, "npink", 0.04)
	ball(middle + Vector3(-0.3, 0.05, 0) * size, Vector3.ONE * 0.04, "ncream", Role.LAMP, {"sides": 6, "random": 0.04})
	glow(middle, "npink", 0.5, 0.04)
	pop()

# On a shelf on the aft wall, with the records under it
func _radio(at: Vector3) -> void:
	if lv("radio") == 0:
		return
	push(at.x, at.y, at.z)
	box(Vector3(0, -0.02, 0), Vector3(0.52, 0.04, 0.26), "wood2", Role.WOOD, FLAT)
	box(Vector3(0, 0.14, 0), Vector3(0.44, 0.28, 0.2), "wood", Role.WOOD, FLAT)
	box(Vector3(-0.07, 0.14, 0.105), Vector3(0.24, 0.2, 0.02), "cloth4", Role.CLOTH, FLAT)
	box(Vector3(0.14, 0.18, 0.108), Vector3(0.1, 0.1, 0.02), "namber", Role.LAMP, {"exact": true, "random": 0.04})
	pop()
	var crate := Vector3(at.x, 0.7, at.z)
	box(crate + Vector3(0, 0.15, 0.03), Vector3(0.42, 0.28, 0.28), "wood2", Role.WOOD, FLAT)
	for i in 6:
		box(crate + Vector3(-0.15 + i * 0.06, 0.24, 0.03), Vector3(0.035, 0.26, 0.24), ["nboard", "cloth2", "cloth4", "sheet1", "nboard", "sheet2"][i], Role.TANK, FLAT)

func _chimes(at: Vector3) -> void:
	if lv("wind_chimes") == 0:
		return
	tube(at + Vector3(0, 0, -0.2), at + Vector3(0, 0, 0.2), 0.02, 0.02, "wood2", Role.WOOD)
	for i in 4:
		var z := -0.17 + i * 0.113
		var low := 0.14 + (i % 3) * 0.09
		tube(at + Vector3(0, 0, z), at + Vector3(0, -low, z), 0.006, 0.006, "cable", Role.CABLE, FLAT)
		box(at + Vector3(0, -low - 0.09, z), Vector3(0.018, 0.18, 0.09), "leaf2", Role.TANK, {"exact": true, "turn_y": 0.3 - i * 0.2})
		box(at + Vector3(-0.012, -low - 0.07, z), Vector3(0.012, 0.03, 0.03), "njade", Role.LAMP, {"exact": true, "random": 0.04, "turn_y": 0.3 - i * 0.2})

func _hammock(a: Vector3, c: Vector3, foot_a: float, foot_c: float) -> void:
	if lv("hammock") == 0:
		return
	for post: Array in [[a, foot_a], [c, foot_c]]:
		if post[1] > 0.0:
			tube(post[0] - Vector3(0, post[1], 0), post[0] + Vector3(0, 0.06, 0), 0.04, 0.04, "wood2", Role.WOOD)
	const PARTS := 8
	var aside := (c - a).cross(Vector3.UP).normalized()
	for strip in 3:
		start(STRIPES[strip], Role.CLOTH, {"joined": strip > 0})
		var first := -1
		for i in PARTS + 1:
			var t := float(i) / PARTS
			var wide := 0.08 + 0.28 * sin(PI * t)
			var mid := along_cable(a, c, 0.34, t)
			for edge in 2:
				var off := ((strip + edge) / 3.0 - 0.5) * 2.0 * wide
				var index := vertex(mid + aside * off + Vector3(0, absf(off) * 0.35, 0), Vector3.UP, t, float(edge))
				first = index if first < 0 else first
		for i in PARTS:
			var q := first + i * 2
			quad(q, q + 1, q + 3, q + 2)
		start(STRIPES[strip], Role.CLOTH, {"joined": true})
		first = -1
		for i in PARTS + 1:
			var t := float(i) / PARTS
			var wide := 0.08 + 0.28 * sin(PI * t)
			var mid := along_cable(a, c, 0.34, t) - Vector3(0, 0.012, 0)
			for edge in 2:
				var off := ((strip + edge) / 3.0 - 0.5) * 2.0 * wide
				var index := vertex(mid + aside * off + Vector3(0, absf(off) * 0.35, 0), Vector3.DOWN, t, float(edge))
				first = index if first < 0 else first
		for i in PARTS:
			var q := first + i * 2
			quad(q, q + 1, q + 3, q + 2)

func _posts(places: Array, top: float, paint := "wood2") -> void:
	for at: Vector2 in places:
		pillar(Vector3(at.x, 0.62, at.y), 0.05, 0.05, top - 0.62, paint, Role.WOOD, {"sides": 7})

func _side_saddle() -> void:
	const TOP := 1.72
	var house := plan(-0.85, 0.85, FORE, AFT, 0.3, 0.16)
	block(house, 0.62, TOP - 0.08, "cabin")
	bands(house, 0.98, 0.09)
	block(grown(house, 0.06), TOP - 0.08, TOP, "wood2", Role.WOOD)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.25, 1.35]:
			porthole(side, 0.85, 1.32, z, 0.15)
	var pilot := plan(0.0, 0.84, 0.42, 1.72, 0.1, 0.14, 3)
	block(pilot, TOP, 2.2, "hull")
	block(grown(pilot, -0.03), 2.2, 2.84, "lit", Role.LIT, {"random": 0.12, "lean": Vector2(0, -0.16)})
	for at: Vector2 in [Vector2(0.02, 0.44), Vector2(0.82, 0.44), Vector2(0.42, 0.42), Vector2(0.02, 1.07), Vector2(0.82, 1.07), Vector2(0.02, 1.7), Vector2(0.82, 1.7)]:
		tube(Vector3(at.x, 2.18, at.y), Vector3(at.x, 2.86, at.y - 0.16), 0.045, 0.045, "cabin", Role.TUG, FLAT)
	block(grown(plan(0.0, 0.84, 0.08, 1.6, 0.3, 0.2, 4), 0.12), 2.84, 2.98, "sheet3")
	block(plan(0.1, 0.74, 0.3, 1.45, 0.25, 0.2, 4), 2.98, 3.06, "sheet3")
	name_sign(0.87, TOP + 0.04, 0.2, 0.36)
	# The terrace's rail
	bend([Vector3(-0.8, TOP, -0.66), Vector3(-0.8, TOP + 0.4, -0.66), Vector3(-0.8, TOP + 0.4, 1.8), Vector3(-0.8, TOP, 1.8)], 0.035, "sheet3", Role.METAL, 7)
	for z: float in [0.16, 0.98]:
		pillar(Vector3(-0.8, TOP, z), 0.028, 0.028, 0.4, "sheet3")
	const FUNNEL := Vector3(0.85, 2.9, 2.6)
	match lv("engine"):
		0: _flue(FUNNEL, 0.8, 0.14)
		1: _striped_stack(FUNNEL + Vector3(-0.1, 0, 0), 1.0, 0.3, 0.1)
		2:
			_coil(FUNNEL + Vector3(-0.55, 0, 0.0), 1.0, 0.24, 0.06)
			_coil(FUNNEL + Vector3(0.05, 0, 0.0), 1.0, 0.24, 0.06)
	_lamps(Vector3(0.12 if lv("lamp") == 2 else 0.42, 3.04, 0.5), Vector3(0.62, 0, 0.0))
	_flag_mast(Vector3(0.62, 3.04, 1.25), 0.95)
	_posts([Vector2(-1.12, 2.25), Vector2(1.15, 2.25), Vector2(1.15, 3.75)], 2.78)
	block(plan(-1.32, 1.3, 2.0, 3.98, 0.3, 0.45), 2.76, 2.88, "sheet1", Role.SHEET)
	block(plan(-1.12, 1.1, 2.2, 3.75, 0.25, 0.35), 2.88, 2.94, "sheet1", Role.SHEET)
	# A braced knuckle
	const FOOT := Vector3(ARM.x, 0.72, ARM.z)
	const ELBOW := Vector3(1.48, 3.0, 4.02)
	const OVER := ELBOW + Vector3(-0.02, 0.2, 0)
	const BLOCK := Vector3(1.12, 1.1, 4.14)
	_begin_the_arm()
	tube(FOOT, ELBOW, 0.1 * _fat(), 0.085 * _fat(), _arm_paint(), Role.METAL, {"sides": 8})
	tube(ELBOW, HEAD, 0.085 * _fat(), 0.055 * _fat(), _arm_paint(), Role.METAL, {"sides": 8})
	ball(ELBOW, Vector3.ONE * 0.125 * _fat(), "sheet2" if tier else "rust", Role.METAL, {"sides": 9})
	_lashing(FOOT, ELBOW, 0.42, 0.125 * _fat())
	tube(FOOT.lerp(ELBOW, 0.45), ELBOW.lerp(HEAD, 0.45), 0.036, 0.036, "steel")
	if tier == 2:
		tube(FOOT.lerp(ELBOW, 0.3), ELBOW.lerp(HEAD, 0.72), 0.05, 0.05, "sheet2")
	_hang_from_the_arm(OVER)
	_end_the_arm()
	_run_to_the_winch(OVER, BLOCK)
	_terrace_lanterns()
	for side: float in [-1.0, 1.0]:
		_planter(side, 0.84, TOP + 0.06, 1.5, 0.66)
	_deck_chair(Vector3(0.3, TOP, -0.2), 0.3)
	_umbrella(Vector3(0.68, TOP, -0.35), 1.45, 0.6)
	_koi(Vector3(-0.45, TOP, 1.5), 0.7, 0.85)
	_radio(Vector3(-0.5, 1.3, 2.13))
	_chimes(Vector3(-0.06, 2.84, 0.3))
	_hammock(Vector3(-0.45, TOP + 0.95, -0.6), Vector3(-0.45, TOP + 0.95, 1.05), 0.95, 0.95)

func _terrace_lanterns() -> void:
	if lv("lanterns") == 0:
		return
	for x: float in [-0.12, 0.96]:
		glow(Vector3(x, 2.6, 0.88), "nred", 0.45, 0.05)
		for i in 4:
			var hung := Vector3(x, 2.83, 0.25 + i * 0.42)
			tube(hung, hung - Vector3(0, 0.08, 0), 0.008, 0.008, "cable", Role.CABLE, FLAT)
			ball(hung - Vector3(0, 0.19, 0), Vector3(0.105, 0.125, 0.105), "nred", Role.LAMP, {"sides": 8, "random": 0.05})
