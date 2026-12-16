class_name TerminalStyle
extends RefCounted
# The terminal's look, and only the terminal's (docs/spec.md, Presentation): green phosphor on near black, IBM Plex
# Mono, one-pixel borders. The world and its UI keep the film-title look in ui/ui_kit.gd; the two never mix on one
# screen element. Ported from Deadcast's DeckStyle (palette and sizes unchanged), trimmed to what the terminal uses.

const FONT_PATH := "res://terminal/fonts/IBMPlexMono-Regular.otf"

const BACKGROUND := Color("#050806")
const PANEL := Color("#070c09")
const BORDER := Color("#16251d")
const GREEN := Color("#22c55e")  # Active, chosen
const DIM := Color("#6b8f7a")  # Secondary text; clears 4.5:1 on the panel
const AMBER := Color("#f59e0b")  # Warnings
const RED := Color("#ef4444")  # Critical
const TEXT := Color("#d1d5db")  # Bright values

const SIZE_VALUE := 22  # Headline readouts
const SIZE_BODY := 18  # Labels and instructions
const SIZE_AMBIENT := 16  # Telemetry, chrome, captions: the smallest type, 16 px on the Deck

static var _theme: Theme = null

static func get_theme() -> Theme:
	if _theme != null:
		return _theme
	var font := load(FONT_PATH) as FontFile
	_theme = Theme.new()
	_theme.set_font("font", "Label", font)
	_theme.set_font("normal_font", "RichTextLabel", font)
	_theme.set_color("font_color", "Label", TEXT)
	_theme.set_color("default_color", "RichTextLabel", TEXT)
	return _theme

static func panel_style(active := false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = GREEN if active else BORDER
	style.set_border_width_all(1)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 12
	style.content_margin_bottom = 8
	return style

# Where the pad's focus is: bright and a pixel thicker than any border, so focus never reads as a plain border
static func focus_style() -> StyleBoxFlat:
	var style := panel_style()
	style.border_color = TEXT
	style.set_border_width_all(2)
	return style

static func apply_label(label: Label, color: Color, font_size: int = SIZE_BODY) -> void:
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
