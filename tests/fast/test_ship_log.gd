extends JobSuite
# The ship log's rules (ADR 0010): jobs, leads and records worked out from the save. It says where to look and
# what's missing, never a board's answer or a record that hasn't come up.


func _open(job_id: String) -> void:
	JobBook.open_job(GameState.jobs, job_id)


func _land(site: String, record_id: String, redacted: Array = []) -> void:
	if not GameState.dive_found.has(site):
		GameState.dive_found[site] = {}
	GameState.dive_found[site][record_id] = redacted


func _fill(job_id: String) -> void:
	var board := JobBook.board(GameState.jobs, job_id)
	for blank_index in board.blank_count():
		board.picked_words[blank_index] = board.blanks[blank_index].answer
	JobBook.keep_board(GameState.jobs, job_id, board)


func _sites(leads: Array[Dictionary]) -> Array:
	return leads.map(func(lead: Dictionary) -> String: return lead.site)


func _upgrade_everything() -> void:
	for entry: Dictionary in Upgrades.all():
		GameState.upgrades[entry.id] = Upgrades.max_level(entry.id)


func test_a_new_game_has_an_empty_log() -> void:
	assert_array(ShipLog.jobs()).is_empty()
	assert_array(ShipLog.records()).is_empty()


func test_open_jobs_come_before_told_ones() -> void:
	mark_told(["job_1", "job_2"])
	_open("job_3")
	_open("job_4")
	assert_array(ShipLog.jobs().map(func(job: Dictionary) -> String: return job.id)).is_equal(["job_3", "job_4", "job_1", "job_2"])


func test_a_job_says_who_asked_and_what() -> void:
	_open("job_2")
	assert_str(ShipLog.jobs()[0].client).is_equal("Sefa")
	assert_str(ShipLog.jobs()[0].asks).is_not_empty()


func test_every_client_has_a_name_and_every_job_an_ask_and_an_after() -> void:
	for job_id in JobBook.job_ids():
		var job := JobBook.load_job(job_id)
		assert_bool(ShipLog.CLIENT_NAMES.has(job.client)).override_failure_message(job_id).is_true()
		assert_str(job.get("asks", "")).override_failure_message(job_id).is_not_empty()
		assert_str(job.get("after", "")).override_failure_message(job_id).is_not_empty()


func test_missing_counts_the_empty_blanks_by_kind() -> void:
	_open("job_1")
	assert_str(ShipLog.missing("job_1")).is_equal("Still blank: 2 names, 1 place, 2 statuses.")
	GameState.jobs.job_1.picks = ["MEI"]
	assert_str(ShipLog.missing("job_1")).is_equal("Still blank: 1 name, 1 place, 2 statuses.")


func test_a_full_board_and_a_solved_one_say_what_to_do() -> void:
	_open("job_1")
	_fill("job_1")
	assert_str(ShipLog.missing("job_1")).contains("Check the board")
	GameState.jobs.job_1.state = JobBook.SOLVED
	assert_str(ShipLog.missing("job_1")).contains("tell it")


func test_leads_are_the_waters_still_holding_something() -> void:
	_open("job_1")
	_land("canal", "job1_letter")
	assert_array(_sites(ShipLog.leads("job_1"))).is_equal(["market", "drain"])
	_land("drain", "job1_filter_log")
	assert_array(_sites(ShipLog.leads("job_1"))).is_equal(["market"])
	_land("market", "job1_ticket")
	_land("market", "job1_depot_log")
	assert_array(ShipLog.leads("job_1")).is_empty()


func test_a_messy_record_is_worth_hauling_again() -> void:
	_open("job_1")
	_land("drain", "job1_letter")
	_land("drain", "job1_filter_log", ["HELD"])
	var at_the_drain: Dictionary = ShipLog.leads("job_1").filter(func(lead: Dictionary) -> bool: return lead.site == "drain")[0]
	assert_str(at_the_drain.text).is_equal(ShipLog.CAME_UP_MESSY)


func test_a_water_the_motor_cant_hold_names_the_engine_and_comes_last() -> void:
	_open("job_3")
	var leads := ShipLog.leads("job_3")
	assert_array(_sites(leads)).is_equal(["canal", "floodgate"])
	assert_str(leads[1].text).contains("Rebuilt outboard")
	assert_bool(leads[1].reachable).is_false()


func test_a_deep_record_asks_for_a_winch_only_once_that_water_has_been_dived() -> void:
	_open("job_5")
	GameState.upgrades["engine"] = 1
	var at_the_drain := func() -> Dictionary:
		return ShipLog.leads("job_5").filter(func(lead: Dictionary) -> bool: return lead.site == "drain")[0]
	assert_str(at_the_drain.call().text).is_equal(ShipLog.STILL_THERE)
	_land("drain", "drain_dead_block")
	assert_str(at_the_drain.call().text).contains("Geared winch")
	assert_bool(at_the_drain.call().reachable).is_false()
	GameState.upgrades["winch"] = 1
	assert_str(at_the_drain.call().text).is_equal(ShipLog.STILL_THERE)


func test_only_a_told_job_says_how_it_turned_out() -> void:
	_open("job_2")
	assert_dict(ShipLog.outcome("job_2")).is_empty()
	JobBook.close_job(GameState.jobs, "job_2")
	assert_str(ShipLog.outcome("job_2").after).contains("Sefa")


func test_an_open_job_never_gives_away_an_answer() -> void:
	for equipped: bool in [false, true]:
		if equipped:
			_upgrade_everything()
		for job_id in JobBook.job_ids():
			GameState.jobs = {}
			_open(job_id)
			var said: Array[String] = [ShipLog.missing(job_id), ShipLog.jobs()[0].asks, ShipLog.lead().get("text", "")]
			for lead in ShipLog.leads(job_id):
				said.append(lead.text)
			for blank in JobBook.board(GameState.jobs, job_id).blanks:
				assert_str(" ".join(said).to_upper()).override_failure_message("%s gives away %s" % [job_id, blank.answer]) \
					.not_contains(blank.answer)


func test_records_read_as_they_landed_with_redacted_words_still_out() -> void:
	_land("drain", "job1_filter_log", ["HELD"])
	var entry := ShipLog.records()[0]
	assert_str(entry.title).is_equal("Mail filter log")
	assert_int(entry.redacted).is_equal(1)
	assert_str("\n".join(entry.lines)).contains(TraceApp.REDACTED).not_contains("HELD")


func test_a_scrambled_record_is_worth_another_haul_until_its_job_is_told() -> void:
	_open("job_1")
	_land("drain", "job1_filter_log", ["HELD"])
	assert_bool(ShipLog.records()[0].haul_again).is_true()
	mark_told(["job_1"])
	assert_bool(ShipLog.records()[0].haul_again).is_false()


func test_records_go_by_job_and_then_by_water() -> void:
	_land("market", "market_lost_notice")
	_land("canal", "canal_noodle_board")
	_land("market", "job1_ticket")
	_land("canal", "job1_letter")
	assert_array(ShipLog.records().map(func(entry: Dictionary) -> String: return entry.id)).is_equal(
		["job1_letter", "job1_ticket", "canal_noodle_board", "market_lost_notice"])
	assert_str(ShipLog.records()[0].group).is_equal("The unaddressed letter")
	assert_str(ShipLog.records()[0].site).is_equal("canal")
	assert_str(ShipLog.records()[3].group).is_equal(FishDb.SPOT_NAMES.market)


func test_the_log_never_names_a_record_that_hasnt_come_up() -> void:
	dive_a_night("drain")
	mark_told(["job_1"])
	_open("job_2")
	var landed: Array = GameState.dive_found.drain.keys()
	assert_array(ShipLog.records().map(func(entry: Dictionary) -> String: return entry.id)).contains_exactly_in_any_order(landed)
	var said := str(ShipLog.jobs()) + str(ShipLog.leads("job_2")) + ShipLog.missing("job_2") + str(ShipLog.lead())
	for site: String in FishDb.SPOTS:
		for data: Dictionary in DiveSession.site_pool(site):
			if not data.id in landed:
				assert_str(said).override_failure_message(data.id).not_contains(data.title)


func test_a_record_no_longer_in_the_game_is_left_out() -> void:
	_land("drain", "a_record_from_an_older_build")
	assert_array(ShipLog.records()).is_empty()


func test_reading_the_log_changes_nothing() -> void:
	dive_a_night("market")
	var saved := JSON.stringify(GameState.to_dict())
	ShipLog.jobs()
	ShipLog.records()
	ShipLog.lead()
	assert_str(JSON.stringify(GameState.to_dict())).is_equal(saved)


func test_the_lead_follows_the_whole_story() -> void:
	assert_str(ShipLog.lead().text).contains("dusk")
	GameState.start_night("canal")
	assert_str(ShipLog.lead().text).contains("terminal")
	GameState.night_site = ""
	_open("job_1")
	_land("canal", "job1_letter")
	assert_str(ShipLog.lead().text).is_equal("Market Dock, Storm Drain")
	mark_told(["job_1"])
	assert_str(ShipLog.lead().title).is_equal("Yuki's letter")
	assert_str(ShipLog.lead().text).contains(WardPlaces.DOCKS.jetty.name)
	GameState.set_flag(Story.YUKI_READ_THE_LETTER)
	assert_str(ShipLog.lead().title).is_equal("The relay")
	mark_told(["job_2", "job_3", "job_4", "job_5", "job_6"])
	assert_str(ShipLog.lead().title).is_equal(Story.HEX)
	mark_told(["job_7"])
	assert_str(ShipLog.lead().title).is_equal(Story.RUI)
	GameState.set_flag("koi_released")
	assert_str(ShipLog.lead().text).contains("after dark")
	GameState.caught["ghost_koi"] = {"count": 1, "best": 2.0}
	assert_str(ShipLog.lead().title).is_equal(Story.RUI)
	GameState.set_flag("ending_seen")
	assert_str(ShipLog.lead().text).contains("relay mast")
	GameState.upgrades["antenna"] = 1
	assert_str(ShipLog.lead().title).is_equal("The relay")
	mark_told(["job_8"])
	assert_dict(ShipLog.lead()).is_empty()


func test_a_job_that_can_be_worked_tonight_leads_over_one_waiting_on_gear() -> void:
	mark_told(["job_1", "job_2"])
	GameState.set_flag(Story.YUKI_READ_THE_LETTER)
	_open("job_3")
	_land("canal", "job3_buoy_card")
	assert_str(ShipLog.lead().text).is_equal("Needs: Rebuilt outboard")
	_open("job_4")
	assert_str(ShipLog.lead().title).is_equal("Flowers for the shrine")


func test_the_lead_sends_you_to_the_board_once_everything_is_up() -> void:
	_open("job_1")
	for record_id: String in JobBook.load_job("job_1").records:
		_land(ShipLog.record(record_id).site, record_id)
	assert_str(ShipLog.lead().text).is_equal("Look at the board")
