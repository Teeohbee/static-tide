class_name HomeLife
extends Node3D
# What moves at Home for its own sake: steam off the pots, gulls over the wreckage, buoys on the swell

const Role := WardPalette.Role
const POT_TOP := Vector3(0, 0.36, 0)
const WISPS := 3
const WISP_LASTS := 4.2
const WISP_RISES := 0.6
const GULLS := [[Vector3(30, 19, 32), 9.0, 0.23, 0.0], [Vector3(30, 21, 32), 12.0, 0.19, 2.4], [Vector3(27, 17.5, 34), 7.0, -0.26, 4.0], [Vector3(6, 27, 78), 8.0, 0.21, 1.0]]
const BUOYS := [[Vector3(-7, 0, 17), "cloth2"], [Vector3(-15, 0, 27), "sheet3"], [Vector3(-19, 0, 9), "sheet2"], [Vector3(33, 0, 2), "cloth2"]]

var _wisps: Array[Node3D] = []
var _gulls: Array[Node3D] = []
var _buoys: Array[Node3D] = []

func _init() -> void:
	name = "Life"
	for i in RooftopPlan.RUIS_POTS.size() * WISPS:
		_wisps.append(_make(_wisp.bind(i)))
	_gulls.append(_gull())
	for i in range(1, GULLS.size()):
		_gulls.append(_gulls[0].duplicate())
	for buoy: Array in BUOYS:
		_buoys.append(_make(_buoy.bind(buoy[1])))
	for thing: Node3D in _wisps + _gulls + _buoys:
		add_child(thing)

static func _gull() -> Node3D:
	var gull := _make(func(b: WardKit) -> void:
		b.ball(Vector3.ZERO, Vector3(0.13, 0.12, 0.42), "cloth1", Role.TANK, {"sides": 7})
		b.tube(Vector3(0, 0.02, 0.4), Vector3(0, 0, 0.58), 0.05, 0.01, "sheet3", Role.TANK))
	for side: float in [-1.0, 1.0]:
		gull.add_child(_make(func(b: WardKit) -> void:
			b.box(Vector3(side * 0.42, 0, 0), Vector3(0.8, 0.045, 0.3), "cloth1", Role.TANK, {"exact": true})
			b.box(Vector3(side * 1.02, 0, -0.07), Vector3(0.5, 0.04, 0.2), "steel", Role.TANK, {"exact": true})))
	return gull

static func _buoy(b: WardKit, paint: String) -> void:
	b.pillar(Vector3(0, -0.5, 0), 0.4, 0.46, 0.75, paint, Role.TANK, {"sides": 10, "exact": true})
	b.pillar(Vector3(0, 0.25, 0), 0.46, 0.14, 0.5, "cloth1", Role.TANK, {"sides": 10, "exact": true})
	b.pillar(Vector3(0, 0.75, 0), 0.05, 0.05, 0.55, "steel")
	b.ball(Vector3(0, 1.35, 0), Vector3.ONE * 0.11, paint, Role.TANK, {"sides": 7})

static func _wisp(b: WardKit, which: int) -> void:
	const STEPS := 9
	b.start("ead9b6", Role.CLOTH)
	var last := Vector3.ZERO
	for i in range(1, STEPS + 1):
		var t := float(i) / STEPS
		var p := Vector3(sin(t * 6.5 + which) * 0.09 * t, t * 0.55, cos(t * 5.0 + which) * 0.05 * t)
		b.tube(last, p, 0.024 * sin((t - 1.0 / STEPS) * PI) + 0.003, 0.024 * sin(t * PI) + 0.003, "ead9b6", Role.CLOTH, {"sides": 5, "keep": true, "open": true, "exact": true})
		last = p

static func _make(build: Callable) -> Node3D:
	var kit := WardKit.new(7)
	build.call(kit)
	return kit.to_pieces(WardLook.SURFACE)[0]

func move(time: float) -> void:
	for i in _wisps.size():
		@warning_ignore("integer_division")
		var pot := RooftopPlan.RUIS_POTS[i / WISPS] + POT_TOP
		var age := fposmod(time / WISP_LASTS + float(i % WISPS) / WISPS + 0.13 * pot.x, 1.0)
		_wisps[i].position = pot + Vector3((i % WISPS - 1) * 0.13, age * WISP_RISES, 0)
		_wisps[i].scale = Vector3(1, maxf(sin(age * PI), 0.01), 1)
	for i in _gulls.size():
		var round_and_round: Array = GULLS[i]
		var speed: float = round_and_round[2]
		var a := time * speed + float(round_and_round[3])
		_gulls[i].position = round_and_round[0] + Vector3(cos(a) * round_and_round[1], sin(time * 0.4 + i) * 0.8, sin(a) * round_and_round[1])
		_gulls[i].rotation = Vector3(0, -a + (0.0 if speed > 0.0 else PI), 0.3 * signf(speed))
		var beats := maxf(sin(time * 0.35 + i * 2.0), 0.0)  # Glides more than it flaps
		var lift := 0.12 + sin(time * 7.0 + i) * 0.5 * beats
		(_gulls[i].get_child(0) as Node3D).rotation.z = -lift
		(_gulls[i].get_child(1) as Node3D).rotation.z = lift
	for i in _buoys.size():
		_buoys[i].position = BUOYS[i][0] + Vector3(0, sin(time * 0.9 + i * 1.7) * 0.1 - 0.02, 0)
		_buoys[i].rotation = Vector3(sin(time * 0.7 + i) * 0.13, i, cos(time * 0.8 + i * 2.0) * 0.13)
