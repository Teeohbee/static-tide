class_name SpotLandmarks
extends RefCounted
# The thing standing in the water at each fishing spot, that you'd steer for: a lantern buoy, a mooring post hung with
# net floats, a trash rack, a sunken arcade cabinet, a tide gauge and a bell buoy. Each has a shape of its own and one
# light, amber or teal, high enough to clear the barge's cabin on the way in. Built round its foot at the waterline;
# where they stand is WardBuilder.LANDMARKS.

const AMBER := Color(1.0, 0.6, 0.22)
const TEAL := Color(0.16, 0.95, 0.85)
const LAMPS := {
	"canal": Vector3(0, 2.75, 0),
	"market": Vector3(0, 4.3, 0),
	"drain": Vector3(-0.55, 4.95, 0.35),
	"arcade": Vector3(0, 3.35, -0.75),
	"floodgate": Vector3(0, 5.75, 0),
	"estuary": Vector3(0, 4.35, 0),
}
const LIGHT_ENERGY := 3.0
const LIGHT_RANGE := 8.0
const GLOW_SHADER_ENERGY := 2.5  # What the ward sets the kit's glow material to at night

const OCHRE := Color(0.85, 0.5, 0.07)
const BONE := Color(0.82, 0.79, 0.7)
const DARK := Color(0.045, 0.05, 0.06)
const WOOD := Color(0.3, 0.19, 0.11)
const RUST := Color(0.4, 0.2, 0.1)
const DEEP_TEAL := Color(0.06, 0.32, 0.34)
const BRONZE := Color(0.5, 0.33, 0.12)

static func lamp_at(spot: String) -> Vector3:
	return WardBuilder.LANDMARKS[spot] + LAMPS[spot]

static func make(spot: String, kit: DistrictKit) -> Node3D:
	var node := Node3D.new()
	node.name = "Landmark"
	var parts := Parts.new(kit, node)
	match spot:
		"canal":
			_lantern_buoy(parts)
		"market":
			_mooring_post(parts)
		"drain":
			_trash_rack(parts)
		"arcade":
			_sunken_cabinet(parts)
		"floodgate":
			_gauge_mast(parts)
		"estuary":
			_bell_buoy(parts)
	parts.commit()
	return node

# A squat float carrying one big round paper lantern under a shrine roof
static func _lantern_buoy(p: Parts) -> void:
	p.drum(0.75, 0.75, 0.5, 0.05, DEEP_TEAL, 12)
	p.drum(0.77, 0.77, 0.12, 0.2, BONE, 12)
	p.drum(0.3, 0.7, 0.35, 0.47, DEEP_TEAL, 12)
	p.drum(0.09, 0.12, 1.4, 1.3, DARK, 6)
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		p.rod(side * 0.6 + Vector3(0, 0.5, 0), side * 0.9 + Vector3(0, 3.42, 0), 0.045, DARK)
	var lamp: Vector3 = LAMPS.canal
	for band: Array in [[-0.45, 0.36, 0.52, WardBuilder.EMISSION_FILL], [-0.15, 0.52, 0.6, WardBuilder.EMISSION_ACCENT],
			[0.15, 0.6, 0.52, WardBuilder.EMISSION_ACCENT], [0.45, 0.52, 0.36, WardBuilder.EMISSION_FILL]]:
		p.glow(DistrictKit.cyl(band[2], band[1], 0.28, 12), lamp + Vector3(0, band[0], 0), AMBER, band[3])
	for y: float in [-0.62, -0.3, 0.0, 0.3, 0.62]:
		var wide: float = 0.4 if absf(y) > 0.5 else (0.62 if y == 0.0 else 0.55)
		p.drum(wide, wide, 0.04, lamp.y + y, DARK, 12)
	p.drum(0.1, 1.15, 0.45, 3.65, DARK, 4)
	p.drum(1.18, 1.18, 0.06, 3.42, BONE, 4)
	p.drum(0.05, 0.05, 0.4, 4.0, BONE, 5)
	p.light(AMBER, lamp + Vector3(0, -0.5, 1.0))

# Three piles lashed together with a caged lamp on the tallest, and floats strung to a stake along Rui's jetty
static func _mooring_post(p: Parts) -> void:
	p.rod(Vector3(0, -1, 0), Vector3(0, 3.9, 0), 0.2, WOOD, 8)
	p.rod(Vector3(0.6, -1, 0.35), Vector3(0.12, 2.7, 0.1), 0.15, WOOD, 7)
	p.rod(Vector3(0.45, -1, -0.5), Vector3(0.1, 2.5, -0.1), 0.15, WOOD, 7)
	for y: float in [2.0, 2.12, 2.24]:
		p.drum(0.36, 0.36, 0.07, y, BONE, 8)
	for y: float in [3.0, 3.5]:
		p.drum(0.23, 0.23, 0.26, y, BONE, 8)
	var lamp: Vector3 = LAMPS.market
	p.drum(0.3, 0.3, 0.08, 3.94, DARK, 8)
	p.glow(DistrictKit.cyl(0.21, 0.21, 0.6, 8), lamp, TEAL, WardBuilder.EMISSION_SIGN)
	p.drum(0.05, 0.36, 0.22, lamp.y + 0.42, DARK, 8)
	for k in 4:
		var a := k * TAU / 4.0 + PI / 4.0
		var out := Vector3(cos(a), 0, sin(a)) * 0.27
		p.rod(out + Vector3(0, 3.95, 0), out + Vector3(0, 4.65, 0), 0.02, DARK, 4)
	var stake := Vector3(-1.9, 0, 0.1)
	p.rod(stake + Vector3(0, -1, 0), stake + Vector3(-0.1, 1.2, 0), 0.12, WOOD, 7)
	var line := ProcMesh.catenary(Vector3(-0.15, 2.15, 0.1), stake + Vector3(-0.1, 1.1, 0), 0.25, 8)
	p.cord(line, 0.025, DARK)
	var floats := [OCHRE, BONE, OCHRE, DEEP_TEAL, OCHRE, BONE, OCHRE]
	for k in floats.size():
		p.ball(0.2, line[k + 1] + Vector3(0, -0.2, 0), floats[k])
	for k in 7:
		var top := line[k + 1]
		p.rod(top + Vector3(0, -0.2, 0), Vector3(line[mini(k + 2, 8)].x, -0.1, 0.12), 0.012, BONE, 3)
		p.rod(top + Vector3(0, -0.2, 0), Vector3(line[k].x, -0.1, 0.12), 0.012, BONE, 3)
	for k in 6:
		var along := k / 5.0
		p.ball(0.17, Vector3(lerpf(-0.3, -2.0, along), 0.05, 0.3 + sin(along * PI) * 0.3), floats[k])
	p.light(TEAL, Vector3(0.6, 3.2, 1.3))

# A bar screen out from the wall in front of the outfall, its rake gantry over it, and a work lamp on the end post
static func _trash_rack(p: Parts) -> void:
	var wall := -3.8
	for k in 13:
		var x := lerpf(wall + 0.25, -0.35, k / 12.0)
		p.rod(Vector3(x, -0.5, 0.35), Vector3(x, 2.3, -0.35), 0.05, RUST, 4)
	for bar: Vector2 in [Vector2(2.3, -0.35), Vector2(1.1, -0.05)]:
		p.box(Vector3(-wall, 0.16, 0.16), Vector3(wall * 0.5, bar.x, bar.y), DARK)
	for x: float in [wall + 0.1, 0.0]:
		p.box(Vector3(0.3, 4.6, 0.3), Vector3(x, 1.7, 0), DARK)
	for k in 8:
		p.box(Vector3(-wall / 8.0, 0.42, 0.34), Vector3(wall + 0.05 + (k + 0.5) * -wall / 8.0, 3.85, 0), OCHRE if k % 2 == 0 else DARK)
	p.box(Vector3(1.0, 0.7, 0.6), Vector3(-2.6, 3.4, 0), OCHRE)
	for x: float in [-2.9, -2.3]:
		p.rod(Vector3(x, 3.1, 0), Vector3(x, 1.75, 0.1), 0.03, BONE, 4)
	p.box(Vector3(1.3, 0.14, 0.4), Vector3(-2.6, 1.7, 0.15), OCHRE)
	for junk: Array in [[Vector3(1.3, 0.1, 0.25), Vector3(-1.2, 0.1, -0.6), WOOD], [Vector3(0.5, 0.35, 0.4), Vector3(-2.2, 0.12, -0.75), BONE],
			[Vector3(0.9, 0.12, 0.3), Vector3(-3.0, 0.12, -0.55), WOOD], [Vector3(0.35, 0.3, 0.35), Vector3(-1.9, 0.1, 0.62), DEEP_TEAL]]:
		p.box(junk[0], junk[1], junk[2])
	var lamp: Vector3 = LAMPS.drain
	p.rod(Vector3(0, 3.9, 0), Vector3(0, 5.2, 0), 0.07, DARK, 6)
	p.rod(Vector3(0, 5.15, 0), Vector3(-0.6, 5.15, 0.35), 0.05, DARK, 5)
	p.box(Vector3(0.75, 0.16, 0.55), lamp + Vector3(0, 0.22, -0.03), DARK)
	p.glow_box(Vector3(0.6, 0.32, 0.42), lamp, AMBER, WardBuilder.EMISSION_SIGN)
	p.light(AMBER, Vector3(-1.5, 3.0, 1.7))
	var mouth := Vector3(23.5, 0.9, -49.28) - WardBuilder.LANDMARKS.drain
	for k in 5:
		var x := (k - 2) * 0.45
		var reach := sqrt(1.35 * 1.35 - x * x)
		p.rod(mouth + Vector3(x, -reach, 0), mouth + Vector3(x, reach, 0), 0.05, RUST, 4)

# A big show cabinet the flood tipped into the basin, up to its coin door, facing the cut with its attract mode running
static func _sunken_cabinet(p: Parts) -> void:
	p.lean(Vector3(0.09, 0.0, 0.13))
	p.box(Vector3(1.7, 3.0, 0.9), Vector3(0, 1.3, 0.35), DARK)
	for side: float in [-0.9, 0.9]:
		p.box(Vector3(0.12, 4.6, 1.5), Vector3(side, 1.4, 0.1), DEEP_TEAL)
		p.box(Vector3(0.14, 0.16, 1.52), Vector3(side, 1.55, 0.1), BONE)
		p.box(Vector3(0.14, 0.16, 1.52), Vector3(side, 1.25, 0.1), OCHRE)
	p.box(Vector3(1.7, 0.2, 0.8), Vector3(0, 1.15, -0.65), BONE)
	p.ball(0.11, Vector3(-0.4, 1.55, -0.75), OCHRE)
	p.rod(Vector3(-0.4, 1.2, -0.75), Vector3(-0.4, 1.5, -0.75), 0.03, DARK, 4)
	for k in 3:
		p.glow(DistrictKit.cyl(0.08, 0.08, 0.06, 8), Vector3(0.1 + k * 0.25, 1.28, -0.75), AMBER, WardBuilder.EMISSION_ACCENT)
	p.box(Vector3(1.7, 0.75, 1.1), Vector3(0, 3.35, -0.1), DARK)
	p.glow_box(Vector3(1.55, 0.55, 0.08), LAMPS.arcade + Vector3(0, 0, 0.08), TEAL, WardBuilder.EMISSION_ACCENT)
	p.box(Vector3(1.9, 0.14, 1.5), Vector3(0, 3.8, 0.1), BONE)
	var screen := AdvertScreen.make(Vector2(1.45, 1.25), 107, TEAL, AMBER)
	screen.transform = p.frame * Transform3D(Basis.from_euler(Vector3(-0.12, PI, 0)), Vector3(0, 2.2, -0.2))
	p.node.add_child(screen)
	p.light(TEAL, Vector3(0, 2.0, -1.9))

# A banded tide staff under a wind cup and a light, its float wheel and pipe on the canal side, clear of the gate tower
static func _gauge_mast(p: Parts) -> void:
	p.drum(0.4, 0.45, 1.2, 0.0, DARK, 8)
	for k in 8:
		p.box(Vector3(0.42, 0.6, 0.42), Vector3(0, 0.9 + k * 0.6, 0), BONE if k % 2 == 0 else DARK)
	for k in 14:
		var long := 0.34 if k % 5 == 0 else 0.2
		for face: float in [-0.23, 0.23]:
			p.box(Vector3(0.03, 0.05, long), Vector3(face, 0.8 + k * 0.2, 0), OCHRE)
	p.rod(Vector3(0, -0.5, 0.42), Vector3(0, 4.0, 0.42), 0.13, DEEP_TEAL, 8)
	p.box(Vector3(0.16, 0.16, 1.65), Vector3(0, 4.2, 0.525), DARK)
	p.wheel(0.42, Vector3(0, 4.2, 0.75), OCHRE)
	p.rod(Vector3(0, 4.2, 1.27), Vector3(0, 3.7, 1.27), 0.02, DARK, 3)
	p.box(Vector3(0.24, 0.5, 0.24), Vector3(0, 3.5, 1.27), OCHRE)
	var lamp: Vector3 = LAMPS.floodgate
	p.drum(0.32, 0.32, 0.08, 5.4, DARK, 8)
	p.glow(DistrictKit.cyl(0.2, 0.2, 0.55, 8), lamp, TEAL, WardBuilder.EMISSION_SIGN)
	p.drum(0.06, 0.32, 0.2, 6.14, DARK, 8)
	for k in 3:
		var a := k * TAU / 3.0
		var cup := Vector3(cos(a) * 0.36, 6.5, sin(a) * 0.36)
		p.rod(Vector3(0, 6.5, 0), cup, 0.025, DARK, 3)
		p.ball(0.1, cup, BONE)
	p.rod(Vector3(0, 6.1, 0), Vector3(0, 6.55, 0), 0.03, DARK, 4)
	p.light(TEAL, Vector3(-1.4, 4.6, 0.6))

# A channel buoy with an open cage, its bell hung inside, a light on top and a St Andrew's cross
static func _bell_buoy(p: Parts) -> void:
	p.drum(1.05, 1.05, 0.55, 0.05, OCHRE, 14)
	p.drum(1.08, 1.08, 0.12, -0.05, DARK, 14)
	p.drum(0.75, 1.05, 0.35, 0.5, OCHRE, 14)
	for k in 4:
		var a := k * TAU / 4.0 + PI / 4.0
		var out := Vector3(cos(a), 0, sin(a))
		var beside := Vector3(cos(a + TAU / 4.0), 0, sin(a + TAU / 4.0))
		p.rod(out * 0.8 + Vector3(0, 0.6, 0), out * 0.35 + Vector3(0, 3.8, 0), 0.07, OCHRE, 5)
		p.rod(out * 0.66 + Vector3(0, 1.6, 0), beside * 0.66 + Vector3(0, 1.6, 0), 0.045, OCHRE, 4)
		p.rod(out * 0.46 + Vector3(0, 3.0, 0), beside * 0.46 + Vector3(0, 3.0, 0), 0.045, OCHRE, 4)
		p.rod(out * 0.42 + Vector3(0, 2.9, 0), out * 0.42 + Vector3(0, 1.95, 0), 0.02, DARK, 3)
		p.ball(0.08, out * 0.42 + Vector3(0, 1.9, 0), DARK)
	p.drum(0.14, 0.26, 0.3, 2.65, BRONZE, 12)
	p.drum(0.26, 0.42, 0.42, 2.3, BRONZE, 12)
	p.drum(0.46, 0.46, 0.08, 2.06, BRONZE, 12)
	var lamp: Vector3 = LAMPS.estuary
	p.drum(0.55, 0.55, 0.1, 3.85, DARK, 10)
	p.glow(DistrictKit.cyl(0.26, 0.26, 0.7, 10), lamp, AMBER, WardBuilder.EMISSION_SIGN)
	p.drum(0.08, 0.4, 0.2, 4.8, DARK, 10)
	for turn: float in [PI / 4.0, -PI / 4.0]:
		p.box(Vector3(0.14, 1.0, 0.14), Vector3(0, 5.35, 0), OCHRE, Vector3(turn, 0.49, 0))
	p.light(AMBER, Vector3(-1.4, 3.4, -0.6))

# Merges one landmark into a painted mesh and a glowing one
class Parts:
	var node: Node3D
	var frame := Transform3D.IDENTITY
	var _kit: DistrictKit
	var _solid := ProcMesh.Merger.new()
	var _lit := ProcMesh.Merger.new()

	func _init(kit: DistrictKit, parent: Node3D) -> void:
		_kit = kit
		node = parent

	func lean(rot: Vector3) -> void:
		frame = Transform3D(Basis.from_euler(rot), Vector3.ZERO)

	func box(size: Vector3, at: Vector3, color: Color, rot := Vector3.ZERO) -> void:
		_solid.add(_kit._plain_box(size), frame * DistrictKit.at(at, rot), _kit.paint, color)

	func drum(top: float, bottom: float, height: float, y: float, color: Color, sides: int) -> void:
		_solid.add(DistrictKit.cyl(top, bottom, height, sides), frame * DistrictKit.at(Vector3(0, y, 0)), _kit.paint, color)

	func wheel(radius: float, at: Vector3, color: Color) -> void:
		_solid.add(DistrictKit.cyl(radius, radius, 0.12, 12), frame * DistrictKit.at(at, Vector3(0, 0, PI * 0.5)), _kit.paint, color)

	func ball(radius: float, at: Vector3, color: Color) -> void:
		_solid.add(DistrictKit.ball(radius, 8), frame * DistrictKit.at(at), _kit.paint, color)

	func rod(from: Vector3, to: Vector3, radius: float, color: Color, sides := 5) -> void:
		cord(PackedVector3Array([from, to]), radius, color, sides)

	func cord(points: PackedVector3Array, radius: float, color: Color, sides := 4) -> void:
		_solid.add(ProcMesh.tube(points, radius, sides), frame, _kit.paint, color)

	func glow(mesh: Mesh, at: Vector3, color: Color, energy: float) -> void:
		_lit.add(mesh, frame * DistrictKit.at(at), _kit.glow, Color(color, energy / GLOW_SHADER_ENERGY))

	func glow_box(size: Vector3, at: Vector3, color: Color, energy: float) -> void:
		glow(_kit._plain_box(size), at, color, energy)

	# Clear of the solid parts and toward the way in, so it falls on the landmark's near side
	func light(color: Color, at: Vector3) -> void:
		var lamp := _kit.omni(node, frame * at, color, LIGHT_ENERGY, LIGHT_RANGE, 0.6)
		lamp.light_specular = 0.0  # Its glint on the water would read as a loose ball of light

	func commit() -> void:
		_solid.commit(node, "Solid", false)
		_lit.commit(node, "Lit", false)
		for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			mesh.visibility_range_end = SpotMarkers.SEEN_FROM
