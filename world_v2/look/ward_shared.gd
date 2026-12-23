class_name WardShared
extends RefCounted
# The textures the ward's passes hand each other: the mirror, the sun's shadow map and the lamps' light

const SHADOW_SIZE := 2048
const LIGHT_CELLS := Vector3i(48, 32, 52)

var mirror := Texture2DRD.new()
var shadow := Texture2DRD.new()
var lamp_light := Texture3DRD.new()
var lamp_direction := Texture3DRD.new()
var still_light := RID()  # The lamps' light without the tug's
var still_direction := RID()
var mirror_size := Vector2i.ZERO

func make() -> void:
	shadow.texture_rd_rid = _texture(Vector3i(SHADOW_SIZE, SHADOW_SIZE, 1), RenderingDevice.DATA_FORMAT_R32_SFLOAT, true)
	lamp_light.texture_rd_rid = _texture(LIGHT_CELLS, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, false)
	lamp_direction.texture_rd_rid = _texture(LIGHT_CELLS, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, false)
	still_light = _texture(LIGHT_CELLS, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, false)
	still_direction = _texture(LIGHT_CELLS, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, false)
	size_mirror(Vector2i(2, 2))

func size_mirror(size: Vector2i) -> void:
	if size == mirror_size:
		return
	mirror_size = size
	var old := mirror.texture_rd_rid
	mirror.texture_rd_rid = _texture(Vector3i(size.x, size.y, 1), RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, true)
	_free(old)

func free_textures() -> void:
	_free(still_light)
	_free(still_direction)
	for texture: Texture2DRD in [mirror, shadow]:
		var rid := texture.texture_rd_rid
		texture.texture_rd_rid = RID()
		_free(rid)
	for texture: Texture3DRD in [lamp_light, lamp_direction]:
		var rid := texture.texture_rd_rid
		texture.texture_rd_rid = RID()
		_free(rid)

static func _free(rid: RID) -> void:
	if rid.is_valid():
		RenderingServer.get_rendering_device().free_rid(rid)

static func _texture(size: Vector3i, format: RenderingDevice.DataFormat, drawn_to: bool) -> RID:
	var made := RDTextureFormat.new()
	made.format = format
	made.width = size.x
	made.height = size.y
	made.depth = size.z
	made.texture_type = RenderingDevice.TEXTURE_TYPE_3D if size.z > 1 else RenderingDevice.TEXTURE_TYPE_2D
	made.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT \
		| RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT \
		| (RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT if drawn_to else RenderingDevice.TEXTURE_USAGE_STORAGE_BIT)
	var device := RenderingServer.get_rendering_device()
	var rid := device.texture_create(made, RDTextureView.new())
	device.texture_clear(rid, Color(1, 1, 1, 1) if format == RenderingDevice.DATA_FORMAT_R32_SFLOAT else Color(0, 0, 0, 0), 0, 1, 0, 1)
	return rid
