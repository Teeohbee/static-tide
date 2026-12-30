class_name HomeMusic
extends RefCounted
# Which piece of music Home has got to (Music plays it): the title, and the opening, which can be cut short

enum Place { TITLE, OPENING, CARD, HOME, AWAY }  # AWAY while she's setting off or coming in

const RISES := {"opening_end": 0.03}  # Seconds
const FALLS := {"title": 1.0, "opening": 0.3}
const FALLS_OTHERWISE := 1.5

var piece := ""

# Call it every frame. is_sounding is whether any music still is, so nothing cuts in on something ringing out
func step(place: Place, _delta: float, is_sounding: bool) -> String:
	match place:
		Place.TITLE:
			piece = "title"
		Place.OPENING:
			piece = "opening"
		Place.CARD:
			piece = "opening_end"
		Place.HOME:
			if piece == "title" or not is_sounding:
				piece = ""
		Place.AWAY:
			piece = ""
	return piece

static func falls_in(was: String) -> float:
	return FALLS.get(was, FALLS_OTHERWISE)
