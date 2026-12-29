class_name ScreenFx
extends CanvasLayer
# Sits over everything. The film: a light grade, vignette, grain, fine scanlines and a touch of colour fringing
# at the edges. And the cuts between moments: a shutter of horizontal bars, or a fade to black with a title card.

signal covered

const BLINK_SECONDS := 0.25

var filter: ColorRect
var shutter: Control
var card_label: Label
var card_sub: Label
var _bars := 0.0  # 0 open, 1 closed
var _glitch := 0.0
var _thin := false  # A blink's bars
var _plain := false  # This cut is a slow fade, whatever the effects setting
var _past_cover := false  # The screen has gone dark and the change behind it is made
var effects := GameSettings.EFFECTS_FULL

func _init() -> void:
	layer = 100
	filter = ColorRect.new()
	filter.set_anchors_preset(Control.PRESET_FULL_RECT)
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://ui/screen_filter.gdshader")
	filter.material = m
	add_child(filter)
	shutter = Control.new()
	shutter.set_anchors_preset(Control.PRESET_FULL_RECT)
	shutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shutter.draw.connect(_draw_shutter)
	add_child(shutter)
	card_label = UiKit.outline(UiKit.display("", 64, UiKit.BONE), 0)
	card_label.set_anchors_preset(Control.PRESET_CENTER)
	card_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_label.modulate.a = 0.0
	add_child(card_label)
	card_sub = UiKit.mono("", 24, UiKit.RED)
	card_sub.set_anchors_preset(Control.PRESET_CENTER)
	card_sub.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_sub.position.y += 60
	card_sub.modulate.a = 0.0
	add_child(card_sub)

func _process(delta: float) -> void:
	_glitch = maxf(_glitch - delta * 2.5, 0.0)
	(filter.material as ShaderMaterial).set_shader_parameter("glitch", _glitch)
	shutter.queue_redraw()

func set_effects(level: int) -> void:
	effects = level
	var film := filter.material as ShaderMaterial
	var full := level == GameSettings.EFFECTS_FULL
	film.set_shader_parameter("fringe", 0.0012 if full else 0.0)
	film.set_shader_parameter("grain", 0.045 if full else 0.0)
	if not full:
		_glitch = 0.0
	shutter.queue_redraw()

# Drops the film's grain, fringe and vignette, for a picture that's finished as it is
func leave_the_picture_alone() -> void:
	for part: String in ["fringe", "grain", "vignette", "scan", "grade"]:
		(filter.material as ShaderMaterial).set_shader_parameter(part, 0.0)

# With effects off a cut is a plain fade to black, no shutter bars
func fades_plainly() -> bool:
	return effects == GameSettings.EFFECTS_OFF

func glitch(amount := 1.0) -> void:
	if effects != GameSettings.EFFECTS_FULL:
		return
	_glitch = maxf(_glitch, amount)

func _draw_shutter() -> void:
	if _bars <= 0.001:
		return
	if fades_plainly() or _plain:
		shutter.draw_rect(Rect2(Vector2.ZERO, shutter.size), Color(UiKit.INK, _bars))
		return
	var size := shutter.size
	var count := 28 if _thin else 14
	var h := size.y / count
	for i in count:
		# Bars close from alternate sides, staggered, like blinds dropping
		var t := clampf(_bars * 1.6 - float(i % 4) * 0.12, 0.0, 1.0)
		var w := size.x * t
		var x := 0.0 if i % 2 == 0 else size.x - w
		shutter.draw_rect(Rect2(x, i * h, w, h + 1), UiKit.INK)
		if t > 0.0 and t < 1.0 and not _thin:
			var edge_x := x + w if i % 2 == 0 else x
			shutter.draw_rect(Rect2(edge_x - 2, i * h, 4, h), UiKit.RED)

func _set_bars(v: float) -> void:
	_bars = v

# Closes the shutter, calls the middle step, then opens again. With a title, holds a card in the dark.
func cut(middle: Callable, title := "", sub := "", hold := 0.0) -> void:
	await _cut(middle, title, sub, hold, 0.45, false)

# A slow fade to black and back, for falling asleep
func slow_fade(middle: Callable, title := "", sub := "", hold := 0.0, seconds := 1.6) -> void:
	await _cut(middle, title, sub, hold, seconds, true)

func _cut(middle: Callable, title: String, sub: String, hold: float, close_seconds: float, plain: bool) -> void:
	if not plain:
		glitch(0.6)
	_thin = false
	_plain = plain
	_past_cover = false
	var tw := create_tween()
	tw.tween_method(_set_bars, 0.0, 1.0, close_seconds).set_trans(Tween.TRANS_SINE if plain else Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished
	middle.call()
	_past_cover = true
	covered.emit()
	await _uncover(title, sub, hold)
	if not plain:
		glitch(0.3)

# Fades to black and stays there, for handing over to another scene
func go_dark(seconds := 0.9) -> void:
	_plain = true
	var tw := create_tween()
	tw.tween_method(_set_bars, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw.finished

# Starts black, as another scene's go_dark() left it, and opens
func come_up(title := "", sub := "", hold := 0.0) -> void:
	_plain = true
	_past_cover = true
	_set_bars(1.0)
	await _uncover(title, sub, hold)

func _uncover(title: String, sub: String, hold: float) -> void:
	if title != "":
		card_label.text = title
		card_sub.text = sub
		var tin := create_tween().set_parallel()
		tin.tween_property(card_label, "modulate:a", 1.0, 0.3)
		tin.tween_property(card_sub, "modulate:a", 1.0, 0.3).set_delay(0.15)
		await tin.finished
		await get_tree().create_timer(hold).timeout
		var tout := create_tween().set_parallel()
		tout.tween_property(card_label, "modulate:a", 0.0, 0.25)
		tout.tween_property(card_sub, "modulate:a", 0.0, 0.25)
		await tout.finished
	var tw2 := create_tween()
	tw2.tween_method(_set_bars, 1.0, 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw2.finished
	_plain = false

# A quick shutter of thin bars round the middle step, with no card
func blink(middle: Callable, seconds := BLINK_SECONDS) -> void:
	glitch(0.2)
	_thin = true
	_plain = false
	_past_cover = false
	var tw := create_tween()
	tw.tween_method(_set_bars, 0.0, 1.0, seconds * 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished
	middle.call()
	_past_cover = true
	covered.emit()
	var tw2 := create_tween()
	tw2.tween_method(_set_bars, 1.0, 0.0, seconds * 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw2.finished

func is_busy() -> bool:
	return _bars > 0.001

func is_shut() -> bool:
	return _bars >= 1.0

func is_blinking() -> bool:
	return is_busy() and _thin

func past_cover() -> bool:
	return is_busy() and _past_cover
