class_name DeckLook
extends NightLook
# A paler, thicker fog that the buildings stand dark in, and the tug's light moved to the lamp over the sonar

const FOG := Color(0.205, 0.245, 0.285)
const SKY := Color(0.125, 0.155, 0.195)
const THICK := 0.0175
const CITY := 0.3
const LAMP := 0.62

func _apply() -> void:
	super()
	state.fog = FOG
	state.fog_density = THICK
	state.zenith = SKY
	state.horizon = FOG
	state.city *= CITY
	state.adverts = 0.0
	_set_global(&"ward_zenith", _with(state.zenith, state.lamps))
	_set_global(&"ward_horizon", _with(state.horizon, state.city))
	_set_global(&"ward_sun", Vector4(state.towards_sun.x, state.towards_sun.y, state.towards_sun.z, state.adverts))

func _tug_lamp() -> Vector4:
	if tug == null:
		return Vector4.ZERO
	var at := tug.global_transform * DeckKit.lamp_at()
	return Vector4(at.x, at.y, at.z, LAMP)
