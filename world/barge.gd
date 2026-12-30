class_name Barge
extends Node3D
# Your tug: RHODA, driven by throttle and rudder (BargeMotion has the rules), bobbing on the rain-chopped water with the
# fisher aboard.

const MAX_SPEED := 7.0  # With the starter outboard; engine upgrades raise max_speed and accel
const ACCEL := 5.0
const POSE_EASE := 4.0
const BUMP_SPEED := 1.2  # Metres a second into a wall that make a knock
const CABIN_LAMP := Vector2(1.6, 0.9)  # By night and by day
const TILLER_SWING := 0.22
const FEET_APART := {"thigh_l": Vector3(0.14, 0, -0.1), "shin_l": Vector3(-0.1, 0, 0), "thigh_r": Vector3(-0.12, 0, 0.1), "shin_r": Vector3(-0.1, 0, 0)}
const ELBOW_HINTS := {"l": Vector3(-0.5, -0.2, 0.7), "r": Vector3(0.5, -0.2, 0.7)}  # Out and back

signal bumped(impact: float, at: Vector3)  # Run into something hard enough to hear: impact is 0 to 1 of top speed

var max_speed := MAX_SPEED
var accel := ACCEL
var velocity := Vector3.ZERO
var hull_shape: BargeHull = OpenWater.new()  # What it runs into, and how it comes off it
var can_move := true  # False when she's tied up, with the engine off
var is_held := false  # While a menu's open, or the night's given up
var power := 0.0  # The throttle, -1 astern to 1 ahead
var engine_level := 0
var heading := 0.0  # Radians about Y; 0 faces -z (north)
var bob_time := 0.0
var bob_scale := 1.0  # The weather's swell: more in a storm
var surface: Material  # What RHODA is drawn with, set before she's in the scene
var rhoda: Rhoda
var hull: Node3D
var cabin_lamp: OmniLight3D  # Dimmed for sleep
var fisher: Node3D  # Hidden while the fisher is ashore (the Walker carries them then)
var fisher_figure: Node3D
var helm_pose := HelmPose.new()
var wake: BargeWake
var _yaw_rate := 0.0
var _surge := 0.0
var _rudder := 0.0
var _pose := {"bank": 0.0, "pitch": 0.0, "squat": 0.0}

func _ready() -> void:
	hull = Node3D.new()
	add_child(hull)
	rhoda = Rhoda.new(surface)
	hull.add_child(rhoda)
	cabin_lamp = OmniLight3D.new()
	cabin_lamp.name = "CabinLamp"
	cabin_lamp.position = Vector3(0, RhodaKit.LAMP_HEIGHT, -0.7)
	hull.add_child(cabin_lamp)
	light_cabin(0.0)
	fisher = Node3D.new()
	hull.add_child(fisher)
	fisher_figure = HarbourCast.fisher()
	HarbourFigure.rig_of(fisher_figure).still = 1.0
	HarbourFigure.rig_of(fisher_figure).stance = FEET_APART
	fisher.add_child(fisher_figure)
	wake = BargeWake.new()
	wake.name = "Wake"
	add_child(wake)
	dress({})

# levels is upgrade id -> tiers bought
func dress(levels: Dictionary) -> void:
	max_speed = Upgrades.stat(levels, "engine", "speed", MAX_SPEED)
	accel = Upgrades.stat(levels, "engine", "accel", ACCEL)
	engine_level = Upgrades.level(levels, "engine")
	rhoda.dress(levels)

# rudder is -1 left to 1 right, throttle -1 astern to 1 ahead
func drive(rudder: float, throttle: float, delta: float) -> void:
	if not can_move:
		rudder = 0.0
		throttle = 0.0
	_rudder = rudder
	power = throttle
	var motion := BargeMotion.boat(velocity, heading, rudder, throttle, max_speed, accel, delta)
	var speed_was := velocity.dot(forward())
	var heading_was := heading
	_yaw_rate = angle_difference(heading, motion.heading) / delta if delta > 0.0 else 0.0
	velocity = motion.velocity
	heading = motion.heading
	var next := position + velocity * delta
	if next != position or not is_equal_approx(heading, heading_was):
		var settled := hull_shape.settle(next, heading, velocity, delta)
		_knock(-velocity.dot(settled.wall), settled.wall)
		position = settled.position
		heading = settled.heading
		velocity = settled.velocity
	_surge = (velocity.dot(forward()) - speed_was) / delta if delta > 0.0 else 0.0

func _knock(impact: float, wall: Vector3) -> void:
	if impact <= BUMP_SPEED:
		return
	var at := position - wall * BargeHull.RADIUS
	var share := clampf(impact / max_speed, 0.0, 1.0)
	if wake != null:
		wake.splash(at, share)
	bumped.emit(share, at)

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
	hull.rotation.x = sin(bob_time * 1.1 + 1.0) * 0.02 + _pose.pitch
	wake.update(clampf(speed / max_speed, 0.0, 1.0), delta)
	_pose_the_fisher(delta)

func _pose_the_fisher(_delta: float) -> void:
	pass

func forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

func light_cabin(daylight: float) -> void:
	cabin_lamp.light_energy = lerpf(CABIN_LAMP.x, CABIN_LAMP.y, daylight)

# How far on the tug's lamps are: 1, down to 0 as you fall asleep
func lamp_share() -> float:
	return clampf(cabin_lamp.light_energy / CABIN_LAMP.y, 0.0, 1.0) if visible else 0.0
