class_name DeckLook
extends NightLook
# A paler, thicker fog that the buildings stand dark in, and the tug's light moved to the lamp over the sonar

const FOG := Color(0.205, 0.245, 0.285)
const SKY := Color(0.125, 0.155, 0.195)
const DEEP := Color(0.055, 0.085, 0.110)
const SHALLOW := Color(0.120, 0.165, 0.195)
const THICK := 0.034
const DIM := Color(0.62, 0.76, 0.95)
const CITY := 0.3
const LAMP := 0.95

# Draws nothing of the ward while something covers it
func rest(covered: bool) -> void:
	get_viewport().disable_3d = covered
	_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED if covered else SubViewport.UPDATE_ALWAYS

func _apply() -> void:
	if tug != null:
		work_lamp = DeckKit.light_on(tug, DeckKit.WORK_LAMP, DeckKit.WORK_LIGHT)
		sonar_light = DeckKit.light_on(tug, DeckKit.SCREEN_LIGHT, DeckKit.SCREEN_GLOWS)
	super()
	state.fog = FOG
	state.fog_density = THICK
	state.zenith = SKY
	state.deep = DEEP
	state.shallow = SHALLOW
	state.horizon = FOG
	state.light_up *= DIM
	state.light_down *= DIM
	state.city *= CITY
	state.adverts = 0.0
	_set_global(&"ward_light_up", _with(state.light_up, state.night))
	_set_global(&"ward_light_down", _with(state.light_down, state.day))
	_set_global(&"ward_zenith", _with(state.zenith, state.lamps))
	_set_global(&"ward_horizon", _with(state.horizon, state.city))
	_set_global(&"ward_sun", Vector4(state.towards_sun.x, state.towards_sun.y, state.towards_sun.z, state.adverts))

func _tug_lamp() -> Vector4:
	if tug == null:
		return Vector4.ZERO
	return DeckKit.light_on(tug, DeckKit.lamp_at(), LAMP)
