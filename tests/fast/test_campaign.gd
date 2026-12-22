extends GameSuite
# The whole story played from the first dusk to the epilogue by CampaignPlayer, which goes where the ship log points.
# tools/campaign_balance.gd prints the same players over more seeds.

const SITES := ["canal", "market", "drain", "arcade"]

func before_test() -> void:
	super()
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)

func _play_to_the_end(player: CampaignPlayer) -> void:
	player.play()
	assert_array(player.problems).is_empty()
	assert_bool(player.finished()).is_true()

func test_the_story_finishes_from_any_first_water_with_no_two_nights_wasted_in_a_row() -> void:
	for i in SITES.size():
		GameState.reset()
		var player := CampaignPlayer.new(100 + i)
		player.first_site = SITES[i]
		_play_to_the_end(player)
		assert_int(player.longest_standstill()).override_failure_message(SITES[i]).is_less(2)
		assert_int(player.day_of("told job_7")).override_failure_message(SITES[i]).is_between(10, 17)

func test_the_story_finishes_with_messy_hauls_and_a_loose_purse() -> void:
	for seed_value in 4:
		GameState.reset()
		var player := CampaignPlayer.new(200 + seed_value)
		player.hands = CampaignPlayer.Hands.SLOPPY
		player.purse = CampaignPlayer.Purse.SPENDS
		_play_to_the_end(player)
		assert_float(player.clean_share()).is_less(0.75)  # Or it isn't testing messy hauls

func test_the_story_finishes_without_ever_fishing_by_day() -> void:
	var player := CampaignPlayer.new(300)
	player.fish_a_day = 0
	_play_to_the_end(player)

func test_quitting_after_every_save_and_in_the_middle_of_every_night_loses_nothing() -> void:
	for seed_value in 2:
		GameState.reset()
		var player := CampaignPlayer.new(400 + seed_value)
		player.hands = CampaignPlayer.Hands.SLOPPY
		player.quits = CampaignPlayer.Quits.OFTEN
		_play_to_the_end(player)

func test_a_save_from_before_the_later_keys_still_reaches_the_end() -> void:
	var player := CampaignPlayer.new(500)
	player.quits = CampaignPlayer.Quits.OFTEN
	player.from_an_older_save = true
	_play_to_the_end(player)

func test_a_save_that_spent_its_first_nights_without_finding_the_letter_still_reaches_the_end() -> void:
	GameState.day = 4
	GameState.dives_done = 3
	GameState.dive_found = {"canal": {"canal_ferry_log": [], "canal_noodle_board": [], "canal_dead_block": []}}
	GameState.save()
	GameState.load_from_disk()
	_play_to_the_end(CampaignPlayer.new(600))
