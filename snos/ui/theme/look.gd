class_name Look
extends RefCounted
## Colours, sizes and timing of the whole interface, see README.md next to this file.

const INK := Color(0.082, 0.063, 0.047)
const SOOT := Color(0.145, 0.110, 0.084)
const BONE := Color(0.957, 0.910, 0.831)
const DUST := Color(0.760, 0.690, 0.600)
const ORANGE := Color(1.0, 0.482, 0.110)
const EMBER := Color(0.835, 0.345, 0.031)
const HAIRLINE := Color(0.957, 0.910, 0.831, 0.20)
## Ink over a bright picture: dark enough for bone and dust to be read anywhere.
const PLATE := Color(0.082, 0.063, 0.047, 0.86)

## Least height of what a thumb should hit.
const TOUCH := 84.0
const GAP := 16.0
const EDGE := 36.0
const SIDE := 48.0
const CUT := 22.0

const FAST := 0.16
const SOFT := 0.24

const HEAD := preload("res://ui/theme/head.tres")
const TEXT := preload("res://ui/theme/text.tres")
const NOTE := preload("res://ui/theme/note.tres")

## A cutout for pictures and tests on a screen without one.
static var pretended_cutout := 0.0


## The interface keeps its pace while the game is slow or stands still.
static func motion(node: Node) -> Tween:
	var tween := node.create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	return tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## `kind` is one of the label variations of the theme: Title, Name, Body, Small, Note.
static func label(text: String, kind := &"Body") -> Label:
	var node := Label.new()
	node.text = text
	node.theme_type_variation = kind
	return node


## Colours a label or a button against its theme.
static func tint(node: Control, color: Color) -> void:
	node.add_theme_color_override("font_color", color)


## A plate with the cut corner.
static func plate(fill: Color, border := Color.TRANSPARENT, width := 0, cut := CUT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.corner_radius_bottom_right = int(cut)
	box.corner_detail = 1
	return box


## How far from both sides of the screen everything has to stay, in units of the view: the camera
## cutout may be on either side.
static func side_of(view: Viewport) -> float:
	var screen := Vector2(DisplayServer.window_get_size())
	var cutout := pretended_cutout
	if OS.get_name() == "Android" and screen.x > 0.0:
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var to_view := view.get_visible_rect().size.x / screen.x
		cutout = maxf(safe.position.x, screen.x - safe.end.x) * to_view
	return cutout
