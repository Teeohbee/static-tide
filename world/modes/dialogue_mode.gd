class_name DialogueMode
extends WardMode
# Someone talking: act shows the rest of the line, then the next one

func process(_delta: float, input: WardInput) -> void:
	if input.act_pressed:
		ward.dialogue.advance()
