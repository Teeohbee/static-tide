class_name PartKit
extends RefCounted
# Shapes and materials for the small things built in code: the tug's fittings, the rod and float, the night rig.
# An instance pours parts into one mesh per material: M for solid detail, which casts shadows, and G for what glows.

# How bright an emissive thing glows
const EMISSION_FILL := 0.6  # Lit surfaces
const EMISSION_ACCENT := 1.5  # Small lights: the mooring rings
const EMISSION_SIGN := 3.0  # The float and rod lights
const EMISSION_HERO := 6.0

var metal: StandardMaterial3D
var paint: StandardMaterial3D
var glow: ShaderMaterial
var M := ProcMesh.Merger.new()
var G := ProcMesh.Merger.new()

func _init() -> void:
	metal = StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.metallic = 0.6
	metal.roughness = 0.4
	paint = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.55
	glow = ShaderMaterial.new()
	glow.shader = load("res://world/look/props/glow_vcol.gdshader")

func commit(parent: Node3D) -> void:
	var detail := Node3D.new()
	detail.name = "Detail"
	parent.add_child(detail)
	M.commit(detail, "Detail")
	var glowing := Node3D.new()
	glowing.name = "Glow"
	parent.add_child(glowing)
	G.commit(glowing, "Glow", false)

static func cyl(r_top: float, r_bot: float, h: float, sides := 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c

static func ball(r: float, seg := 8) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	@warning_ignore("integer_division")
	s.rings = seg / 2
	return s

static func at(p: Vector3, rot := Vector3.ZERO, scale := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(scale), p)

static func flat_material(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

static func glow_material(color: Color, energy := EMISSION_SIGN) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m

static func omni(parent: Node, pos: Vector3, col: Color, energy: float, range_m: float, fog := 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = range_m
	l.light_volumetric_fog_energy = fog
	l.position = pos
	parent.add_child(l)
	return l

static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, sides := 10) -> MeshInstance3D:
	return _place(parent, cyl(radius, radius, height, sides), pos, material)

static func sphere(parent: Node3D, radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	return _place(parent, ball(radius, 12), pos, material)

static func _place(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi
