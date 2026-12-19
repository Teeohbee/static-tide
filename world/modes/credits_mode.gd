class_name CreditsMode
extends WardMode
# The credits roll after the ending, over a drift across the ward; A, back or pause skips them

var _ending := false

func enter() -> void:
	_ending = false
	ward.story_music = "ending"
	ward.camera_rig.hold = true
	ward.credits.start()

func exit() -> void:
	ward.credits.visible = false

func process(delta: float, input: WardInput) -> void:
	if _ending:
		return
	ward.credits.advance(delta)
	ward.camera.global_transform = ward.camera.global_transform.interpolate_with(CreditsRoll.camera_at(ward.credits.elapsed), 1.0 - exp(-1.5 * delta))
	var skipped := ward.credits.elapsed >= CreditsRoll.SKIP_AFTER and (input.act_pressed or input.just_pressed("back") or input.just_pressed("pause"))
	if skipped or ward.credits.is_over():
		_ending = true
		ward.blink_to(_back_to_the_ward)

func _back_to_the_ward() -> void:
	ward.story_music = ""
	ward.camera_rig.hold = false
	ward._resume_free()
	ward.snap_camera()
