extends GameSuite
# The whole story played through the real ward with pressed actions only, from the title to the epilogue, going to the
# title and continuing every other night. About a minute. tools/ward_campaign.gd prints the same run beat by beat.

func before_test() -> void:
	super()
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)

@warning_ignore("unused_parameter")  # gdUnit reads it, in game time
func test_the_story_can_be_played_to_the_end_with_the_pad(timeout := 7200000) -> void:
	Ward.cold_open = true
	var ward: Ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward.rng.seed = 1
	var player: WardPlayer = auto_free(WardPlayer.new())
	player.ward = ward
	player.brain = CampaignPlayer.new(1)
	add_child(player)
	await player.play(CampaignPlayer.MOST_NIGHTS)
	assert_array(player.problems).is_empty()
	assert_array(player.notes).is_empty()
	assert_bool(GameState.flag("operator")).is_true()
	assert_int(player.nights.size()).is_less(25)
	assert_int(player.catches).is_greater(0)
