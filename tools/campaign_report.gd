class_name CampaignReport
extends RefCounted
# The players campaign_balance.gd compares, and how it prints them. Apart from the tool so it compiles once the
# autoloads are up.

const PLAYERS := {
	"steady, saves": [CampaignPlayer.Hands.STEADY, CampaignPlayer.Purse.SAVES, 5],
	"steady, spends": [CampaignPlayer.Hands.STEADY, CampaignPlayer.Purse.SPENDS, 5],
	"steady, never fishes": [CampaignPlayer.Hands.STEADY, CampaignPlayer.Purse.SAVES, 0],
	"sloppy, saves": [CampaignPlayer.Hands.SLOPPY, CampaignPlayer.Purse.SAVES, 5],
	"sloppy, spends": [CampaignPlayer.Hands.SLOPPY, CampaignPlayer.Purse.SPENDS, 5],
	"sloppy, spends, fishes 2": [CampaignPlayer.Hands.SLOPPY, CampaignPlayer.Purse.SPENDS, 2],
}

const FIRST_SITES := ["canal", "market", "drain", "arcade"]  # What the rusty outboard can hold

static func play(player_name: String, seed_value: int) -> CampaignPlayer:
	GameState.reset()
	var player := CampaignPlayer.new(seed_value)
	player.hands = PLAYERS[player_name][0]
	player.purse = PLAYERS[player_name][1]
	player.fish_a_day = PLAYERS[player_name][2]
	player.first_site = FIRST_SITES[seed_value % FIRST_SITES.size()]
	player.play()
	return player

static func print_all(args: PackedStringArray) -> void:
	var runs := 10
	var first := 1
	for arg in args:
		if arg.begins_with("--runs="):
			runs = int(arg.trim_prefix("--runs="))
		elif arg.begins_with("--first="):
			first = int(arg.trim_prefix("--first="))
	GameState.save_file_path = "user://campaign_balance.json"
	print("%-25s %6s %7s %7s %7s %7s %7s %7s %6s" % ["player", "clean", "job 7", "end", "worst", "idle", "in row", "short", "stuck"])
	for player_name: String in PLAYERS:
		var totals := {"clean": 0.0, "job_7": 0.0, "end": 0.0, "worst": 0, "idle": 0.0, "row": 0, "short": 0.0, "stuck": 0}
		for run in runs:
			var player := play(player_name, first + run)
			totals.clean += player.clean_share()
			totals.job_7 += player.day_of("told job_7")
			totals.end += player.nights.size()
			totals.worst = maxi(totals.worst, player.nights.size())
			totals.idle += player.idle_nights()
			totals.row = maxi(totals.row, player.longest_standstill())
			totals.short += _days_short(player)
			totals.stuck += int(not player.finished())
			if "--detail" in args and run == 0:
				_print_detail(player)
			for problem in player.problems:
				print("  seed %d: %s" % [first + run, problem])
		print("%-25s %5.0f%% %7.1f %7.1f %7d %7.1f %7d %7.1f %6d" % [player_name, totals.clean / runs * 100.0,
			totals.job_7 / runs, totals.end / runs, totals.worst, totals.idle / runs, totals.row, totals.short / runs, totals.stuck])

static func _days_short(player: CampaignPlayer) -> int:
	var days := {}
	for shortfall in player.short_of:
		days[shortfall.day] = true
	return days.size()

static func _print_detail(player: CampaignPlayer) -> void:
	for night in player.nights:
		var beats := player.beats.filter(func(beat: Dictionary) -> bool: return beat.day == night.day).map(
			func(beat: Dictionary) -> String: return beat.what)
		print("  day %2d  %-9s %s %5d CR  %s" % [night.day, night.site if night.site != "" else "slept", "      " if night.moved else "(idle)",
			night.credits, ", ".join(beats)])
