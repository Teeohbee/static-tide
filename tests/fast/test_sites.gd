extends GdUnitTestSuite
# Each dive site has its own records and mood (plan N3): every record reads as something, in the voice of the
# place it went down with, and the Signal trace sets the scene before the night's first haul.

func test_every_record_at_every_site_has_text_to_read() -> void:
	for site: String in FishDb.SPOTS:
		for record: Dictionary in DiveSession.site_pool(site):
			var text: Array = record.get("text", [])
			assert_bool(text.any(func(line: String) -> bool: return line.strip_edges() != "")).override_failure_message(
				"%s at %s has nothing to read" % [record.id, site]).is_true()

func test_every_underlined_word_is_in_its_records_text() -> void:
	for site: String in FishDb.SPOTS:
		for record: Dictionary in DiveSession.site_pool(site):
			var all_text := "\n".join(record.get("text", []))
			for word: String in record.words:
				assert_bool(all_text.contains(word)).override_failure_message(
					"%s's word %s isn't in its text" % [record.id, word]).is_true()

func test_no_two_records_read_the_same() -> void:
	var seen := {}
	for site: String in FishDb.SPOTS:
		for record: Dictionary in DiveSession.site_pool(site):
			var all_text := "\n".join(record.get("text", []))
			assert_bool(seen.has(all_text)).override_failure_message(
				"%s reads the same as %s" % [record.id, seen.get(all_text, "")]).is_false()
			seen[all_text] = record.id

func test_every_site_has_a_mood_of_its_own() -> void:
	var moods := {}
	for site: String in FishDb.SPOTS:
		var mood := DiveSession.site_mood(site)
		assert_str(mood).override_failure_message(site).is_not_empty()
		assert_bool(moods.has(mood)).override_failure_message(site).is_false()
		moods[mood] = true

func test_the_trace_sets_the_scene_before_the_first_haul_only() -> void:
	var pool := DiveSession.site_pool("canal")
	var view: TraceView = auto_free(TraceView.new())
	view.app = TraceApp.new(DiveSession.new("canal", pool, {}, 2, "normal", HaulSim.ParkMiller.new(7)))
	assert_array(view.status_lines()).contains([DiveSession.site_mood("canal")])
	view.app.dive.begin_haul()
	view.app.dive.haul.outcome = HaulSim.CLEAN
	view.app.dive.haul.phase = HaulSim.DONE
	view.app.dive.finish_haul()
	assert_array(view.status_lines()).not_contains([DiveSession.site_mood("canal")])
