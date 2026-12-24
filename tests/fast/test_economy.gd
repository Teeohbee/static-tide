extends GdUnitTestSuite
# The economy's shape (plan K4, D12): money buys home, access and upgrades, and jobs are the main income. Played on
# EconomyModel, a light player's run through the story: a few fish a day, one salvage a night, every job told.

func test_jobs_pay_more_than_a_light_players_fishing_over_the_story() -> void:
	var run := EconomyModel.story_run()
	assert_int(run.job_pay).override_failure_message("jobs %d, fish %d" % [run.job_pay, run.fish]).is_greater_equal(run.fish)

func test_each_access_upgrade_is_affordable_when_its_job_comes_up() -> void:
	var run := EconomyModel.story_run()
	for gate: Dictionary in run.gates:
		assert_int(gate.cash_before).override_failure_message(
			"%s for %s costs %d with %d in hand" % [gate.upgrade, gate.job, gate.cost, gate.cash_before]).is_greater_equal(gate.cost)

func test_the_story_needs_the_access_upgrades_the_spec_names() -> void:
	var gate_names: Array = EconomyModel.story_run().gates.map(func(gate: Dictionary) -> String: return gate.upgrade)
	assert_array(gate_names).contains_exactly(["Rebuilt outboard", "Geared winch", "Twin ion drives", "Relay mast"])

func test_a_player_cant_buy_everything_so_spending_is_a_choice() -> void:
	var run := EconomyModel.story_run()
	assert_int(run.earned).is_less(EconomyModel.everything_costs())

func test_the_run_earns_no_more_salvage_than_the_sites_hold() -> void:
	var held := 0
	for site: String in FishDb.SPOTS:
		for record: Dictionary in DiveSession.site_pool(site):
			if record.kind == "salvage":
				held += int(record.credits)
	assert_int(EconomyModel.story_run().salvage).is_between(1, held)

func test_a_salvage_record_pays_once() -> void:
	var landed := {}
	assert_int(EconomyModel.land_salvage("market", {}, landed)).is_equal(40)
	assert_int(EconomyModel.land_salvage("market", {}, landed)).is_equal(0)

func test_deep_salvage_waits_for_a_better_winch() -> void:
	var landed := {"canal_ferry_log": true}
	assert_int(EconomyModel.land_salvage("canal", {}, landed)).is_equal(0)
	assert_int(EconomyModel.land_salvage("canal", {"winch": 1}, landed)).is_equal(90)

func test_a_job_pays_more_than_a_day_of_fishing() -> void:
	for job_id in JobBook.job_ids():
		var sites := EconomyModel.job_sites(job_id)
		var a_day := EconomyModel.LIGHT_DAY_CATCH * EconomyModel.day_catch_price(sites)
		assert_float(float(JobBook.load_job(job_id).pay)).override_failure_message(job_id).is_greater(a_day)

func test_a_full_hold_pays_more_than_a_day_of_fishing_and_less_than_any_job() -> void:
	var hold := EconomyModel.full_hold_pay()
	for job_id in JobBook.job_ids():
		var a_day := EconomyModel.LIGHT_DAY_CATCH * EconomyModel.day_catch_price(EconomyModel.job_sites(job_id))
		assert_float(hold).override_failure_message(job_id).is_between(a_day, float(JobBook.load_job(job_id).pay))

func test_even_the_dearest_hold_brought_up_whole_pays_less_than_any_job() -> void:
	var worths: Array = SalvageThing.records().map(func(record: Dictionary) -> int: return int(record.worth))
	worths.sort()
	var dearest: int = worths.slice(-HaulNight.HOLD).reduce(func(sum: int, worth: int) -> int: return sum + worth, 0)
	for job_id in JobBook.job_ids():
		assert_int(dearest).override_failure_message(job_id).is_less(int(JobBook.load_job(job_id).pay))

func test_the_best_engine_takes_more_than_five_full_holds() -> void:
	var dearest := 0
	for tier: Dictionary in Upgrades.get_entry("engine").tiers:
		dearest = maxi(dearest, int(tier.cost))
	assert_float(dearest / EconomyModel.full_hold_pay()).is_greater(5.0)
