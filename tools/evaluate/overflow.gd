class_name Overflow
extends RefCounted
# Words that don't fit: off the screen, out of their row or over each other

const SCREEN := Vector2(1280, 800)
const SPARE := 1.0
const GAP := 12.0  # Between a row's words and its number

static func under(root: Node) -> Array[String]:
	var found: Array[String] = []
	if root is SubViewport or root is CanvasItem and not (root as CanvasItem).visible or root is CanvasLayer and not (root as CanvasLayer).visible:
		return found
	if root is Label and (root as Label).text != "" and _is_off((root as Label).get_global_rect()):
		found.append("off the screen: " + (root as Label).text)
	if root is PanelContainer and _is_off((root as PanelContainer).get_global_rect()):
		found.append("off the screen: a panel, %s" % (root as PanelContainer).get_global_rect())
	if root is PromptBar and (root as PromptBar).total_width() > minf((root as PromptBar).size.x, SCREEN.x) + SPARE:
		found.append("off the screen: the buttons " + str((root as PromptBar).prompts.map(func(it: Array) -> String: return it[1])))
	if root is ChoiceMenu:
		found.append_array(_rows_of(root as ChoiceMenu))
	if root is Hud and (root as Hud).toast_showing() and (root as Hud)._toast_lines.size() > Hud.TOAST_MAX_LINES:
		found.append("too many lines: " + (root as Hud).toast_text)
	for child in root.get_children():
		found.append_array(under(child))
	return found

static func _is_off(at: Rect2) -> bool:
	return not Rect2(Vector2.ZERO, SCREEN).grow(SPARE).encloses(at)

static func _rows_of(menu: ChoiceMenu) -> Array[String]:
	var found: Array[String] = []
	for slot in menu.rows.size():
		var option: Dictionary = menu.options[menu.first_row() + slot]
		var words := UiKit.BOLD_FONT.get_string_size(String(option.text).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, menu.row_font_size()).x
		var value := UiKit.MONO_FONT.get_string_size(option.get("value", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(22)).x
		if UiKit.px(56) + words + (GAP + value if value > 0.0 else 0.0) + 14.0 > menu.rows[slot].size.x:
			found.append("too long for its row: %s  %s" % [option.text, option.get("value", "")])
	return found
