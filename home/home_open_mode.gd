class_name HomeOpenMode
extends ZoneMode
# A new game's opening: in low from the sea at dusk, the title card, then Rui hails you. A, back or pause skips it.

const SECONDS := 9.0  # The card brings it to about twelve
const SKIP_AFTER := 0.3
const CARD_TITLE := "SALTLIGHT WARD"
const CARD_SUB := "塩光区  //  DAY 01  //  18:00"

var elapsed := 0.0
var is_cut_short := false
var _ending := false

func enter() -> void:
	elapsed = 0.0
	is_cut_short = false
	_ending = false
	zone.camera_rig.hold = true
	zone.camera.global_transform = zone.cold_open_view(0.0)

func process(delta: float, input: WardInput) -> void:
	if _ending:
		return
	elapsed += delta
	zone.camera.global_transform = zone.cold_open_view(elapsed)
	var skipped := elapsed >= SKIP_AFTER and (input.act_pressed or input.just_pressed("back") or input.just_pressed("pause"))
	if skipped or elapsed >= SECONDS:
		is_cut_short = elapsed < SECONDS
		_ending = true
		zone.fx.cut(_meet_rui, CARD_TITLE, CARD_SUB, 1.4)

func _meet_rui() -> void:
	zone.camera.global_transform = zone.hail_view()
	zone.play_dialogue(zone.hail(), zone.after_cold_open)
