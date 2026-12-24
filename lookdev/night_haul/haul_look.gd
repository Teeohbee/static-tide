class_name HaulLook
extends NightLook
# The night's look, with the tug's own lights at the console and over the line

const LAMP := 0.95
const UNDER_WAY := 0.25  # What the console's lights are turned down to while she sails

var at_work := 0.0  # 0 sailing to 1 at the console

func _apply() -> void:
	if tug != null:
		var bright := lerpf(UNDER_WAY, 1.0, at_work)
		work_lamp = DeckKit.light_on(tug, DeckKit.WORK_LAMP, DeckKit.WORK_LIGHT * bright)
		sonar_light = DeckKit.light_on(tug, DeckKit.SCREEN_LIGHT, DeckKit.SCREEN_GLOWS * bright)
	super()

func _tug_lamp() -> Vector4:
	return super() if tug == null else super().lerp(DeckKit.light_on(tug, DeckKit.lamp_at(), LAMP), at_work)

# Draws nothing of the ward while something covers it
func rest(covered: bool) -> void:
	get_viewport().disable_3d = covered
	_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED if covered else SubViewport.UPDATE_ALWAYS
