class_name Logo
extends Control
## The name of the game, drawn letter by letter: the last one is being pulled down and leans.

const LETTERS := "СНОС"
const SIZE := 292
const GAP := 7.0
const LEAN := 0.17
## Leaning over it leaves a hole behind it, so it stands closer.
const CLOSER := 16.0
## Of the height of the type: how high its capitals are.
const CAPS := 0.735

var _lean := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var width := -GAP
	for letter in LETTERS:
		width += _wide(letter) + GAP
	custom_minimum_size = Vector2(width + SIZE * 0.1, SIZE * CAPS)


## Lets the last letter tip over, right now or after a moment.
func topple(delay := 0.0) -> void:
	_lean = 0.0
	queue_redraw()
	var motion := Look.motion(self)
	motion.tween_interval(delay)
	motion.set_trans(Tween.TRANS_BOUNCE)
	motion.tween_method(_tilt, 0.0, LEAN, 0.7)


func _tilt(angle: float) -> void:
	_lean = angle
	queue_redraw()


static func _wide(letter: String) -> float:
	return Look.HEAD.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x


func _draw() -> void:
	var foot := SIZE * CAPS
	var x := 0.0
	for i in LETTERS.length():
		var wide := _wide(LETTERS[i])
		var last := i == LETTERS.length() - 1
		if last:
			# It turns round its lower right corner, like everything that falls over.
			draw_set_transform(Vector2(x + wide - CLOSER * _lean / LEAN, foot), _lean)
			_letter(LETTERS[i], Vector2(-wide, 0.0), Look.ORANGE)
			draw_set_transform(Vector2.ZERO)
		else:
			_letter(LETTERS[i], Vector2(x, foot), Look.BONE)
		x += wide + GAP


func _letter(letter: String, at: Vector2, color: Color) -> void:
	draw_string(Look.HEAD, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, color)
