extends GameSuite
# The barge as home (plan K3, docs/spec.md "Home and upgrades"): the engine reaches new sites for the night, the
# winch reaches deeper records, and the antenna brings in calls from further off.

func record_ids(records: Array) -> Array:
	return records.map(func(record: Dictionary) -> String: return record.id)

# --- the engine reaches new sites ---

func test_the_rusty_outboard_holds_a_night_in_the_canals_but_not_at_the_floodgate_or_out_at_the_estuary() -> void:
	for site in ["canal", "market", "drain", "arcade"]:
		assert_bool(Upgrades.can_moor_at({}, site)).override_failure_message(site).is_true()
	assert_bool(Upgrades.can_moor_at({}, "floodgate")).is_false()
	assert_bool(Upgrades.can_moor_at({}, "estuary")).is_false()

func test_each_engine_tier_reaches_further() -> void:
	assert_bool(Upgrades.can_moor_at({"engine": 1}, "floodgate")).is_true()
	assert_bool(Upgrades.can_moor_at({"engine": 1}, "estuary")).is_false()
	assert_bool(Upgrades.can_moor_at({"engine": 2}, "estuary")).is_true()

func test_the_best_engine_reaches_every_site() -> void:
	var best := {"engine": Upgrades.max_level("engine")}
	for site in FishDb.SPOTS:
		assert_bool(Upgrades.can_moor_at(best, site)).override_failure_message(site).is_true()

func test_a_site_out_of_reach_names_the_engine_it_needs() -> void:
	assert_str(Upgrades.engine_needed_for("floodgate")).is_equal("Rebuilt outboard")
	assert_str(Upgrades.engine_needed_for("estuary")).is_equal("Twin ion drives")
	assert_str(Upgrades.engine_needed_for("canal")).is_empty()

# --- the winch reaches deeper records ---

func test_the_hand_winch_only_reaches_shallow_records() -> void:
	var pool := [{"id": "shallow"}, {"id": "deep", "depth": 2}, {"id": "deepest", "depth": 3}]
	assert_array(record_ids(Upgrades.records_in_reach(pool, {}))).contains_exactly(["shallow"])
	assert_array(record_ids(Upgrades.records_in_reach(pool, {"winch": 1}))).contains_exactly(["shallow", "deep"])
	assert_array(record_ids(Upgrades.records_in_reach(pool, {"winch": 2}))).contains_exactly(["shallow", "deep", "deepest"])

func test_every_site_has_something_only_a_better_winch_brings_up() -> void:
	for site in ["canal", "floodgate", "estuary"]:
		var pool := DiveSession.site_pool(site)
		assert_int(Upgrades.records_in_reach(pool, {}).size()).override_failure_message(site).is_less(pool.size())

func test_no_job_record_is_out_of_the_hand_winchs_reach() -> void:
	# Jobs are the story: none waits on the winch yet. Phase 8 may place deep job records on purpose.
	for site in FishDb.SPOTS:
		for record in DiveSession.site_pool(site):
			if record.kind == "job":
				assert_int(int(record.get("depth", 1))).override_failure_message(record.id).is_equal(1)

func test_a_night_dive_only_hauls_what_the_winch_reaches() -> void:
	GameState.start_night("estuary")
	assert_array(record_ids(GameState.night_dive.pool)).not_contains(["estuary_beacon_core"])
	GameState.upgrades["winch"] = 2
	GameState.start_night("estuary")
	assert_array(record_ids(GameState.night_dive.pool)).contains(["estuary_beacon_core"])

# --- the antenna brings calls from further off ---

func test_the_seawall_cant_reach_the_barge_without_an_antenna() -> void:
	var director := RelayDirector.new(GameRelayState.new(), RelayScripts.all_scripts())
	GameState.relay_played.append("marta_hello")
	GameState.flags["ending_seen"] = true
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	GameState.upgrades["antenna"] = 1
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).get("contact", "")).is_equal("tidewarden")

func test_hex_sells_the_engine_winch_and_antenna() -> void:
	var ids := Upgrades.offers({}, "hex", 0).map(func(row: Dictionary) -> String: return row.id)
	assert_array(ids).contains(["buy:engine", "buy:winch", "buy:antenna"])
