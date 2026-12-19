class_name ColdOpenMode
extends WardMode
# A new game's cold open (ColdOpen): the drift along the flooded canal with the seawall's log, skippable with A,
# back or pause. It ends in a cut to dusk and Rui's hail; the controls come back on her last line.

var elapsed := 0.0
var _ending := false
var _hour := 0.0

func enter() -> void:
	elapsed = 0.0
	_ending = false
	_hour = GameState.hour
	GameState.hour = ColdOpen.NIGHT_HOUR
	ward._apply_time_of_day(true)
	ward.apply_weather_look(ColdOpen.WEATHER)
	ward.barge.visible = false
	ward.barge.can_move = false
	ward.camera_rig.hold = true
	ward.cold_open_log.clear()
	ward.cold_open_log.visible = true
	ward.camera.global_transform = ColdOpen.camera_at(0.0)

func process(delta: float, input: WardInput) -> void:
	if _ending:
		return
	elapsed += delta
	ward.camera.global_transform = ColdOpen.camera_at(elapsed)
	ward.cold_open_log.show_lines(ColdOpen.lines_at(elapsed))
	var skipped := elapsed >= ColdOpen.SKIP_AFTER and (input.act_pressed or input.just_pressed("back") or input.just_pressed("pause"))
	if skipped or elapsed >= ColdOpen.SECONDS:
		_ending = true
		ward.fx.cut(_to_dusk, ColdOpen.CARD_TITLE, ColdOpen.CARD_SUB, 1.4)

func _to_dusk() -> void:
	ward.cold_open_log.visible = false
	GameState.hour = _hour
	ward._apply_time_of_day(true)
	ward._apply_weather()
	ward.barge.visible = true
	ward.shore.place_rui(true)
	ward.camera.global_transform = ColdOpen.stall_shot(ward.shore.rui_stall)
	GameState.set_flag("cold_open_seen")
	ward.play_dialogue(ColdOpen.hail(), ward.after_cold_open)
