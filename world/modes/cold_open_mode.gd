class_name ColdOpenMode
extends ZoneMode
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
	zone._apply_time_of_day(true)
	zone.apply_weather_look(ColdOpen.WEATHER)
	zone.barge.visible = false
	zone.barge.can_move = false
	zone.camera_rig.hold = true
	zone.cold_open_log.clear()
	zone.cold_open_log.visible = true
	zone.camera.global_transform = zone.cold_open_view(0.0)

func process(delta: float, input: WardInput) -> void:
	if _ending:
		return
	elapsed += delta
	zone.camera.global_transform = zone.cold_open_view(elapsed)
	zone.cold_open_log.show_lines(ColdOpen.lines_at(elapsed))
	var skipped := elapsed >= ColdOpen.SKIP_AFTER and (input.act_pressed or input.just_pressed("back") or input.just_pressed("pause"))
	if skipped or elapsed >= ColdOpen.SECONDS:
		_ending = true
		zone.fx.cut(_to_dusk, ColdOpen.CARD_TITLE, ColdOpen.CARD_SUB, 1.4)

func _to_dusk() -> void:
	zone.cold_open_log.visible = false
	GameState.hour = _hour
	zone._apply_time_of_day(true)
	zone._apply_weather()
	zone.barge.visible = true
	zone._settle_people()
	zone.camera.global_transform = zone.hail_view()
	GameState.set_flag("cold_open_seen")
	zone.play_dialogue(zone.hail(), zone.after_cold_open)
