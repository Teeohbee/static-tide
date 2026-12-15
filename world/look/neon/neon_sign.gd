@tool
class_name NeonSign
extends Node3D
## A neon sign: glowing text on a dark backboard with an optional tube frame,
## a coloured light that spills onto wet surfaces, and an optional flicker.
## Text faces +Z. Everything is generated, so just edit the exports.

enum Flicker { NONE, HUM, BROKEN }

@export_multiline var text: String = "NEON":
	set(v): text = v; _rebuild()
@export var color: Color = Color(1.0, 0.2, 0.6):
	set(v): color = v; _rebuild()
@export var frame_color: Color = Color(0.2, 0.9, 1.0):
	set(v): frame_color = v; _rebuild()
@export var glow_energy: float = 7.0:
	set(v): glow_energy = v; _rebuild()
@export var font_size: int = 64:
	set(v): font_size = v; _rebuild()
@export var show_frame: bool = true:
	set(v): show_frame = v; _rebuild()
@export var show_backboard: bool = true:
	set(v): show_backboard = v; _rebuild()
@export_group("Light")
## Off for small clutter signs: no OmniLight, so dozens of them stay cheap.
@export var cast_light: bool = true:
	set(v): cast_light = v; _rebuild()
@export var light_energy: float = 2.5:
	set(v): light_energy = v; _rebuild()
@export var light_range: float = 7.0:
	set(v): light_range = v; _rebuild()
## How strongly the light shows up in volumetric fog (the halo in the rain).
@export var fog_halo: float = 3.0:
	set(v): fog_halo = v; _rebuild()
@export_group("Flicker")
@export var flicker: Flicker = Flicker.HUM
@export var flicker_seed: int = 0

const PIXEL_SIZE := 0.01
const REFLECTION_ENERGY := 1.0

var _text_mat: StandardMaterial3D
var _frame_mat: StandardMaterial3D
var _light: OmniLight3D
var _reflection: NeonReflection
var _reflect_at: Variant = null  # Where on the water the sign smears, if it's near the canal
## Brightness multiplier for the time of day (1 at night). Cheap to change: no rebuild.
var dim := 1.0:
	set(v):
		dim = v
		_apply_energy(1.0)
var _off_timer := 0.0
var _t := 0.0


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children():
		if c.has_meta(&"neon_generated"):
			remove_child(c)
			c.queue_free()

	var tm := TextMesh.new()
	tm.text = text
	tm.font_size = font_size
	tm.pixel_size = PIXEL_SIZE
	tm.depth = 0.03
	tm.curve_step = 2.0 # chunkier, low-poly letters
	_text_mat = _emissive(color, glow_energy)
	var label := _add_mesh(tm, _text_mat, Vector3(0, 0, 0.06))
	var aabb := tm.get_aabb()
	var w := aabb.size.x + 0.35
	var h := aabb.size.y + 0.3
	label.position.y = -aabb.get_center().y

	if show_backboard:
		var board := BoxMesh.new()
		board.size = Vector3(w, h, 0.08)
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.03, 0.03, 0.035)
		bm.roughness = 0.35
		bm.metallic = 0.6
		_add_mesh(board, bm, Vector3.ZERO)

	if show_frame:
		_frame_mat = _emissive(frame_color, glow_energy * 0.8)
		var t := 0.035
		for spec in [
			[Vector3(w, t, t), Vector3(0, h * 0.5, 0.06)],
			[Vector3(w, t, t), Vector3(0, -h * 0.5, 0.06)],
			[Vector3(t, h, t), Vector3(w * 0.5, 0, 0.06)],
			[Vector3(t, h, t), Vector3(-w * 0.5, 0, 0.06)],
		]:
			var bar := BoxMesh.new()
			bar.size = spec[0]
			_add_mesh(bar, _frame_mat, spec[1])

	_reflection = null
	if _reflect_at != null:
		_reflection = NeonReflection.new()
		_reflection.set_meta(&"neon_generated", true)
		_reflection.set_tint(color)
		add_child(_reflection)
		_reflection.global_position = _reflect_at
	if not cast_light:
		_light = null
		_apply_energy(1.0)
		return
	_light = OmniLight3D.new()
	_light.set_meta(&"neon_generated", true)
	_light.light_color = color
	_light.light_energy = light_energy
	_light.omni_range = light_range
	_light.omni_attenuation = 1.4
	_light.light_volumetric_fog_energy = fog_halo
	_light.light_specular = 1.0
	_light.shadow_enabled = false
	_light.position = Vector3(0, 0, 0.6)
	# Far signs stop lighting the scene: a city of them is too many lights for the Deck
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 30.0
	_light.distance_fade_length = 10.0
	add_child(_light)
	_apply_energy(1.0)


func _emissive(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c.lerp(Color.WHITE, 0.3)
	m.emission_enabled = true
	m.emission = c.lerp(Color.WHITE, 0.15)
	m.emission_energy_multiplier = energy
	m.roughness = 0.2
	return m


func _add_mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.set_meta(&"neon_generated", true)
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Puts the sign's smear on the water at `water_point` (see NeonReflection.water_spot)
func reflect_at(water_point: Vector3) -> void:
	_reflect_at = water_point
	_rebuild()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or flicker == Flicker.NONE or _text_mat == null:
		return
	_t += delta
	var k := 1.0
	match flicker:
		Flicker.HUM:
			k = 0.93 + 0.07 * sin(_t * 47.0 + flicker_seed) * sin(_t * 13.0)
		Flicker.BROKEN:
			if _off_timer > 0.0:
				_off_timer -= delta
				k = 0.08
			elif randf() < delta * 0.6:
				_off_timer = randf_range(0.04, 0.25)
			else:
				k = 0.9 + 0.1 * sin(_t * 60.0)
	_apply_energy(k)


func _apply_energy(k: float) -> void:
	if _text_mat:
		_text_mat.emission_energy_multiplier = glow_energy * k * dim
	if _frame_mat:
		_frame_mat.emission_energy_multiplier = glow_energy * 0.8 * dim
	if _light:
		_light.light_energy = light_energy * k * dim
	if _reflection:
		_reflection.set_energy(REFLECTION_ENERGY * k * dim)
