@tool
class_name WardCapture
extends CompositorEffect
# Keeps what a helper camera (the mirror's or the sun's) drew, in a texture the ward's shaders read

const COPY := preload("res://world_v2/look/ward_copy.glsl")

var shared: WardShared
var from_sun := false
var city_x := -1e5  # What's west of here is city too
var _pass: WardScreenPass
var _sampler: RID

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_OPAQUE

func _render_callback(_type: int, data: RenderData) -> void:
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if shared == null or buffers == null:
		return
	if _pass == null:
		_pass = WardScreenPass.new(COPY)
		_sampler = RenderingServer.get_rendering_device().sampler_create(RDSamplerState.new())
	var scene := data.get_render_scene_data()
	var projection := scene.get_cam_projection()
	var camera := scene.get_cam_transform()
	var target := shared.shadow.texture_rd_rid
	if not from_sun:
		shared.size_mirror(buffers.get_internal_size())
		target = shared.mirror.texture_rd_rid
	var push := PackedFloat32Array([1.0 / projection.x.x, absf(1.0 / projection.y.y), projection.z.z, projection.w.z,
		camera.basis.x.z, camera.basis.y.z, camera.basis.z.z, camera.origin.z,
		camera.basis.x.x, camera.basis.y.x, camera.basis.z.x, camera.origin.x, 1.0 if from_sun else 0.0, city_x, 0, 0])
	_pass.draw(target, [WardScreenPass.sampled(0, _sampler, buffers.get_color_layer(0)),
		WardScreenPass.sampled(1, _sampler, buffers.get_depth_layer(0))], push.to_byte_array())

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _pass != null:
		_pass.free_shader()
		RenderingServer.get_rendering_device().free_rid(_sampler)
