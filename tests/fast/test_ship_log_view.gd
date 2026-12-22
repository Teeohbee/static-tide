extends JobSuite
# The ship log as drawn: its pages, its lists and that every entry fits the page at every text size.

var view: ShipLogView


func before_test() -> void:
	super.before_test()
	view = auto_free(ShipLogView.new())
	add_child(view)


func _land_everything(redacted := false) -> void:
	for site: String in FishDb.SPOTS:
		GameState.dive_found[site] = {}
		for data: Dictionary in DiveSession.site_pool(site):
			GameState.dive_found[site][data.id] = data.words.duplicate() if redacted else []


func _assert_every_entry_fits(page: LogPage) -> void:
	var area := LogPage.DETAIL_SIZE - LogPage.DETAIL_MARGIN * 2.0
	for size_index in GameSettings.TEXT_SCALES.size():
		UiKit.text_scale = GameSettings.TEXT_SCALES[size_index]
		for i in page.entries.size():
			page.selected = i
			var blocks := page.detail_blocks()
			var height := LogPage.blocks_height(blocks, area.x, LogPage.type_scale_to_fit(blocks, area))
			assert_float(height).override_failure_message("%s at %s" % [page.entries[i].title, GameSettings.TEXT_SIZE_NAMES[size_index]]) \
				.is_less_equal(area.y)


func test_the_pages_turn_and_wrap() -> void:
	view.open()
	assert_str(view.page.tab_title()).is_equal("JOBS")
	view.turn(1)
	assert_str(view.page.tab_title()).is_equal("RECORDS")
	view.turn(1)
	assert_str(view.page.tab_title()).is_equal("FISH")
	view.turn(1)
	assert_str(view.page.tab_title()).is_equal("JOBS")
	assert_array(view.pages.filter(func(page: LogPage) -> bool: return page.visible)).has_size(1)


func test_it_opens_where_it_was_left() -> void:
	_land_everything()
	view.show_page(RecordsPage)
	view.move(3)
	view.visible = false
	view.open()
	assert_str(view.page.tab_title()).is_equal("RECORDS")
	assert_int(view.page.selected).is_equal(3)


func test_empty_pages_say_so_and_dont_mind_being_browsed() -> void:
	view.open()
	view.move(1)
	assert_str(view.page.empty_text()).is_not_empty()
	assert_str(view.progress_label.text).is_equal("0 OPEN   0 TOLD")
	view.turn(1)
	view.move(-1)
	assert_int(view.page.selected).is_equal(0)


func test_a_new_game_drops_a_selection_the_old_one_left() -> void:
	_land_everything()
	view.show_page(RecordsPage)
	view.move(-1)
	GameState.reset()
	view.open()
	assert_int(view.page.selected).is_equal(0)


func test_each_group_has_one_heading_and_the_selection_is_always_in_view() -> void:
	_land_everything()
	view.show_page(RecordsPage)
	var rows := view.page.list_rows()
	var headings := rows.filter(func(row: Dictionary) -> bool: return row.has("heading")).map(func(row: Dictionary) -> String: return row.heading)
	assert_int(headings.size()).is_equal(JobBook.job_ids().size() + FishDb.SPOTS.size())
	for row_index in rows.size():
		var first := LogPage.first_row(row_index, rows.size())
		assert_bool(row_index >= first and row_index < first + LogPage.LIST_ROWS).is_true()


func test_every_record_fits_the_page_whole_or_scrambled() -> void:
	for redacted: bool in [false, true]:
		_land_everything(redacted)
		view.show_page(RecordsPage)
		_assert_every_entry_fits(view.page)


func test_every_job_fits_the_page_open_stuck_or_told() -> void:
	for job_id in JobBook.job_ids():
		JobBook.open_job(GameState.jobs, job_id)
	view.open()
	_assert_every_entry_fits(view.page)
	mark_told(JobBook.job_ids())
	view.open()
	_assert_every_entry_fits(view.page)


func test_a_scrambled_record_is_marked_in_the_list() -> void:
	GameState.dive_found = {"drain": {"job1_filter_log": ["HELD"], "drain_crew_chat": []}}
	view.show_page(RecordsPage)
	assert_array(view.page.entries.map(func(entry: Dictionary) -> String: return entry.mark)).is_equal([RecordsPage.SCRAMBLED_MARK, ""])
