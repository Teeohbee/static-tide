@tool
class_name NightPicture
extends WardPicture
# The ward's picture with the city on three sides and further off, on a sea with a swell

const NIGHT := preload("res://lookdev/night/night_picture.glsl")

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
	_pass.draw(picture, [
		WardScreenPass.buffer(0, look.uniforms_for(data, size)),
		WardScreenPass.sampled(1, _nearest, colour),
		WardScreenPass.sampled(2, _nearest, buffers.get_depth_layer(0)),
		WardScreenPass.sampled(3, _nearest, buffers.get_texture(&"forward_clustered", &"normal_roughness")),
		WardScreenPass.sampled(4, _linear, look.shared.mirror.texture_rd_rid),
		WardScreenPass.sampled(5, _tiling, RenderingServer.texture_get_rd_texture(NOISE.get_rid())),
		WardScreenPass.sampled(6, _linear, look.shared.lamp_light.texture_rd_rid),
		WardScreenPass.buffer(7, (look as NightLook).sea_uniforms()),
		WardScreenPass.buffer(8, (look as NightLook).still_uniforms()),
	])
	_blit.draw(colour, [WardScreenPass.sampled(0, _nearest, picture)])

func _make(rd: RenderingDevice) -> void:
	super(rd)
	_pass.free_shader()
	_pass = WardScreenPass.new(NIGHT)
