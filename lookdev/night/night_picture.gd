@tool
class_name NightPicture
extends WardPicture
# The ward's picture with the city on three sides and further off

const NIGHT := preload("res://lookdev/night/night_picture.glsl")

func _make(rd: RenderingDevice) -> void:
	super(rd)
	_pass.free_shader()
	_pass = WardScreenPass.new(NIGHT)
