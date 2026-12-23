class_name WardLamps
extends RefCounted
# Fills the ward's volume of light on the graphics card, whenever a lamp comes on or moves

const SPLAT := preload("res://world_v2/look/ward_lamps.glsl")
const BOX_AT := Vector3(-17, -1, -44)
const BOX := Vector3(34, 25, 52)
const NUMBERS := 8

var _shader: RID
var _pipeline: RID
var _buffer: RID
var _set: RID
var _room := 0

# lamps: x, y, z, power, r, g, b, moment for each. Render thread only.
func fill(shared: WardShared, lamps: PackedFloat32Array, how_far_on: float) -> void:
	var rd := RenderingServer.get_rendering_device()
	if not _shader.is_valid():
		_shader = rd.shader_create_from_spirv(SPLAT.get_spirv())
		_pipeline = rd.compute_pipeline_create(_shader)
	@warning_ignore("integer_division")
	var count := lamps.size() / NUMBERS
	if count == 0:
		return
	var bytes := lamps.to_byte_array()
	if count > _room:
		if _buffer.is_valid():
			rd.free_rid(_buffer)  # The uniform set goes with it
		_room = count
		_buffer = rd.storage_buffer_create(bytes.size())
		_set = rd.uniform_set_create([_image(0, shared.lamp_light.texture_rd_rid), _image(1, shared.lamp_direction.texture_rd_rid),
			WardScreenPass.buffer(2, _buffer, RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER)], _shader, 0)
	rd.buffer_update(_buffer, 0, bytes.size(), bytes)
	var push := PackedFloat32Array([BOX_AT.x, BOX_AT.y, BOX_AT.z, count, BOX.x, BOX.y, BOX.z, how_far_on]).to_byte_array()
	var list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list, _pipeline)
	rd.compute_list_bind_uniform_set(list, _set, 0)
	rd.compute_list_set_push_constant(list, push, push.size())
	@warning_ignore("integer_division")
	var groups := (WardShared.LIGHT_CELLS + Vector3i(3, 3, 3)) / 4
	rd.compute_list_dispatch(list, groups.x, groups.y, groups.z)
	rd.compute_list_end()

func free_buffers() -> void:
	var rd := RenderingServer.get_rendering_device()
	for rid: RID in [_buffer, _shader]:
		if rid.is_valid():
			rd.free_rid(rid)

static func _image(binding: int, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	uniform.binding = binding
	uniform.add_id(texture)
	return uniform
