extends SceneTree
# Prints how often a sensible player lands each catch, and how long it takes, with and without steering.
#   godot --headless --path . -s res://tools/reel_balance.gd
const DT := 1.0 / 60.0

func _init() -> void:
	for fish in FishDb.all():
		var line := "%-18s" % fish.id
		for tier in [1, 2, 3]:
			for steer in [true, false]:
				var r := measure(fish, tier, steer)
				line += "  t%d %s %3d%% %4.1fs" % [tier, "S" if steer else "-", int(r.x * 100), r.y]
		print(line)
	quit()

func measure(fish: Dictionary, tier: int, steer_against: bool) -> Vector2:
	var landed := 0
	var time := 0.0
	for i in 60:
		var rng := RandomNumberGenerator.new()
		rng.seed = 500 + i
		var s := FishingSession.new(fish, tier, rng)
		s.power = 0.5
		s.cast()
		s.state = FishingSession.State.BITE
		s.update(DT, true, true, 0, 0)
		var reeling := true
		var guard := 0
		while not s.is_over() and guard < 60 * 120:
			if s.tension > 0.75: reeling = false
			elif s.tension < 0.35: reeling = true
			s.update(DT, false, false, 1.0 if reeling else 0.0, -float(s.fish_dir) if steer_against else 0.0)
			guard += 1
		if s.state == FishingSession.State.CAUGHT:
			landed += 1
			time += s.time_reeling
	return Vector2(landed / 60.0, time / max(landed, 1))
