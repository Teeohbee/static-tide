class_name Barge
extends Node3D
# Your home on the water: a little barge with a cabin, some pot plants and a lantern. It steers like a boat toward
# where the stick points (relative to the camera; BargeMotion has the rules) and bobs on the rain-chopped water.
# It also carries the fisher, the rod, the line and the float.

const MAX_SPEED := 7.0  # With the starter outboard; engine upgrades raise max_speed and accel
const ACCEL := 5.0
const DRAG := BargeMotion.DRAG

signal bumped(impact: float, at: Vector3)  # Run into a quay hard enough to hear: impact is 0 to 1 of top speed

const BUMP_SPEED := 1.2  # Metres a second into a wall that make a knock
const BEAM := 1.0  # Metres from the barge's middle to where it meets a wall, near enough

var max_speed := MAX_SPEED
var accel := ACCEL
var velocity := Vector3.ZERO
var can_move := true
var simple_steering := false  # The Simple steering setting: the old drift instead of boat handling (BargeMotion)
var heading := 0.0  # Radians about Y; 0 faces -z (north)
var bob_time := 0.0
var bob_scale := 1.0  # The weather's swell: more in a storm
var _yaw_rate := 0.0
var _surge := 0.0
var _pose := {"bank": 0.0, "pitch": 0.0, "squat": 0.0}
const POSE_EASE := 4.0

var hull: Node3D
var _bulbs: ShaderMaterial
var cabin_lamp: OmniLight3D  # The lamp on the roof by the cabin door, dimmed for sleep
var fisher: Node3D  # Hidden while the fisher is ashore (the Walker carries them then)
var rod_tip: Node3D
var bobber: MeshInstance3D
var swirl: BiteSwirl  # The water turning round the float while something has the bait
var line_mesh: ImmediateMesh
var bobber_target := Vector3.ZERO
var line_out := false
var rod: Node3D  # The rod, pivoting at the fisher's hands: wound back to cast, whipped forward to throw
var rod_mount: Node3D  # Carries the rod with the fisher's chest as it leans and turns
var fisher_figure: Node3D  # The segmented figure at the rod, posed beat by beat (poses)
var poses := FishingPoses.new()
var _torso_rest := Transform3D.IDENTITY
var _grips := {}  # Each hand's place on the rod, in the rod's own space
const ELBOW_HINTS := {"l": Vector3(-0.5, -0.2, 0.7), "r": Vector3(0.5, -0.2, 0.7)}  # FigureKit's, out and back
const ROD_BUILT_AT := Vector3(0.22, 0.98, -0.3)  # Where the fishing figure's hands were built round it...
const ROD_HELD_AT := Vector3(0.12, 0.98, -0.3)  # ...and where it's held, nearer the middle so the arms have slack
var _rod_tween: Tween  # The whip, so a new beat can cut it short
var _flight_from := Vector3.ZERO
var _flight_seconds := 0.0
var _flight_time := -1.0  # Seconds into the float's flight, or below zero when it isn't flying
var _ripples: Array[MeshInstance3D] = []
const ROD_REST := -0.9  # The rod's tilt out over the bow
const ROD_WOUND := 0.75  # How far back it winds at full power
const ROD_FIGHT := -0.55  # Held up while playing a fish...
const ROD_BEND := 0.4  # ...and hauled down toward the water this far at full tension
const ROD_LEAN := 0.22  # How far it swings toward a running fish
const HOOK_LIFT := 0.55  # The strike: the rod snaps up this far, then settles into the fight
const WAKE_FROM := 0.8  # Metres a second: a float moving faster than this trails a wake
var _hook_lift := 0.0
var line_material: StandardMaterial3D
var float_kind := "quill"  # The float the rod's tier gives: quill, bite_light or camera
var float_signal := ""  # What the bite light shows: "" idle, "nibble" blinking, "bite" burning (the ward sets it)
var _float_light: StandardMaterial3D  # The bite light's material, or null for a float without one
var _float_lens: StandardMaterial3D  # The camera float's lens, or null
var _light_time := 0.0
const FLOAT_KINDS := ["quill", "bite_light", "camera"]
const FLOAT_LIGHT_IDLE := 0.4
const FLOAT_LIGHT_BITE := 6.0
const LINE_COLOURS := [Color(0.75, 0.8, 0.85, 0.4), Color(1.0, 0.78, 0.5, 0.55), Color(0.45, 0.95, 1.0, 0.75)]
var _leaper: Node3D  # The fish out of the water mid-jump, or null
var _leap_time := -1.0
var _leap_seconds := 0.6
var _leap_dir := Vector3.RIGHT
var _catch: Node3D  # The landed fish: lifted out on the line, then lying on the bow deck until the next cast
var _lift_time := -1.0
var _lift_seconds := 1.0
var _lift_from := Vector3.ZERO
var _catch_hit_deck := false
const LIFT_LANDS_AT := 0.85  # The share of the lift spent in the air; the rest it lies on deck
var _leap_from := Vector3.ZERO
const LEAP_HEIGHT := 1.1
var _wake: MeshInstance3D
var _float_was := Vector3.INF
const FLIGHT_HEIGHT := 2.4  # How high the float arcs on a full cast
const RIPPLE_SECONDS := 0.9
var dressing: BargeDressing  # What the upgrades look like
var rig: NightRig  # The night haul's cable and grab off the stern winch
var list_aft := 0.0  # Radians the hull sits stern-down, from the rig's load
var terminal_screen: MeshInstance3D  # The aft terminal's screen on the cabin wall (see mount_terminal)
var wake: BargeWake

func _ready() -> void:
	_build()

func _build() -> void:
	hull = Node3D.new()
	add_child(hull)
	var b := WardBuilder.new(self)
	_build_boat()
	# The fisher (FigureKit), in a mustard raincoat with the hood up, on the fishing platform at the bow
	fisher = Node3D.new()
	fisher.position = BOW_DECK
	hull.add_child(fisher)
	fisher_figure = FigureKit.make(FisherFigure.spec(FigureKit.Pose.FISH))
	fisher.add_child(fisher_figure)
	# The rod, angled out over the bow
	rod_mount = Node3D.new()
	fisher.add_child(rod_mount)
	rod = Node3D.new()
	rod.position = ROD_BUILT_AT  # In the fisher's hands
	rod.rotation.x = ROD_REST
	rod_mount.add_child(rod)
	var segs: Dictionary = fisher_figure.get_meta("segments")
	_torso_rest = FigurePose.in_figure(fisher_figure, segs.torso)
	for side: String in ["l", "r"]:
		var forearm: Node3D = segs["forearm_" + side]
		_grips[side] = rod.transform.affine_inverse() * (FigurePose.in_figure(fisher_figure, forearm) * (forearm.get_meta("tip") as Vector3))
	rod.position = ROD_HELD_AT
	b.cylinder(rod, 0.025, 2.6, Vector3(0, 1.3, 0), WardBuilder.flat_material(Color(0.1, 0.1, 0.1), 0.4, 0.6))
	rod_tip = Node3D.new()
	rod_tip.position = Vector3(0, 2.6, 0)
	rod.add_child(rod_tip)
	b.sphere(rod_tip, 0.04, Vector3.ZERO, WardBuilder.glow_material(Color(0.3, 1.0, 0.9), WardBuilder.EMISSION_SIGN))
	# The float and line live in world space, not on the barge
	# Its look comes from the rod's tier (_dress_float)
	bobber = MeshInstance3D.new()
	bobber.top_level = true
	bobber.visible = false
	add_child(bobber)
	swirl = BiteSwirl.new()
	add_child(swirl)
	line_mesh = ImmediateMesh.new()
	var line := MeshInstance3D.new()
	line.mesh = line_mesh
	line.top_level = true
	line_material = StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.albedo_color = Color(0.7, 0.9, 1.0, 0.6)
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line.material_override = line_material
	add_child(line)
	dressing = BargeDressing.new()
	dressing.name = "Dressing"
	dressing.rod = rod
	hull.add_child(dressing)
	rig = NightRig.new(self)
	hull.add_child(rig)
	wake = BargeWake.new()
	wake.name = "Wake"
	add_child(wake)
	dress({}, [])

# Shows and applies the upgrades: levels is upgrade id -> tiers bought, tank the fish in the aquarium
func dress(levels: Dictionary, tank: Array) -> void:
	max_speed = Upgrades.stat(levels, "engine", "speed", MAX_SPEED)
	accel = Upgrades.stat(levels, "engine", "accel", ACCEL)
	dressing.rebuild(levels, tank)
	var winch := Upgrades.level(levels, "winch")
	rig.fit(BargeDressing.winch_head(winch), BargeDressing.winch_drum(winch))
	_dress_float(Upgrades.level(levels, "rod"))
	_dress_line(Upgrades.level(levels, "reel"))

# The float by the rod's tier: a plain quill float on the bamboo rod; a slim float with a bite light on the
# Glasswhip, blinking for a nibble and burning on the bite; and on the Signal rod a camera float, a dark pod with a
# lens that catches the light, and the same bite light on top
func _dress_float(level: int) -> void:
	for part in bobber.get_children():
		part.queue_free()
	_float_light = null
	_float_lens = null
	float_kind = FLOAT_KINDS[clampi(level, 0, FLOAT_KINDS.size() - 1)]
	var b := WardBuilder.new(bobber)
	match float_kind:
		"quill":
			b.sphere(bobber, 0.1, Vector3(0, -0.02, 0), WardBuilder.glow_material(Color(0.95, 0.92, 0.85), WardBuilder.EMISSION_FILL))
			b.cylinder(bobber, 0.05, 0.22, Vector3(0, 0.12, 0), WardBuilder.glow_material(Color(1.0, 0.3, 0.5), WardBuilder.EMISSION_SIGN))
		"bite_light":
			b.cylinder(bobber, 0.06, 0.26, Vector3(0, 0.02, 0), WardBuilder.glow_material(Color(0.95, 0.92, 0.85), WardBuilder.EMISSION_FILL))
			b.cylinder(bobber, 0.065, 0.06, Vector3(0, -0.12, 0), WardBuilder.flat_material(Color(0.08, 0.08, 0.1), 0.4, 0.0))
			_float_light = _float_bulb(b, Vector3(0, 0.2, 0))
		"camera":
			var pod := b.sphere(bobber, 0.13, Vector3.ZERO, WardBuilder.flat_material(Color(0.06, 0.06, 0.08), 0.3, 0.6))
			pod.scale = Vector3(1.0, 0.8, 1.0)
			_float_lens = StandardMaterial3D.new()
			_float_lens.albedo_color = Color(0.2, 0.9, 1.0)
			_float_lens.emission_enabled = true
			_float_lens.emission = Color(0.2, 0.9, 1.0)
			_float_lens.emission_energy_multiplier = 1.5
			var lens := b.cylinder(bobber, 0.055, 0.03, Vector3(0, 0.02, 0.115), _float_lens)
			lens.rotation.x = PI * 0.5
			b.cylinder(bobber, 0.012, 0.16, Vector3(0, 0.17, 0), WardBuilder.flat_material(Color(0.1, 0.1, 0.12), 0.4, 0.6))
			_float_light = _float_bulb(b, Vector3(0, 0.27, 0))

func _float_bulb(b: WardBuilder, at: Vector3) -> StandardMaterial3D:
	var light := StandardMaterial3D.new()
	light.albedo_color = Color(1.0, 0.2, 0.3)
	light.emission_enabled = true
	light.emission = Color(1.0, 0.2, 0.3)
	b.sphere(bobber, 0.035, at, light)
	return light

# The line by the reel's tier: a plain grey thread, then a faint amber, then a teal that glows
func _dress_line(level: int) -> void:
	line_material.albedo_color = LINE_COLOURS[clampi(level, 0, LINE_COLOURS.size() - 1)]

# How bright the float's bite light is now (0 for a float without one)
func float_light_energy() -> float:
	return _float_light.emission_energy_multiplier if _float_light != null else 0.0

# The bite light follows float_signal; the camera float's lens glints now and then
func _light_the_float(delta: float) -> void:
	_light_time += delta
	if _float_light != null:
		var energy := FLOAT_LIGHT_IDLE
		match float_signal:
			"nibble":
				energy = FLOAT_LIGHT_BITE * 0.6 if fmod(_light_time, 0.16) < 0.08 else FLOAT_LIGHT_IDLE
			"bite":
				energy = FLOAT_LIGHT_BITE
		_float_light.emission_energy_multiplier = energy
	if _float_lens != null:
		var glint := maxf(0.0, sin(_light_time * 1.3)) ** 24.0  # A brief flare every five seconds or so
		_float_lens.emission_energy_multiplier = 1.5 + glint * 10.0

# move: the stick, x right and y down, already relative to the camera's view (-z is up the screen)
func drive(move: Vector2, delta: float) -> void:
	if not can_move:
		move = Vector2.ZERO
	var motion := BargeMotion.simple(velocity, heading, move, max_speed, accel, delta) if simple_steering \
		else BargeMotion.boat(velocity, heading, move, max_speed, accel, delta)
	var speed_was := velocity.dot(forward())
	_yaw_rate = angle_difference(heading, motion.heading) / delta if delta > 0.0 else 0.0
	velocity = motion.velocity
	heading = motion.heading
	var next := position + velocity * delta
	# Stay on the water: bounce off the quay walls, sliding along them by trying each axis on its own
	if not WardBuilder.in_water(next):
		var only_x := Vector3(next.x, position.y, position.z)
		var only_z := Vector3(position.x, position.y, next.z)
		var wall_normal := -velocity.normalized()
		if WardBuilder.in_water(only_x):
			next = only_x
			wall_normal = Vector3(0, 0, -signf(velocity.z))
		elif WardBuilder.in_water(only_z):
			next = only_z
			wall_normal = Vector3(-signf(velocity.x), 0, 0)
		else:
			next = position
		var impact := -velocity.dot(wall_normal)
		velocity = BargeMotion.bounce(velocity, wall_normal)
		if impact > BUMP_SPEED:
			var at := position - wall_normal * BEAM
			var share := clampf(impact / max_speed, 0.0, 1.0)
			if wake != null:
				wake.splash(at, share)
			bumped.emit(share, at)
	position = Vector3(next.x, 0, next.z)
	_surge = (velocity.dot(forward()) - speed_was) / delta if delta > 0.0 else 0.0

func _process(delta: float) -> void:
	var speed := velocity.dot(forward())
	bob_time += delta * BargeMotion.bob_rate(speed, max_speed)
	rotation.y = heading
	var target := BargeMotion.pose(speed, _yaw_rate, _surge, max_speed, accel)
	var ease := 1.0 - exp(-POSE_EASE * delta)
	for part: String in _pose:
		_pose[part] = lerpf(_pose[part], target[part], ease)
	hull.position.y = sin(bob_time * 1.3) * 0.06 * bob_scale - _pose.squat
	hull.rotation.z = sin(bob_time * 0.9) * 0.025 * bob_scale + _pose.bank
	hull.rotation.x = sin(bob_time * 1.1 + 1.0) * 0.02 + list_aft + _pose.pitch
	wake.update(clampf(speed / max_speed, 0.0, 1.0), delta)
	_fly_the_float(delta)
	_trail_the_float(delta)
	_light_the_float(delta)
	swirl.advance(delta)
	_fly_the_leaper(delta)
	_lift_the_catch(delta)
	_spread_ripples(delta)
	_pose_the_fisher(delta)
	_draw_line()

# The body takes the beat's pose (FishingPoses), the rod rides the chest, and the hands are solved onto the rod
func _pose_the_fisher(delta: float) -> void:
	if not fisher.visible:
		return
	poses.line_out = line_out
	var landing := poses.beat == FishingPoses.Beat.LAND
	FigurePose.apply(fisher_figure, poses.step(delta))
	if landing:
		rod.rotation.x = ROD_REST + poses.rod_lift()
	var segs: Dictionary = fisher_figure.get_meta("segments")
	rod_mount.transform = FigurePose.in_figure(fisher_figure, segs.torso) * _torso_rest.affine_inverse()
	for side: String in ["l", "r"]:
		FigurePose.reach(fisher_figure, side, grip_point(side), ELBOW_HINTS[side])

# Where a hand is meant to be on the rod, in the fisher's space: the right one on the reel's handle
func grip_point(side: String) -> Vector3:
	var grip: Vector3 = _grips[side] + (poses.crank_offset() if side == "r" else Vector3.ZERO)
	return rod_mount.transform * rod.transform * grip

func forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

# Where the float lands for a cast of this many metres: scaled down so it stays in the canal
func cast_point(distance: float) -> Vector3:
	return global_position + forward() * (LINE_HOME + 1.0 + clampf(distance * 0.25, 0.0, 4.0))

# Where a fish reeled all the way in comes to: in the water just off the platform, in view
func line_home() -> Vector3:
	return global_position + forward() * LINE_HOME

func show_line(at: Vector3) -> void:
	line_out = true
	bobber.visible = true
	bobber_target = at
	bobber.global_position = at
	_flight_time = -1.0

# The float thrown from the rod tip: it arcs out and lands at `at` after `seconds`
func cast_float(at: Vector3, seconds: float) -> void:
	line_out = true
	bobber.visible = true
	bobber_target = at
	_flight_from = rod_tip.global_position
	_flight_seconds = maxf(seconds, 0.05)
	_flight_time = 0.0
	bobber.global_position = _flight_from
	whip()

func is_casting() -> bool:
	return _flight_time >= 0.0

func hide_line() -> void:
	line_out = false
	swirl.close()
	bobber.visible = false
	_flight_time = -1.0
	rod.rotation = Vector3(ROD_REST, 0, 0)
	_hook_lift = 0.0
	_stop_rod_tween()
	poses.wait()
	if _leaper != null:
		_leaper.queue_free()
		_leaper = null

# Charging the cast: the rod winds back as the power builds
func wind(power: float) -> void:
	rod.rotation.x = ROD_REST + ROD_WOUND * clampf(power, 0.0, 1.0)
	poses.wind(power)
	_stop_rod_tween()

# Letting go: the rod whips forward past where it rests, then settles
func whip() -> void:
	poses.whip()
	var tween := _rod_tween_new()
	tween.tween_property(rod, "rotation:x", ROD_REST - 0.35, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(rod, "rotation:x", ROD_REST, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _rod_tween_new() -> Tween:
	_stop_rod_tween()
	_rod_tween = create_tween()
	return _rod_tween

func _stop_rod_tween() -> void:
	if _rod_tween != null and _rod_tween.is_valid():
		_rod_tween.kill()
	_rod_tween = null

# Striking: the rod snaps up, and strain() eases it back down into the fight
func set_hook() -> void:
	_stop_rod_tween()
	_hook_lift = HOOK_LIFT
	rod.rotation.x = ROD_FIGHT + HOOK_LIFT
	poses.hook()

# Playing a fish: the rod bows toward the water with the tension and swings toward the side it's running to
func strain(tension: float, lean: float, delta: float, reeling := 0.0) -> void:
	poses.fight(tension, lean, reeling)
	_hook_lift *= exp(-6.0 * delta)
	var ease := 1.0 - exp(-10.0 * delta)
	rod.rotation.x = lerpf(rod.rotation.x, ROD_FIGHT - tension * ROD_BEND + _hook_lift, ease)
	rod.rotation.z = lerpf(rod.rotation.z, -lean * ROD_LEAN * (0.4 + tension * 0.6), ease)

# A jumper clearing the water beside the float: the fish (FishKit) arcs out along dir and back in, a ring where
# it leaves and another where it lands
func leap(fish: Dictionary, dir: float, seconds: float) -> void:
	if _leaper != null:
		_leaper.queue_free()
	_leaper = FishKit.make(fish, clampf(float(FishKit.shape(fish).get("length", 0.5)), 0.6, 1.2))  # Big enough to read from the bow
	_leaper.top_level = true
	add_child(_leaper)
	_leap_seconds = seconds
	_leap_time = 0.0
	_leap_dir = basis.x * (dir if dir != 0.0 else 1.0)
	_leap_from = Vector3(bobber.global_position.x, 0, bobber.global_position.z)
	ripple(_leap_from, 0.9)
	_fly_the_leaper(0.0)

func is_leaping() -> bool:
	return _leaper != null

func _fly_the_leaper(delta: float) -> void:
	if _leaper == null:
		return
	_leap_time += delta
	var t := clampf(_leap_time / _leap_seconds, 0.0, 1.0)
	var reach := 1.4
	var at := _leap_from + _leap_dir * reach * t + Vector3(0, sin(t * PI) * LEAP_HEIGHT - 0.15, 0)
	# Nose along the arc: up as it leaves, down as it falls back
	var along := (_leap_dir * reach + Vector3(0, cos(t * PI) * PI * LEAP_HEIGHT, 0)).normalized()
	_leaper.global_transform = Transform3D(Basis.looking_at(along, Vector3.UP) * Basis(Vector3.UP, PI * 0.5), at)
	if t >= 1.0:
		ripple(_leap_from + _leap_dir * reach, 1.1)
		_leaper.queue_free()
		_leaper = null

# A catch coming in: the rod comes up and the fish (FishKit) rises out of the water at the float, swings once on
# the line as it comes over the rail, and drops on the bow deck, where it lies until clear_catch
func lift_catch(fish: Dictionary, seconds: float) -> void:
	clear_catch()
	_stop_rod_tween()
	poses.land()
	if FishKit.shape(fish).is_empty():
		return
	_catch = FishKit.make(fish, clampf(float(FishKit.shape(fish).get("length", 0.4)), 0.3, 0.9))
	_catch.top_level = true
	add_child(_catch)
	_lift_from = Vector3(bobber.global_position.x, -0.1, bobber.global_position.z)
	_lift_seconds = seconds
	_lift_time = 0.0
	_catch_hit_deck = false
	ripple(_lift_from, 1.0)
	_lift_the_catch(0.0)

# Skipping the lift: straight onto the deck
func finish_lift() -> void:
	if _catch != null and _lift_time >= 0.0:
		_lift_the_catch(_lift_seconds)

func clear_catch() -> void:
	if _catch != null:
		_catch.queue_free()
	_catch = null
	_lift_time = -1.0

func has_catch() -> bool:
	return _catch != null

func catch_position() -> Vector3:
	return _catch.global_position if _catch != null else Vector3.INF

# True once, the frame the lifted fish lands on the deck (for its flop)
func take_catch_hit_deck() -> bool:
	var hit := _catch_hit_deck
	_catch_hit_deck = false
	return hit

func _deck_spot() -> Vector3:
	return hull.to_global(BOW_DECK + Vector3(-0.35, 0.08, -0.25))

func _lift_the_catch(delta: float) -> void:
	if _catch == null or _lift_time < 0.0:
		return
	_lift_time = minf(_lift_time + delta, _lift_seconds)
	var t := clampf(_lift_time / (_lift_seconds * LIFT_LANDS_AT), 0.0, 1.0)
	var deck := _deck_spot()
	if t < 1.0:
		# Up out of the water, over toward the rail and down: a hanging arc, swinging once under the line
		var at := _lift_from.lerp(deck, ease(t, -1.6)) + Vector3(0, sin(t * PI) * 1.1, 0)
		var swing := sin(t * TAU) * 0.6 * (1.0 - t)
		_catch.global_transform = Transform3D(Basis(Vector3.BACK, PI * 0.5 + swing).rotated(Vector3.UP, heading), at)
	else:
		if not _catch_hit_deck and _lift_time - delta < _lift_seconds * LIFT_LANDS_AT:
			_catch_hit_deck = true
		# On its side on the deck
		_catch.global_transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5).rotated(Vector3.UP, heading + 0.6), deck)
	if _lift_time >= _lift_seconds:
		_lift_time = -1.0

# A streak of churned water behind the float when a fish drags it fast, fading as it slows
func _trail_the_float(delta: float) -> void:
	if _wake == null:
		_wake = MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.16, 1.0)
		quad.orientation = PlaneMesh.FACE_Y
		_wake.mesh = quad
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.albedo_color = Color(0.75, 0.9, 1.0, 0.0)
		_wake.material_override = material
		_wake.top_level = true
		_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wake.visible = false
		add_child(_wake)
	var at := bobber.global_position
	var moved := Vector3(at.x - _float_was.x, 0, at.z - _float_was.z) if _float_was != Vector3.INF else Vector3.ZERO
	_float_was = at
	var speed := moved.length() / maxf(delta, 0.001)
	var material := _wake.material_override as StandardMaterial3D
	var strength := clampf((speed - WAKE_FROM) / 3.0, 0.0, 1.0) if line_out and not is_casting() and swirl.kind == "" else 0.0
	material.albedo_color.a = move_toward(material.albedo_color.a, strength * 0.5, delta * 2.5)
	_wake.visible = material.albedo_color.a > 0.01
	if strength > 0.0:
		var back := -moved.normalized()
		var length := clampf(speed * 0.35, 0.4, 1.8)
		_wake.global_transform = Transform3D(Basis(back.cross(Vector3.UP), Vector3.UP, back).scaled(Vector3(1, 1, length)),
			Vector3(at.x, 0.035, at.z) + back * length * 0.5)

func _fly_the_float(delta: float) -> void:
	if _flight_time < 0.0:
		return
	_flight_time += delta
	var t := clampf(_flight_time / _flight_seconds, 0.0, 1.0)
	var height := FLIGHT_HEIGHT * clampf(_flight_from.distance_to(bobber_target) / 8.0, 0.4, 1.0)
	bobber.global_position = _flight_from.lerp(bobber_target, t) + Vector3(0, sin(t * PI) * height, 0)
	if t >= 1.0:
		_flight_time = -1.0

# A ring spreading on the water where something touched it: size 1 is a cast landing, smaller for a nibble
func ripple(at: Vector3, size := 1.0) -> void:
	var ring: MeshInstance3D = null
	for spare in _ripples:
		if not spare.visible:
			ring = spare
			break
	if ring == null:
		ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.9
		torus.outer_radius = 1.0
		torus.rings = 24
		torus.ring_segments = 3
		ring.mesh = torus
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.albedo_color = Color(0.75, 0.9, 1.0)
		ring.material_override = material
		ring.top_level = true
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_ripples.append(ring)
	ring.visible = true
	ring.global_position = Vector3(at.x, 0.03, at.z)
	ring.set_meta("age", 0.0)
	ring.set_meta("size", size)
	ring.scale = Vector3(0.05, 0.05, 0.05)

func _spread_ripples(delta: float) -> void:
	for ring in _ripples:
		if not ring.visible:
			continue
		var age: float = ring.get_meta("age") + delta
		ring.set_meta("age", age)
		var t := age / RIPPLE_SECONDS
		if t >= 1.0:
			ring.visible = false
			continue
		var reach: float = ring.get_meta("size") * lerpf(0.1, 0.9, ease(t, 0.4))
		ring.scale = Vector3(reach, 0.15, reach)
		(ring.material_override as StandardMaterial3D).albedo_color.a = 0.55 * (1.0 - t)

func _draw_line() -> void:
	line_mesh.clear_surfaces()
	if not line_out:
		return
	var from := rod_tip.global_position
	var to := bobber.global_position
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 13:
		var t := i / 12.0
		var p := from.lerp(to, t)
		p.y -= sin(t * PI) * 0.6  # A little sag
		line_mesh.surface_add_vertex(p)
	line_mesh.surface_end()

# The boat itself: the Kenney houseboat (CC0, assets/kenney/watercraft) in the wet night material, lived in. You
# fish from a little plank platform built out over the bow; the cabin roof holds a tarp, crates, pot plants, a rope coil and a
# lamp (the cooler, engine and everything you buy come from BargeDressing), with string lights from a bow lantern back over the roof.
const TERMINAL_SCREEN_SHADER := preload("res://terminal/terminal_screen_material.gdshader")
const AFT_TERMINAL := Vector3(0.45, 1.0 * 1.1 - 0.12 + 1.15, 1.97)  # On the cabin's aft wall, above the radio's crate

# The aft terminal: a screen in a dark bezel on the cabin's aft wall, starboard of the door and clear of everything
# the stern deck can hold (deck chair, tip jar, radio, engine). It shows the terminal's viewport.
func mount_terminal(screen_texture: Texture2D) -> void:
	var bezel := MeshInstance3D.new()
	bezel.name = "AftTerminalBezel"
	var bezel_box := BoxMesh.new()
	bezel_box.size = Vector3(0.58, 0.39, 0.05)
	bezel.mesh = bezel_box
	bezel.material_override = WardBuilder.flat_material(Color(0.08, 0.09, 0.1), 0.6)
	bezel.position = AFT_TERMINAL
	hull.add_child(bezel)
	terminal_screen = MeshInstance3D.new()
	terminal_screen.name = "TerminalScreen"
	var screen_quad := QuadMesh.new()
	screen_quad.size = Vector2(0.5, 0.3125)  # The terminal's 16:10
	terminal_screen.mesh = screen_quad
	var screen_material := ShaderMaterial.new()
	screen_material.shader = TERMINAL_SCREEN_SHADER
	screen_material.set_shader_parameter("screen_texture", screen_texture)
	terminal_screen.material_override = screen_material
	terminal_screen.position = AFT_TERMINAL + Vector3(0, 0, 0.03)  # Just proud of the bezel, facing aft (+z)
	hull.add_child(terminal_screen)

const BOAT_SCALE := 1.1
const ROOF_Y := 2.0 * BOAT_SCALE - 0.12  # The model's roof is 2 units up; it sits 0.12 m low in the water
const BOW_DECK := Vector3(0, 1.0 * BOAT_SCALE - 0.12 + 0.06, -2.45)  # Top of the fishing platform, level with the gunwale
const BOW_TIP := 2.92 * BOAT_SCALE  # The platform's front rail, metres ahead of the barge's centre
const LINE_HOME := BOW_TIP + 0.6

func light_cabin(daylight: float) -> void:
	_bulbs.set_shader_parameter("energy", lerpf(1.65, 4.0, daylight))
	cabin_lamp.light_energy = lerpf(1.6, 0.9, daylight)
	cabin_lamp.omni_range = lerpf(6.0, 3.5, daylight)
	cabin_lamp.light_volumetric_fog_energy = lerpf(0.4, 0.8, daylight)

func _build_boat() -> void:
	var kit := DistrictKit.new(41)
	var M := kit.M
	var G := kit.G
	var paint := kit.paint
	var metal := kit.metal
	_bulbs = kit.glow
	var glow := _bulbs
	var boat := KenneyKit.spawn("watercraft", "boat-house-a", Color(0.6, 0.56, 0.54), false)
	boat.scale = Vector3.ONE * BOAT_SCALE
	boat.position = Vector3(0, -0.12, 0)
	hull.add_child(boat)
	var r := ROOF_Y
	M.add_box(Vector3(1.5, 0.04, 1.6), Vector3(0.1, r + 0.02, 0.8), paint, Color(0.12, 0.2, 0.22), 0.02, Vector3(0, 0.05, 0.02))
	for c: Array in [[Vector3(-0.55, 0, 1.3), Color(0.35, 0.22, 0.12)], [Vector3(-0.55, 0.4, 1.3), Color(0.4, 0.26, 0.14)], [Vector3(0.5, 0, 0.9), Color(0.12, 0.3, 0.45)]]:
		M.add_box(Vector3(0.45, 0.38, 0.45), Vector3(c[0].x, r + 0.21 + c[0].y, c[0].z), paint, c[1], 0.03, Vector3(0, kit.rng.randf() * 0.5, 0))
	for pp: Vector3 in [Vector3(0.62, 0, 1.6), Vector3(0.68, 0, 1.25)]:  # The front of the roof is kept for the tank
		var pot := Vector3(pp.x, r + 0.14, pp.z)
		M.add(DistrictKit.cyl(0.15, 0.11, 0.26, 8), DistrictKit.at(pot), paint, Color(0.5, 0.22, 0.1))
		M.add(DistrictKit.ball(0.24, 6), DistrictKit.at(pot + Vector3(0, 0.28, 0), Vector3.ZERO, Vector3(1, 0.8, 1)), paint, Color(0.1, 0.28, 0.12))
	var rope := TorusMesh.new()
	rope.inner_radius = 0.12
	rope.outer_radius = 0.2
	rope.rings = 10
	rope.ring_segments = 5
	M.add(rope, DistrictKit.at(Vector3(-0.1, r + 0.05, 0.98)), paint, Color(0.55, 0.45, 0.3))
	var lamp_p := Vector3(-0.65, r, 0.9)
	M.add(DistrictKit.cyl(0.015, 0.02, 0.6, 5), DistrictKit.at(lamp_p + Vector3(0, 0.3, 0)), metal, Color(0.1, 0.1, 0.1))
	G.add(DistrictKit.cyl(0.07, 0.09, 0.16, 8), DistrictKit.at(lamp_p + Vector3(0, 0.66, 0)), glow, Color(1.0, 0.7, 0.4, 1.0))
	cabin_lamp = kit.omni(hull, lamp_p + Vector3(0, 0.7, 0), Color(1.0, 0.68, 0.4), 1.6, 6.0, 0.4)
	# The fishing platform: planks on two bearers, out past the bow, with a low rail round the front
	var deck_y := BOW_DECK.y - 0.03
	for k in 5:
		M.add_box(Vector3(1.3, 0.05, 0.19), Vector3(0, deck_y, -2.05 - k * 0.2), paint, Color(0.45, 0.32, 0.2) * kit.rng.randf_range(0.8, 1.1), 0.015)
	for x: float in [-0.5, 0.5]:
		M.add_box(Vector3(0.08, 0.1, 1.1), Vector3(x, deck_y - 0.08, -2.4), paint, Color(0.25, 0.17, 0.1), 0.01)
	var rail := PackedVector3Array([Vector3(-0.62, deck_y + 0.55, -2.05), Vector3(-0.62, deck_y + 0.55, -2.92),
		Vector3(0.62, deck_y + 0.55, -2.92), Vector3(0.62, deck_y + 0.55, -2.05)])
	M.add(ProcMesh.tube(rail, 0.022, 5), Transform3D.IDENTITY, metal, Color(0.12, 0.13, 0.14))
	for p: Vector3 in [Vector3(-0.62, 0, -2.92), Vector3(0.62, 0, -2.92), Vector3(-0.62, 0, -2.5), Vector3(0.62, 0, -2.5)]:
		M.add(DistrictKit.cyl(0.02, 0.02, 0.55, 5), DistrictKit.at(Vector3(p.x, deck_y + 0.28, p.z)), metal, Color(0.12, 0.13, 0.14))
	M.add(DistrictKit.cyl(0.16, 0.13, 0.3, 10), DistrictKit.at(Vector3(-0.42, deck_y + 0.17, -2.15)), metal, Color(0.25, 0.45, 0.55))  # Bait bucket
	# Bow lantern on a short mast at the platform's corner, and string lights back over the roof to a stern pole
	var bow := Vector3(0.62, deck_y + 0.5, -2.92)
	M.add(DistrictKit.cyl(0.03, 0.04, 0.9, 6), DistrictKit.at(bow + Vector3(0, 0.45, 0)), metal, Color(0.15, 0.12, 0.1))
	G.add(DistrictKit.ball(0.1, 8), DistrictKit.at(bow + Vector3(0, 0.95, 0)), glow, Color(1.0, 0.65, 0.3, 1.6))
	var stern := Vector3(0.8, r, 1.95)
	M.add(DistrictKit.cyl(0.02, 0.025, 1.1, 5), DistrictKit.at(stern + Vector3(0, 0.55, 0)), metal, Color(0.1, 0.1, 0.1))
	var string := ProcMesh.catenary(bow + Vector3(0, 1.0, 0), stern + Vector3(0, 1.1, 0), 0.3, 14)
	M.add(ProcMesh.tube(string, 0.006, 3), Transform3D.IDENTITY, metal, Color(0.02, 0.02, 0.02))
	for k in range(1, string.size() - 1):
		var bc: Color = [Color(1.0, 0.7, 0.35), Color(1.0, 0.35, 0.3), Color(0.5, 0.9, 0.8)][k % 3]
		G.add(DistrictKit.ball(0.045, 6), DistrictKit.at(string[k] + Vector3(0, -0.05, 0)), glow, Color(bc.r, bc.g, bc.b, 1.2))
	var lantern := kit.omni(hull, bow + Vector3(0, 0.95, 0), Color(1.0, 0.62, 0.3), 1.8, 5.0, 1.5)
	lantern.shadow_enabled = true
	kit.omni(hull, Vector3(1.2, 3.8, 3.4), Color(1.0, 0.72, 0.5), 1.4, 5.5, 0.3)
	kit.commit(hull)
