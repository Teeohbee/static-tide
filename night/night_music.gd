class_name NightMusic
extends RefCounted
# Which piece of music the night has got to (Music plays it): heading out. It plays once

const HEADING_OUT_LASTS := 66.0
const FALLS_OTHERWISE := 1.5  # Seconds

var piece := "heading_out"

var _left := HEADING_OUT_LASTS  # Seconds of what's playing

# Call it every frame the night isn't held
func step(night: HaulNight, delta: float) -> String:
	_left -= delta
	if _left <= 0.0 or night.stage != HaulNight.Stage.SAILING or night.is_homeward:
		piece = ""
	return piece
