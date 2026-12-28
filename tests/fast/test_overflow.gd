extends GameSuite

const LONG := "A very long name for something that was never going to fit on one line of a menu"

func _on_screen(node: Control) -> Control:
	var screen := SubViewport.new()
	screen.size = Overflow.SCREEN
	add_child(auto_free(screen))
	screen.add_child(node)
	return node

func _menu(rows: Array) -> ChoiceMenu:
	var menu := _on_screen(ChoiceMenu.new()) as ChoiceMenu
	menu.open("Paused", rows)
	for frame in 15:
		await get_tree().process_frame
	return menu

func test_a_menu_that_fits_is_fine_at_the_biggest_text() -> void:
	UiKit.text_scale = GameSettings.TEXT_SCALES[-1]
	assert_array(Overflow.under(await _menu([{"id": "a", "text": "Settings", "value": "100 CR"}]))).is_empty()

func test_a_name_too_long_for_its_row_is_caught() -> void:
	assert_array(Overflow.under(await _menu([{"id": "a", "text": LONG}]))).has_size(1)

func test_a_name_that_runs_into_its_price_is_caught() -> void:
	var name_only := {"id": "a", "text": "Something about this long for sure"}
	assert_array(Overflow.under(await _menu([name_only]))).is_empty()
	assert_array(Overflow.under(await _menu([name_only.merged({"value": "1000 CR"})]))).has_size(1)

func test_words_off_the_edge_are_caught_unless_theyre_hidden() -> void:
	var label := _on_screen(UiKit.label(LONG)) as Label
	label.position = Vector2(900, 100)
	await get_tree().process_frame
	assert_array(Overflow.under(label)).has_size(1)
	label.visible = false
	assert_array(Overflow.under(label)).is_empty()

func test_too_many_buttons_are_caught() -> void:
	var bar := _on_screen(PromptBar.new()) as PromptBar
	bar.size = Vector2(1280, 40)
	bar.set_prompts([["A", "Hold to lift"]])
	assert_array(Overflow.under(bar)).is_empty()
	bar.set_prompts([["A", LONG], ["B", LONG]])
	assert_array(Overflow.under(bar)).has_size(1)

func test_every_finds_card_fits_at_the_biggest_text() -> void:
	UiKit.text_scale = GameSettings.TEXT_SCALES[-1]
	var stage := _on_screen(Control.new())
	var hud := NightHud.new()
	stage.add_child(hud)
	for record: Dictionary in SalvageThing.records() + Treasures.all():
		var thing := SalvageThing.new(record)
		hud.show_card(thing, {"name": thing.name, "worth": thing.worth, "fetched": thing.worth, "condition": 0.62})
		await get_tree().process_frame
		await get_tree().process_frame
		assert_array(Overflow.under(hud)).override_failure_message(thing.name).is_empty()
