class_name ShipLogView
extends PanelContainer
# The ship log on Y: jobs, records and fish as pages of one book. Left and right turn the page, up and down browse
# it. It opens where it was left.

var pages: Array[LogPage] = [JobsPage.new(), RecordsPage.new(), FishLog.new()]
var page_index := 0
var page: LogPage:
	get:
		return pages[page_index]
var progress_label: Label
var tabs: Control
var prompts: PromptBar

const TAB_SIZE := 32
const TAB_GAP := 34.0

func _init() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(1172, 700)
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.DIM, 0.95, 24.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	tabs = Control.new()
	tabs.custom_minimum_size = Vector2(0, 54)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.draw.connect(_draw_tabs)
	head.add_child(tabs)
	progress_label = UiKit.mono("", 22, UiKit.DIM)
	progress_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(progress_label)
	for each_page in pages:
		box.add_child(each_page)
	prompts = PromptBar.new()
	prompts.align = HORIZONTAL_ALIGNMENT_RIGHT
	prompts.font_size = 20
	prompts.set_prompts([["← →", "Page"], ["D-PAD", "Browse"], ["B", "Close"]])
	box.add_child(prompts)
	visible = false

func open() -> void:
	visible = true
	_show_page()

func turn(step: int) -> void:
	page_index = wrapi(page_index + step, 0, pages.size())
	Audio.play_cue("ui_move")
	_show_page()

func move(step: int) -> void:
	page.move(step)

# Opens the log at one kind of page (FishLog, JobsPage or RecordsPage)
func show_page(kind: Script) -> void:
	page_index = pages.find_custom(func(each_page: LogPage) -> bool: return is_instance_of(each_page, kind))
	open()

func _show_page() -> void:
	for each_page in pages:
		each_page.visible = each_page == page
	page.shown()
	progress_label.text = page.progress()
	tabs.queue_redraw()

func _draw_tabs() -> void:
	var x := 0.0
	for each_page in pages:
		var on := each_page == page
		var width := UiKit.DISPLAY_FONT.get_string_size(each_page.tab_title(), HORIZONTAL_ALIGNMENT_LEFT, -1, TAB_SIZE).x
		tabs.draw_string(UiKit.DISPLAY_FONT, Vector2(x, 38), each_page.tab_title(), HORIZONTAL_ALIGNMENT_LEFT, -1, TAB_SIZE,
			UiKit.BONE if on else UiKit.FAINT)
		if on:
			tabs.draw_rect(Rect2(x, 48, width, 4), UiKit.AMBER)
		x += width + TAB_GAP
