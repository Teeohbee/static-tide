extends Node
# The DisplayScaling autoload. One build has to look right on two screens: the Steam Deck (1280x800, 16:10) and the
# Steam Machine on a 4K 16:9 TV. The window starts fullscreen (project.godot) and canvas_items stretch redraws the UI
# crisply at the screen's real size.
#
# Full-resolution 3D at 4K is about eight times the Deck's pixels, so the 3D is drawn at no more than 1440 lines and
# scaled up with FSR, which Forward+ supports and which keeps the neon edges sharper than a plain bilinear stretch.
# UI is 2D and isn't affected. On the Deck the scale is 1.0 and nothing is rescaled, so this stacks with the Deck quality preset (fewer
# shadows and lighter fog, see Ward._tune_lights and NightRainEnvironment) without changing it. Ported from
# Deadcast's DisplayScaling.

const MAXIMUM_3D_RENDER_HEIGHT := 1440

func _ready() -> void:
	get_viewport().size_changed.connect(apply_3d_render_scale)
	apply_3d_render_scale()

# The fraction of the window's resolution to draw 3D at: full resolution up to MAXIMUM_3D_RENDER_HEIGHT lines,
# scaled down to that height above it.
static func render_scale_3d_for_window_height(window_height: int) -> float:
	if window_height <= MAXIMUM_3D_RENDER_HEIGHT:
		return 1.0
	return float(MAXIMUM_3D_RENDER_HEIGHT) / float(window_height)

func apply_3d_render_scale() -> void:
	var root_viewport := get_viewport()
	var render_scale := render_scale_3d_for_window_height(DisplayServer.window_get_size().y)
	root_viewport.scaling_3d_mode = scaling_mode_for_render_scale(render_scale)
	root_viewport.scaling_3d_scale = render_scale

# FSR only when it's scaling up. At full resolution bilinear does nothing, where FSR would still sharpen, and the
# Deck's look was signed off without that.
static func scaling_mode_for_render_scale(render_scale: float) -> Viewport.Scaling3DMode:
	if render_scale < 1.0:
		return Viewport.SCALING_3D_MODE_FSR
	return Viewport.SCALING_3D_MODE_BILINEAR
