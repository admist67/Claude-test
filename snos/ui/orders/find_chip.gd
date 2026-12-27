class_name FindChip
extends Control
## A strip under the plate of the order: how near a hidden thing is, in a word and five marks, and
## what has become of it.

const HIGH := 40.0
const PLATE := 0.76
const WORDS: Array[String] = ["холодно", "прохладно", "теплее", "горячо", "совсем рядом"]
const LETTERS := 22
const PAD := 12.0
const ICON := 26.0
## The marks: how wide, how far apart.
const MARK := 14.0
const APART := 5.0
## Seconds for which news stay.
const NEWS := 6.0

## 0 for nothing near, then from 1, cold, to as many as there are words.
var step := 0

var _news := ""
var _left := 0.0
var _shines := false
var _icon: Texture2D = preload("res://ui/icons/find.svg")


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(OrderPlate.WIDE, HIGH)
	hush()


func hush() -> void:
	step = 0
	_left = 0.0
	_show()


func feel(warm: int) -> void:
	if warm == step:
		return
	if warm > step and step > 0:
		Feel.play(self, &"tick")
		Settings.buzz(12, 0.35)
	step = warm
	_show()


## Something else than how near it is, for so many seconds.
func tell(news: String, seconds := NEWS, shines := false) -> void:
	var same := news == _news and _left > 0.0
	_news = news
	_left = seconds
	_shines = shines
	if not same:
		_show()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta / Engine.time_scale
		if _left <= 0.0:
			_show()


func _show() -> void:
	visible = step > 0 or _left > 0.0
	set_process(_left > 0.0)
	queue_redraw()


func _draw() -> void:
	var has_news := _left > 0.0
	var text := _news if has_news else "Находка: " + WORDS[step - 1]
	var marks := 0.0 if has_news else WORDS.size() * (MARK + APART) + PAD - APART
	var room := size.x - PAD * 3.0 - ICON - marks
	var wide := Look.TEXT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x
	var high := mini(LETTERS, floori(LETTERS * room / wide))
	wide = Look.TEXT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
	var full := PAD * 3.0 + ICON + wide + marks
	var box := Rect2(roundf((size.x - full) * 0.5), 0, roundf(full), HIGH)
	var bright := has_news and _shines
	var ink := Look.INK if bright else Look.BONE
	draw_rect(box, Look.ORANGE if bright else Color(Look.INK, PLATE))
	var x := box.position.x + PAD
	var hot := ink if has_news else _color(step)
	draw_texture_rect(_icon, Rect2(x, (HIGH - ICON) * 0.5, ICON, ICON), false, hot)
	x += ICON + PAD
	draw_string(Look.TEXT, Vector2(x, 28), text, HORIZONTAL_ALIGNMENT_LEFT, -1, high, ink)
	if not has_news:
		_draw_marks(x + wide + PAD)


func _draw_marks(x: float) -> void:
	for i in WORDS.size():
		var tall := 8.0 + i * 3.0
		var mark := Rect2(x + i * (MARK + APART), HIGH - 10.0 - tall, MARK, tall)
		draw_rect(mark, _color(step) if i < step else Color(Look.BONE, 0.2))


static func _color(warm: int) -> Color:
	return Look.DUST.lerp(Look.ORANGE, (warm - 1.0) / (WORDS.size() - 1.0))
