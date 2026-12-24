@tool
class_name WardPicture
extends CompositorEffect
# Turns the lit ward into its picture: sky, water, ink and fog. WardFinish then adds glow and rain over everything.

const PICTURE := preload("res://world_v2/look/ward_picture.glsl")
const BLIT := preload("res://world_v2/look/ward_blit.glsl")
const NOISE := preload("res://world_v2/look/ward_noise.res")

var look: WardLook
var _pass: WardScreenPass
var _blit: WardScreenPass
var _nearest: RID
var _linear: RID
var _tiling: RID

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT
	needs_normal_roughness = true

func _render_callback(_type: int, data: RenderData) -> void:
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if look == null or buffers == null or not look.shared.mirror.texture_rd_rid.is_valid():
		return
	var rd := RenderingServer.get_rendering_device()
	if _pass == null:
		_make(rd)
	var size := buffers.get_internal_size()
	var colour := buffers.get_color_layer(0)
	var picture := WardFinish.scratch(buffers, &"picture", size)
	var uniforms: Array[RDUniform] = [
		WardScreenPass.buffer(0, look.uniforms_for(data, size)),
		WardScreenPass.sampled(1, _nearest, colour),
		WardScreenPass.sampled(2, _nearest, buffers.get_depth_layer(0)),
		WardScreenPass.sampled(3, _nearest, buffers.get_texture(&"forward_clustered", &"normal_roughness")),
		WardScreenPass.sampled(4, _linear, look.shared.mirror.texture_rd_rid),
		WardScreenPass.sampled(5, _tiling, RenderingServer.texture_get_rd_texture(NOISE.get_rid())),
		WardScreenPass.sampled(6, _linear, look.shared.lamp_light.texture_rd_rid),
	]
	uniforms.append_array(_more_uniforms())
	_pass.draw(picture, uniforms)
	_blit.draw(colour, [WardScreenPass.sampled(0, _nearest, picture)])

func _shader() -> RDShaderFile:
	return PICTURE

func _more_uniforms() -> Array[RDUniform]:
	return []

func _make(rd: RenderingDevice) -> void:
	_pass = WardScreenPass.new(_shader())
	_blit = WardScreenPass.new(BLIT)
	_nearest = rd.sampler_create(RDSamplerState.new())
	var linear := RDSamplerState.new()
	linear.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	linear.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_linear = rd.sampler_create(linear)
	linear.mip_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	linear.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
	linear.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
	_tiling = rd.sampler_create(linear)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _pass != null:
		_pass.free_shader()
		_blit.free_shader()
		for sampler: RID in [_nearest, _linear, _tiling]:
			RenderingServer.get_rendering_device().free_rid(sampler)
