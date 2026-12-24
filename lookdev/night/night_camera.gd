class_name NightCamera
extends CameraRig
# The game's sailing shot, kept out of NightMap's buildings instead of the ward's. In a swell it follows the tug late.

const ROOM := 1.6
const HEAVES := 0.55  # Share of the tug's rise and fall
const DIPS := 0.30
const ROLLS := 0.28
const DRY := 1.6  # Metres kept over the water
const EFFECTS: Array[float] = [1.0, 0.5, 0.0]  # GameSettings.EFFECTS_*

var map: NightMap
var steadiness := 1.0
var _heave := 0.0
var _pitch := 0.0
var _roll := 0.0

func _init(rig_camera: Camera3D, rig_barge: Barge, night_map: NightMap) -> void:
	super(rig_camera, rig_barge, null, null)
	map = night_map

func update(delta: float, shot: Shot) -> void:
	var tug := barge as NightBarge
	var amount := steadiness if tug.weather.has("camera") else 0.0
	var late := 1.0 - exp(-2.6 * delta)
	_heave = lerpf(_heave, tug.heave * HEAVES * amount, late)
	_pitch = lerpf(_pitch, tug.pitch * DIPS * amount, late)
	_roll = lerpf(_roll, tug.roll * ROLLS * amount, late)
	super(delta, shot)

func _sail_target() -> Transform3D:
	var turn := Basis(Vector3.UP, yaw + swing) * Basis(Vector3.RIGHT, -tilt)
	var pivot := barge.position + SAIL_PIVOT + Vector3(0, _heave, 0)
	var astern := turn * (SAIL_OFFSET - SAIL_PIVOT)
	var above := pivot + Vector3(0, astern.y, 0)
	var eye := pull_in(above, pivot + astern, func(p: Vector3) -> bool: return map.clearance(Vector2(p.x, p.z), true) > ROOM)
	eye.y += (1.0 - eye.distance_to(above) / Vector2(astern.x, astern.z).length()) * 1.2
	var sea := (barge as NightBarge).sea
	eye.y = maxf(eye.y, sea.height(Vector2(eye.x, eye.z)) + DRY)
	var ahead := barge.velocity / maxf(barge.max_speed, 0.01) * LOOK_AHEAD
	var focus := pivot + turn * (SAIL_FOCUS - SAIL_PIVOT) + ahead.limit_length(LOOK_AHEAD)
	return Transform3D(Basis.looking_at(focus - eye) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.BACK, _roll), eye)
