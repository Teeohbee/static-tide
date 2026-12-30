class_name NightCamera
extends CameraRig
# The sailing shot, kept out of NightMap's buildings. In a swell it follows the tug late.

const SAIL_OFFSET := Vector3(0, 6.0, 13.0)  # Behind and above the barge, turned with it
const SAIL_FOCUS := Vector3(0, 4.6, -12.0)  # Far up the canal and at head height, so a third of the frame is facades and sky
const SAIL_PIVOT := Vector3(0, 3.0, 0)
const LOOK_AHEAD := 3.0  # Metres the sail shot looks ahead of the barge at top speed
const ROOM := 1.6
const HEAVES := 0.55  # Share of the tug's rise and fall
const DIPS := 0.30
const ROLLS := 0.28
const DRY := 1.6  # Metres kept over the water

var map: NightMap
var steadiness := 1.0
var _heave := 0.0
var _pitch := 0.0
var _roll := 0.0

func _init(rig_camera: Camera3D, rig_barge: Barge, night_map: NightMap) -> void:
	super(rig_camera, rig_barge, null)
	map = night_map

func update(delta: float, shot: Shot) -> void:
	var tug := barge as NightTug
	var late := 1.0 - exp(-2.6 * delta)
	_heave = lerpf(_heave, tug.heave * HEAVES * steadiness, late)
	_pitch = lerpf(_pitch, tug.pitch * DIPS * steadiness, late)
	_roll = lerpf(_roll, tug.roll * ROLLS * steadiness, late)
	super(delta, shot)

func _target(_shot: Shot) -> Transform3D:
	var turn := Basis(Vector3.UP, yaw + swing) * Basis(Vector3.RIGHT, -tilt)
	var pivot := barge.position + SAIL_PIVOT + Vector3(0, _heave, 0)
	var astern := turn * (SAIL_OFFSET - SAIL_PIVOT)
	var above := pivot + Vector3(0, astern.y, 0)
	var eye := pull_in(above, pivot + astern, func(p: Vector3) -> bool: return map.clearance(Vector2(p.x, p.z), true) > ROOM)
	eye.y += (1.0 - eye.distance_to(above) / Vector2(astern.x, astern.z).length()) * 1.2
	var sea := (barge as NightTug).sea
	eye.y = maxf(eye.y, sea.height(Vector2(eye.x, eye.z)) + DRY)
	var ahead := barge.velocity / maxf(barge.max_speed, 0.01) * LOOK_AHEAD
	var focus := pivot + turn * (SAIL_FOCUS - SAIL_PIVOT) + ahead.limit_length(LOOK_AHEAD)
	return Transform3D(Basis.looking_at(focus - eye) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.BACK, _roll), eye)
