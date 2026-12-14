class_name ReelPlayer
extends RefCounted
# Simulated players for the reel, so tests and tools/reel_balance.gd can check how hard each fish is to land
# (the targets are the look and feel plan's D3). Each decides whether to reel only every so often, as a person
# reacts, not every frame.
#   CARELESS  reels until the tension is past 0.9, picks it up again under 0.5, slowly, and never steers
#   SENSIBLE  reels until the tension climbs past 0.75, waits for it to fall under 0.35, and steers against a run
#             once it has started
#   SKILLED   steers on the tell, eases off through a run's burst, and reels hard while the fish is tired

enum Profile { CARELESS, SENSIBLE, SKILLED }

const DT := 1.0 / 60.0
const CARELESS_RESUME := 0.5  # A careless player, having let go, picks the reel up again once the tension's back under this
const MAX_SECONDS := 180.0
const REACTION_SECONDS := {Profile.CARELESS: 0.35, Profile.SENSIBLE: 0.2, Profile.SKILLED: 0.12}
const NAMES := {Profile.CARELESS: "careless", Profile.SENSIBLE: "sensible", Profile.SKILLED: "skilled"}

# One fight, hooked at once, played to the end
static func fight(fish: Dictionary, reel_tier: int, seed_value: int, profile: Profile, easy := false) -> FishingSession:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var session := FishingSession.new(fish, reel_tier, rng)
	session.easy = easy
	session.power = 0.5
	session.cast()
	session.state = FishingSession.State.BITE
	session.update(DT, true, true, 0.0, 0.0)
	play(session, profile)
	return session

static func play(session: FishingSession, profile: Profile) -> void:
	var reeling := true
	var since_decided := INF
	var frames := 0
	while not session.is_over() and frames < MAX_SECONDS / DT:
		since_decided += DT
		if since_decided >= REACTION_SECONDS[profile]:
			since_decided = 0.0
			reeling = _wants_to_reel(session, profile, reeling)
		session.update(DT, false, false, 1.0 if reeling else 0.0, _steer(session, profile))
		frames += 1

static func _wants_to_reel(session: FishingSession, profile: Profile, reeling: bool) -> bool:
	match profile:
		Profile.CARELESS:
			if session.tension > 0.9:
				return false
			return reeling or session.tension < CARELESS_RESUME
		Profile.SKILLED:
			if session.is_tired():
				return session.tension < 0.9
			if session.in_burst():
				return false
			if session.tension > 0.7:
				return false
			if session.tension < 0.4:
				return true
			return reeling
	if session.tension > 0.75:
		return false
	if session.tension < 0.35:
		return true
	return reeling

static func _steer(session: FishingSession, profile: Profile) -> float:
	match profile:
		Profile.CARELESS:
			return 0.0
		Profile.SKILLED:
			return -float(session.fish_dir)  # The tell sets fish_dir before the run starts
	return -float(session.fish_dir) if session.is_surging() else 0.0

# x: the share landed, y: the mean seconds of reeling for those landed
static func land_rate(fish: Dictionary, reel_tier: int, profile: Profile, fights := 200, easy := false, first_seed := 1000) -> Vector2:
	var landed := 0
	var seconds := 0.0
	for i in fights:
		var session := fight(fish, reel_tier, first_seed + i, profile, easy)
		if session.state == FishingSession.State.CAUGHT:
			landed += 1
			seconds += session.time_reeling
	return Vector2(float(landed) / fights, seconds / maxi(landed, 1))
