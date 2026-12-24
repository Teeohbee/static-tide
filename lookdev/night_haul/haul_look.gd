class_name HaulLook
extends NightLook
# The night's look, with still water over what lies below, the lamp she sweeps, and her own lights at the console

enum Signs { FROM_AFAR, LAMP_ONLY }

const NAMES := {Signs.FROM_AFAR: "Still water shows from afar", Signs.LAMP_ONLY: "Still water shows only in the lamp"}
const SHOWS := {Signs.FROM_AFAR: 0.85, Signs.LAMP_ONLY: 0.0}  # How much of a sign shows without the lamp
const MOST := 8
const BEAM_REACH := 62.0
const LAMP := 0.95
const HOME_GLOWS := 0.9
const UNDER_WAY := 0.25  # What the console's lights are turned down to while she sails

var signs := Signs.FROM_AFAR
var still: Array[Vector3] = []  # x, z, how wide
var beam_way := Vector2(0, -1)
var at_work := 0.0  # 0 sailing to 1 at the console

func _apply() -> void:
	if tug != null:
		var bright := lerpf(UNDER_WAY, 1.0, at_work)
		work_lamp = DeckKit.light_on(tug, DeckKit.WORK_LAMP, DeckKit.WORK_LIGHT * bright)
		sonar_light = DeckKit.light_on(tug, DeckKit.SCREEN_LIGHT, DeckKit.SCREEN_GLOWS * bright)
	super()

func _tug_lamp() -> Vector4:
	return super() if tug == null else super().lerp(DeckKit.light_on(tug, DeckKit.lamp_at(), LAMP), at_work)

# Home's lamps hang in the air whatever the weather, so there's always a way back
func _home_glow() -> float:
	return maxf(super(), HOME_GLOWS)

func _still_numbers() -> PackedFloat32Array:
	var numbers := PackedFloat32Array()
	for i in MOST:
		var it := still[i] if i < still.size() else Vector3.ZERO
		numbers.append_array([it.x, it.y, it.z, 0.0])
	numbers.append_array([beam_way.x, beam_way.y, 1.0 - at_work, BEAM_REACH])
	numbers.append_array([tug.global_position.x, tug.global_position.z, SHOWS[signs], 0.0])
	return numbers

# Draws nothing of the ward while something covers it
func rest(covered: bool) -> void:
	get_viewport().disable_3d = covered
	_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED if covered else SubViewport.UPDATE_ALWAYS
