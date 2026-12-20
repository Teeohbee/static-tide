extends SceneTree
# Prints how often each kind of player lands each fish on each reel, and how long it takes (ReelPlayer's careless,
# sensible and skilled), then the look and feel plan's D3 targets against the totals.
#   godot --headless --path . -s res://tools/reel_balance.gd [-- --fights=200 --tiers=1,2,3]

var fights := 100
var tiers: Array[int] = [1, 2, 3]

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fights="):
			fights = int(arg.trim_prefix("--fights="))
		elif arg.begins_with("--tiers="):
			tiers.clear()
			for tier in arg.trim_prefix("--tiers=").split(","):
				tiers.append(int(tier))
	var profiles := [ReelPlayer.Profile.CARELESS, ReelPlayer.Profile.SENSIBLE, ReelPlayer.Profile.SKILLED]
	var header := "%-18s %-7s" % ["fish", "pattern"]
	for tier in tiers:
		for profile: ReelPlayer.Profile in profiles:
			header += "  t%d %-8s" % [tier, ReelPlayer.NAMES[profile]]
	print(header)
	var totals := {}  # "heavy|tier|profile" -> [landed share sum, count]
	for fish: Dictionary in FishDb.all():
		var fight := FishDb.fight(fish)
		var line := "%-18s %-7s" % [fish.id, fight.get("pattern", "-")]
		for tier in tiers:
			for profile: ReelPlayer.Profile in profiles:
				var rate := ReelPlayer.land_rate(fish, tier, profile, fights)
				line += "  %3d%% %4.1fs " % [int(rate.x * 100), rate.y]
				var key := "%s|%d|%d" % [fish.get("heavy", false), tier, profile]
				var sum: Array = totals.get(key, [0.0, 0])
				totals[key] = [sum[0] + rate.x, sum[1] + 1]
		print(line)
	print("")
	print("D3 targets (mean landing rate across the kind):")
	_target(totals, false, 1, ReelPlayer.Profile.CARELESS, "careless, ordinary fish, tier 1", "70-85%")
	_target(totals, false, 1, ReelPlayer.Profile.SKILLED, "skilled, ordinary fish, tier 1", ">= 95%")
	_target(totals, true, 1, ReelPlayer.Profile.SKILLED, "skilled, heavy fish, tier 1", "15-25%")
	_target(totals, true, 2, ReelPlayer.Profile.SKILLED, "skilled, heavy fish, tier 2", ">= 80%")
	quit()

func _target(totals: Dictionary, heavy: bool, tier: int, profile: int, label: String, want: String) -> void:
	var sum: Array = totals.get("%s|%d|%d" % [heavy, tier, profile], [0.0, 0])
	if sum[1] == 0:
		return
	print("  %-36s %3d%%   (want %s)" % [label, int(sum[0] / sum[1] * 100), want])
