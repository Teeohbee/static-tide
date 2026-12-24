@tool
class_name NightFinish
extends WardFinish
# The ward's glow and rain, with water on the lens

const WET := preload("res://lookdev/night/night_finish.glsl")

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
		WardScreenPass.sampled(2, _linear, b), WardScreenPass.buffer(7, (look as NightLook).sea_uniforms())])

func _make(rd: RenderingDevice) -> void:
	super(rd)
	_finish.free_shader()
	_finish = WardScreenPass.new(WET)
