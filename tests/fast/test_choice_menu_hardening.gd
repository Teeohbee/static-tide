extends GdUnitTestSuite

const DT := 1.0 / 60.0

func _rows(n: int, desc := "") -> Array:
	var rows := []
	for i in n:
		rows.append({"id": str(i), "text": "Row %d" % i, "desc": desc})
	return rows

func _menu() -> ChoiceMenu:
	var menu: ChoiceMenu = auto_free(ChoiceMenu.new())
	add_child(menu)
	return menu

func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

func _run(menu: ChoiceMenu, seconds: float) -> void:
	for i in roundi(seconds / DT):
		menu._process(DT)

func test_six_and_eight_row_menus_keep_their_height() -> void:
	var menu := _menu()
	menu.open("Six", _rows(6, "A line about the row."), UiKit.AMBER, "SUB")
	await _settle()
	assert_float(menu.size.y).is_equal(552.0)
	menu.open("Eight", _rows(8, "A line about the row."), UiKit.AMBER, "SUB")
	await _settle()
	assert_float(menu.size.y).is_equal(656.0)

func test_a_menu_keeps_its_size_and_place_whatever_the_row_says() -> void:
	var options := _rows(4)
	options[1].desc = "A short line."
	options[2].desc = "A description long enough to run onto a second line under the list, and then well onto a third, however big the text."
	options[3].merge({"enabled": false, "why": "12 CR short. Not today."})
	for text_scale in GameSettings.TEXT_SCALES:
		UiKit.text_scale = text_scale
		var menu := _menu()
		menu.open("Menu", options)
		_run(menu, 0.3)
		await _settle()
		var opened := menu.get_rect()
		for i in options.size():
			menu.select(i)
			await _settle()
			assert_that(menu.get_rect()).is_equal(opened)
	UiKit.text_scale = 1.0

func test_a_menu_with_nothing_to_describe_leaves_no_gap() -> void:
	var menu := _menu()
	menu.open("Menu", _rows(4))
	assert_bool(menu.desc_label.visible).is_false()

func test_a_twenty_row_menu_fits_an_800_line_screen() -> void:
	var menu := _menu()
	menu.open("Twenty", _rows(20, "A description long enough to run onto a second line under the list of rows."), UiKit.AMBER, "SUB")
	await _settle()
	assert_float(menu.size.y).is_less_equal(ChoiceMenu.MAX_HEIGHT)
	assert_float(ChoiceMenu.MAX_HEIGHT).is_less_equal(800.0 - 2 * 40.0)
	assert_bool(menu.scrolls()).is_true()

func test_scrolling_keeps_the_selection_in_view() -> void:
	var menu := _menu()
	menu.open("Twenty", _rows(20))
	for i in 15:
		menu.move(1)
		assert_int(menu.selected).is_between(menu.first_row(), menu.first_row() + ChoiceMenu.VISIBLE_ROWS - 1)
	menu.move(-15)
	assert_int(menu.first_row()).is_equal(menu.selected)
	menu.move(-1)  # Wraps to the last row
	assert_int(menu.selected).is_equal(19)
	assert_int(menu.first_row()).is_equal(20 - ChoiceMenu.VISIBLE_ROWS)

func test_the_more_arrows_show_only_where_there_are_more_rows() -> void:
	var menu := _menu()
	menu.open("Twenty", _rows(20))
	assert_bool(menu.more_above()).is_false()
	assert_bool(menu.more_below()).is_true()
	menu.select(19)
	assert_bool(menu.more_above()).is_true()
	assert_bool(menu.more_below()).is_false()
	menu.open("Few", _rows(4))
	assert_bool(menu.scrolls() or menu.more_above() or menu.more_below()).is_false()

func test_closing_eases_out_before_hiding() -> void:
	var menu := _menu()
	menu.open("Menu", _rows(3))
	_run(menu, 0.3)
	menu.close()
	assert_bool(menu.is_open()).is_false()
	assert_bool(menu.visible).is_true()
	_run(menu, ChoiceMenu.EXIT_SECONDS * 0.5)
	assert_float(menu.modulate.a).is_between(0.1, 0.9)
	_run(menu, ChoiceMenu.EXIT_SECONDS)
	assert_bool(menu.visible).is_false()

func test_a_menu_that_replaces_another_dips_rather_than_popping_from_nothing() -> void:
	var menu := _menu()
	menu.open("First", _rows(3))
	_run(menu, 0.3)
	menu.open("Second", _rows(5))
	assert_float(menu.modulate.a).is_greater(0.3)
	assert_bool(menu.is_open()).is_true()

func test_opening_during_the_exit_cancels_it() -> void:
	var menu := _menu()
	menu.open("First", _rows(3))
	menu.close()
	menu.open("Second", _rows(3))
	_run(menu, 0.5)
	assert_bool(menu.visible and menu.is_open()).is_true()

func test_the_selection_is_one_colour_whatever_the_menu() -> void:
	for edge: Color in [UiKit.AMBER, UiKit.TEAL, UiKit.PINK, UiKit.RED]:
		var menu := _menu()
		menu.open("Menu", _rows(3), edge)
		assert_that(menu.selection_colour()).is_equal(ChoiceMenu.SELECTION)

func test_reopening_the_same_menu_stays_put() -> void:
	var menu := _menu()
	menu.open("Aquarium", _rows(3))
	_run(menu, 0.3)
	menu.open("Aquarium", _rows(4))
	assert_float(menu.modulate.a).is_equal(1.0)

func test_a_menu_opened_mid_entrance_never_drops_back_to_nothing() -> void:
	var menu := _menu()
	menu.open("First", _rows(3))
	_run(menu, 0.1)
	var shown := menu.modulate.a
	menu.open("Second", _rows(3))
	assert_float(menu.modulate.a).is_greater_equal(shown)

func test_a_handover_hides_the_menu_at_once() -> void:
	var menu := _menu()
	menu.open("Pause", _rows(3))
	_run(menu, 0.3)
	menu.close(false)
	assert_bool(menu.visible).is_false()
