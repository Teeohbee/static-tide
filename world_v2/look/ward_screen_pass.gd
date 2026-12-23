class_name WardScreenPass
extends RefCounted
# A full-screen shader drawn straight on the rendering device. Render thread only.

var _shader: RID
var _pipelines := {}  # Framebuffer format -> pipeline

func _init(file: RDShaderFile) -> void:
	_shader = RenderingServer.get_rendering_device().shader_create_from_spirv(file.get_spirv())

func free_shader() -> void:
	if _shader.is_valid():
		RenderingServer.get_rendering_device().free_rid(_shader)  # Its pipelines go with it
		_shader = RID()

func draw(target: RID, uniforms: Array[RDUniform], push := PackedByteArray()) -> void:
	var rd := RenderingServer.get_rendering_device()
	var framebuffer := FramebufferCacheRD.get_cache_multipass([target], [], 1)
	var format := rd.framebuffer_get_format(framebuffer)
	if not _pipelines.has(format):
		var blend := RDPipelineColorBlendState.new()
		blend.attachments = [RDPipelineColorBlendStateAttachment.new()]
		_pipelines[format] = rd.render_pipeline_create(_shader, format, -1, RenderingDevice.RENDER_PRIMITIVE_TRIANGLES,
			RDPipelineRasterizationState.new(), RDPipelineMultisampleState.new(), RDPipelineDepthStencilState.new(), blend)
	var list := rd.draw_list_begin(framebuffer)
	rd.draw_list_bind_render_pipeline(list, _pipelines[format])
	rd.draw_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_shader, 0, uniforms), 0)
	if not push.is_empty():
		rd.draw_list_set_push_constant(list, push, push.size())
	rd.draw_list_draw(list, false, 1, 3)
	rd.draw_list_end()

static func sampled(binding: int, sampler: RID, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	uniform.binding = binding
	uniform.add_id(sampler)
	uniform.add_id(texture)
	return uniform

static func buffer(binding: int, rid: RID, type := RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = type
	uniform.binding = binding
	uniform.add_id(rid)
	return uniform
