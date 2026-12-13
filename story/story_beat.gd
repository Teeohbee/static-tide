class_name StoryBeat
extends RefCounted
# One moment of the story: the lines to show, and what it changes (StoryEffect), which GameState applies

var lines: Array = []  # [{who, text}]
var effects: Array = []  # StoryEffect dictionaries

func _init(beat_lines: Array = [], beat_effects: Array = []) -> void:
	lines = beat_lines
	effects = beat_effects

func is_empty() -> bool:
	return lines.is_empty()
