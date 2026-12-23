class_name WardLamps
extends RefCounted
# Fills the ward's volume of light on the graphics card, whenever a lamp comes on or moves

const SPLAT := preload("res://world_v2/look/ward_lamps.glsl")
const BOX_AT := Vector3(-17, -1, -44)
const BOX := Vector3(34, 25, 52)
const NUMBERS := 8

class Batch:
	var buffer: RID
	var bindings: RID
	var room := 0

var _shader: RID
var _pipeline: RID
var _still := Batch.new()
var _moving := Batch.new()

# The lamps that stay put. lamps: x, y, z, power, r, g, b, moment for each. Render thread only.
func fill(shared: WardShared, lamps: PackedFloat32Array, how_far_on: float) -> void:
	_splat(_still, lamps, how_far_on, false, [shared.still_light, shared.still_direction,
		shared.lamp_light.texture_rd_rid, shared.lamp_direction.texture_rd_rid])

# The lamps on the tug, on top of those
func add_moving(shared: WardShared, lamps: PackedFloat32Array, how_far_on: float) -> void:
	_splat(_moving, lamps, how_far_on, true, [shared.lamp_light.texture_rd_rid, shared.lamp_direction.texture_rd_rid,
		shared.still_light, shared.still_direction])

func _splat(batch: Batch, lamps: PackedFloat32Array, how_far_on: float, add: bool, images: Array[RID]) -> void:
	var rd := RenderingServer.get_rendering_device()
	if not _shader.is_valid():
		_shader = rd.shader_create_from_spirv(SPLAT.get_spirv())
		_pipeline = rd.compute_pipeline_create(_shader)
	@warning_ignore("integer_division")
	var count := lamps.size() / NUMBERS
	if count > batch.room or batch.room == 0:
		if batch.buffer.is_valid():
			rd.free_rid(batch.buffer)  # The uniform set goes with it
		batch.room = maxi(count, 1)
		batch.buffer = rd.storage_buffer_create(batch.room * NUMBERS * 4)
		batch.bindings = rd.uniform_set_create([_image(0, images[0]), _image(1, images[1]),
			WardScreenPass.buffer(2, batch.buffer, RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER),
			_image(3, images[2]), _image(4, images[3])], _shader, 0)
	if count > 0:
		var bytes := lamps.to_byte_array()
		rd.buffer_update(batch.buffer, 0, bytes.size(), bytes)
	var push := PackedFloat32Array([BOX_AT.x, BOX_AT.y, BOX_AT.z, -count - 1.0 if add else float(count),
		BOX.x, BOX.y, BOX.z, how_far_on]).to_byte_array()
	var list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list, _pipeline)
	rd.compute_list_bind_uniform_set(list, batch.bindings, 0)
	rd.compute_list_set_push_constant(list, push, push.size())
	@warning_ignore("integer_division")
	var groups := (WardShared.LIGHT_CELLS + Vector3i(3, 3, 3)) / 4
	rd.compute_list_dispatch(list, groups.x, groups.y, groups.z)
	rd.compute_list_end()

func free_buffers() -> void:
	var rd := RenderingServer.get_rendering_device()
	for rid: RID in [_still.buffer, _moving.buffer, _shader]:
		if rid.is_valid():
			rd.free_rid(rid)

static func _image(binding: int, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	uniform.binding = binding
	uniform.add_id(texture)
	return uniform
