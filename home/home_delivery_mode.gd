class_name HomeDeliveryMode
extends ZoneMode
# A drone sets each thing ordered down on RHODA, one after another. A, back or pause lands it, then moves on.

const FLIES_IN := 1.3  # Seconds
const LOOKS_FOR := 2.0
const COMES_FROM := Vector3(-3.5, 3.2, -4.0)
const GOES_TO := Vector3(3.0, 5.0, -5.0)

var elapsed := 0.0
var drone: ParcelDrone
var _spot := Vector3.ZERO
var _moving_on := false
var _home: Home

func _init(home: Home) -> void:
	super(home)
	_home = home

func enter() -> void:
	zone.camera_rig.hold = true
	drone = ParcelDrone.new()
	_home.add_child(drone)
	_send_the_next()

func exit() -> void:
	zone.camera_rig.hold = false
	_home.orders_due.clear()
	drone.queue_free()
	drone = null

func has_landed() -> bool:
	return elapsed >= FLIES_IN

func _send_the_next() -> void:
	elapsed = 0.0
	_moving_on = false
	drone.parcel.visible = true
	_spot = Home.on_the_tug(RooftopPlan.ORDERS[_home.orders_due[0]][0])
	zone.camera.global_transform = Home.order_view(_home.orders_due[0])
	_fly()

func process(delta: float, input: WardInput) -> void:
	if _moving_on:
		return
	var is_skipping := input.act_pressed or input.just_pressed("back") or input.just_pressed("pause")
	var had_landed := has_landed()
	elapsed += delta
	if is_skipping and not had_landed:
		elapsed = maxf(elapsed, FLIES_IN)
	_fly()
	if has_landed() and not had_landed:
		_set_it_down()
	elif elapsed > FLIES_IN + LOOKS_FOR or (is_skipping and had_landed):
		_moving_on = true
		zone.blink_to(_move_on)

func _set_it_down() -> void:
	_home.orders_due.pop_front()
	_home.fit_the_tug()
	drone.parcel.visible = false
	Audio.play_cue("drone_drops")
	Haptics.play("drone_drops")

func _move_on() -> void:
	if _home.orders_due.is_empty():
		_home.back_on_the_roof()
	else:
		_send_the_next()

func _fly() -> void:
	var hovers := _spot + Vector3(0, ParcelDrone.HANGS, 0)
	var coming := 1.0 - ease(clampf(elapsed / FLIES_IN, 0.0, 1.0), 0.35)
	var going := ease(clampf((elapsed - FLIES_IN) / LOOKS_FOR, 0.0, 1.0), 2.0)
	drone.position = hovers + COMES_FROM * coming + GOES_TO * going
	drone.rotation.x = -0.25 * coming - 0.2 * going
