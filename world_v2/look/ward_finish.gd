@tool
class_name WardFinish
extends CompositorEffect
# Glow and rain, over everything the frame drew

const BLUR := preload("res://world_v2/look/ward_blur.glsl")
const FINISH := preload("res://world_v2/look/ward_finish.glsl")
const BLIT := preload("res://world_v2/look/ward_blit.glsl")
const CONTEXT := &"ward"
const WHITE := 1.0

var look: WardLook
var _blur: WardScreenPass
var _finish: WardScreenPass
var _blit: WardScreenPass
var _nearest: RID
var _linear: RID

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT

static func scratch(buffers: RenderSceneBuffersRD, texture: StringName, size: Vector2i) -> RID:
	if buffers.has_texture(CONTEXT, texture):
		if buffers.get_texture_slice_size(CONTEXT, texture, 0) == size:
			return buffers.get_texture(CONTEXT, texture)
		buffers.clear_context(CONTEXT)
	const USAGE := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT
	return buffers.create_texture(CONTEXT, texture, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, USAGE,
		RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)

func _render_callback(_type: int, data: RenderData) -> void:
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if look == null or buffers == null:
		return
	var rd := RenderingServer.get_rendering_device()
	if _blur == null:
		_make(rd)
	var size := buffers.get_internal_size()
	@warning_ignore("integer_division")
	var small := (size / 4).max(Vector2i(2, 2))
	var colour := buffers.get_color_layer(0)
	var a := scratch(buffers, &"glow_a", small)
	var b := scratch(buffers, &"glow_b", small)
	var texel := Vector2.ONE / Vector2(small)
	_soften(colour, a, Vector2(texel.x, 0), WHITE)
	_soften(a, b, Vector2(0, texel.y))
	_soften(b, a, Vector2(texel.x * 2.6, 0))
	_soften(a, b, Vector2(0, texel.y * 2.6))
	var before := scratch(buffers, &"picture", size)
	_blit.draw(before, [WardScreenPass.sampled(0, _nearest, colour)])
	_finish.draw(colour, [WardScreenPass.buffer(0, look.uniforms_for(data, size)), WardScreenPass.sampled(1, _nearest, before),
		WardScreenPass.sampled(2, _linear, b)])

func _soften(from: RID, to: RID, step_size: Vector2, cut := 0.0) -> void:
	_blur.draw(to, [WardScreenPass.sampled(0, _linear, from)], PackedFloat32Array([step_size.x, step_size.y, cut, 0]).to_byte_array())

func _make(rd: RenderingDevice) -> void:
	_blur = WardScreenPass.new(BLUR)
	_finish = WardScreenPass.new(FINISH)
	_blit = WardScreenPass.new(BLIT)
	_nearest = rd.sampler_create(RDSamplerState.new())
	var linear := RDSamplerState.new()
	linear.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	linear.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_linear = rd.sampler_create(linear)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _blur != null:
		_blur.free_shader()
		_finish.free_shader()
		_blit.free_shader()
		RenderingServer.get_rendering_device().free_rid(_nearest)
		RenderingServer.get_rendering_device().free_rid(_linear)
