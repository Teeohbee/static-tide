extends GameSuite
# The barge as home (plan K3, docs/spec.md "Home and upgrades"): the engine reaches new sites for the night, the
# winch reaches deeper records, the antenna brings in calls from further off, and every upgrade is drawn on the
# barge.

func record_ids(records: Array) -> Array:
	return records.map(func(record: Dictionary) -> String: return record.id)

# --- the engine reaches new sites ---

func test_the_rusty_outboard_holds_a_night_in_the_canals_but_not_at_the_floodgate_or_out_at_the_estuary() -> void:
	for site: String in ["canal", "market", "drain", "arcade"]:
		assert_bool(Upgrades.can_moor_at({}, site)).override_failure_message(site).is_true()
	assert_bool(Upgrades.can_moor_at({}, "floodgate")).is_false()
	assert_bool(Upgrades.can_moor_at({}, "estuary")).is_false()

func test_each_engine_tier_reaches_further() -> void:
	assert_bool(Upgrades.can_moor_at({"engine": 1}, "floodgate")).is_true()
	assert_bool(Upgrades.can_moor_at({"engine": 1}, "estuary")).is_false()
	assert_bool(Upgrades.can_moor_at({"engine": 2}, "estuary")).is_true()

func test_the_best_engine_reaches_every_site() -> void:
	var best := {"engine": Upgrades.max_level("engine")}
	for site: String in FishDb.SPOTS:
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
	for site: String in ["canal", "floodgate", "estuary"]:
		var pool := DiveSession.site_pool(site)
		assert_int(Upgrades.records_in_reach(pool, {}).size()).override_failure_message(site).is_less(pool.size())

func test_the_early_jobs_never_wait_on_the_winch() -> void:
	# Jobs 1-4 need no winch; job 5 is the first to send you to Hex for one (the plot outline's pacing)
	var early_records := []
	for job_id: String in ["job_1", "job_2", "job_3", "job_4"]:
		early_records.append_array(JobBook.load_job(job_id).records)
	for site: String in FishDb.SPOTS:
		for record: Dictionary in DiveSession.site_pool(site):
			if record.id in early_records:
				assert_int(int(record.get("depth", 1))).override_failure_message(record.id).is_equal(1)

func test_no_job_record_lies_deeper_than_the_geared_winch() -> void:
	# The deep-line winch is for salvage; no job asks for the most expensive winch
	for site: String in FishDb.SPOTS:
		for record: Dictionary in DiveSession.site_pool(site):
			if record.kind == "job":
				assert_int(int(record.get("depth", 1))).override_failure_message(record.id).is_less_equal(2)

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

# --- every upgrade is drawn on ---

# What the dressing draws for these levels, boiled down: its corners added up (so a part that moves or grows counts)
# and its lights
func drawn(levels: Dictionary) -> Array:
	var dressing: BargeDressing = auto_free(BargeDressing.new())
	dressing.rebuild(levels, [])
	var corners := Vector3.ZERO
	var lights := 0
	for node in dressing.find_children("*", "", true, false):
		if node is MeshInstance3D and node.mesh != null:
			for corner: Vector3 in node.mesh.get_faces():
				corners += node.transform * corner
		elif node is Light3D:
			lights += 1
	return [corners.snappedf(0.001), lights]

func test_every_barge_upgrade_and_decor_changes_how_the_barge_looks() -> void:
	var plain := drawn({})
	for entry: Dictionary in Upgrades.all():
		if entry.kind == "gear":
			continue  # The rod and reel are drawn on the rod itself
		var previous := plain
		for tier in range(1, Upgrades.max_level(entry.id) + 1):
			var now := drawn({entry.id: tier})
			assert_bool(now != previous).override_failure_message("%s tier %d looks the same" % [entry.id, tier]).is_true()
			previous = now

func test_the_tank_has_no_tip_jar_any_more() -> void:
	# The tip jar went with K1; the tank is for watching. Its description says so too.
	for tier: Dictionary in Upgrades.get_entry("tank").tiers:
		assert_str(tier.desc.to_lower()).not_contains("tip")

func test_after_the_ending_hex_says_the_seawall_needs_an_antenna_to_reach_you() -> void:
	GameState.talked_to["hex"] = true
	GameState.flags["ending_seen"] = true
	var lines := Story.hex_visit().lines.map(func(line: Dictionary) -> String: return line.text)
	assert_str(" ".join(lines)).contains("mast")
	GameState.upgrades["antenna"] = 1
	lines = Story.hex_visit().lines.map(func(line: Dictionary) -> String: return line.text)
	assert_str(" ".join(lines)).not_contains("mast")
