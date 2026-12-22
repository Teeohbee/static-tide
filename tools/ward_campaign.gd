extends Node
# Plays part of the campaign through the real ward with WardPlayer, from the title. CampaignPlayer plays the nights
# before it by the rules, so a run can start anywhere (--skip=13 is just before the finale):
#   godot --headless --fixed-fps 60 --path . res://tools/ward_campaign.tscn -- [--skip=6] [--nights=3] [--seed=1]
# Exits with 1 if the player got stuck. It writes its own save, but run it with a throwaway HOME like the tests.

var skip := 0
var most_nights := CampaignPlayer.MOST_NIGHTS
var seed_value := 1

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--skip="):
			skip = int(arg.trim_prefix("--skip="))
		elif arg.begins_with("--nights="):
			most_nights = int(arg.trim_prefix("--nights="))
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
	_run.call_deferred()

func _run() -> void:
	Ward.settings_path = "user://ward_campaign_settings.cfg"
	GameState.save_file_path = "user://ward_campaign.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_file_path))
	GameState.reset()
	var brain := CampaignPlayer.new(seed_value)
	while brain.nights.size() < skip and not brain.finished() and brain.problems.is_empty():
		brain.play_a_day()
	if not brain.problems.is_empty() or brain.finished():
		print("FAILED before the ward: %s" % [brain.problems if not brain.problems.is_empty() else "the story was already over"])
		get_tree().quit(1)
		return
	var ward: Ward = load("res://world/ward.tscn").instantiate()
	add_child(ward)
	ward.rng.seed = seed_value
	var player := WardPlayer.new()
	player.ward = ward
	player.brain = brain
	player.said.connect(func(line: String) -> void: print(line))
	add_child(player)
	var began := Time.get_ticks_msec()
	await player.play(most_nights)
	for note in player.notes:
		print("note: " + note)
	for problem in player.problems:
		print("PROBLEM: " + problem)
	print("%s: %d nights, %d catches, %.1f min of play in %d s%s" % ["ok" if player.problems.is_empty() else "FAILED",
		player.nights.size(), player.catches, player.frames_played / 3600.0, (Time.get_ticks_msec() - began) / 1000.0,
		", to the epilogue" if brain.finished() else ""])
	await AudioSettle.silence_and_settle(get_tree())
	get_tree().quit(0 if player.problems.is_empty() else 1)
