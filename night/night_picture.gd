@tool
class_name NightPicture
extends WardPicture
# The ward's picture with the city on three sides and further off, on a sea with a swell and still water

const NIGHT := preload("res://night/night_picture.glsl")

func _shader() -> RDShaderFile:
	return NIGHT

func _more_uniforms() -> Array[RDUniform]:
	var night := look as NightLook
	return [WardScreenPass.buffer(7, night.sea_uniforms()), WardScreenPass.buffer(8, night.still_uniforms())]
