extends GdUnitTestSuite
# What a played game's log can tell you afterwards

var _log: PlayLog

func before_test() -> void:
	_log = PlayLog.new()

func test_time_spent_the_same_way_runs_together() -> void:
	_log.spend("sail", 2.0)
	_log.spend("sail", 3.0)
	_log.spend("lift", 4.0)
	_log.spend("sail", 1.0)
	assert_float(_log.total("sail")).is_equal(6.0)
	assert_float(_log.longest("sail")).is_equal(5.0)
	assert_float(_log.total("nothing")).is_equal(0.0)

func test_a_note_carries_when_it_happened() -> void:
	_log.spend("sail", 90.0)
	_log.note("landed", {"name": "Fan"})
	assert_array(_log.all("landed")).is_equal([{"what": "landed", "at": 90.0, "night": 0, "name": "Fan"}])

func test_nights_are_timed_from_casting_off_to_the_next() -> void:
	_log.spend("home", 30.0)
	_log.begin_night()
	_log.spend("sail", 100.0)
	_log.spend("home", 20.0)
	_log.begin_night()
	_log.spend("sail", 50.0)
	assert_array(_log.night_lengths()).is_equal([120.0, 50.0])

func test_an_empty_stretch_ends_when_something_comes_into_view() -> void:
	_log.watch("empty", true, 10.0)
	_log.watch("empty", true, 5.0)
	_log.watch("empty", false, 1.0)
	_log.watch("empty", true, 4.0)
	assert_float(_log.longest_stretch("empty")).is_equal(15.0)

func test_quiet_nights_in_a_row_are_those_with_nothing_new() -> void:
	for has_news: bool in [true, false, false, true, false]:
		_log.begin_night()
		if has_news:
			_log.note("new", {})
	assert_int(_log.most_quiet_nights("new")).is_equal(2)
