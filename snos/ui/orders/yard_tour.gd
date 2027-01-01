class_name YardTour
extends Screen
## A walk round the yard of the brigade: goes from thing to thing and says in a few words what each
## is for. The same page tells of a new part of the excavator.

signal asked(what: StringName)
## The camera has to go to this thing now; &"" is the whole yard.
signal turned(to: StringName)

const WIDE := 540.0
const ON := Vector2(236, 92)
const PIP := Vector2(34, 7)
## Views of BaseLayout.VIEWS and what is said there.
const WELCOME: Array[Dictionary] = [
	{
		"view": &"",
		"title": "Это ваша база",
		"text": "Двор бригады. Здесь собирается всё, что вы заработали на нарядах.",
	},
	{
		"view": &"orders",
		"title": "Наряды",
		"text":
		"Наряд — это одно задание: что снести и за сколько. За него платят, и открывается следующий.",
	},
	{
		"view": &"tools",
		"title": "Инструменты",
		"text":
		"На эти деньги покупайте инструменты и доработки к ним. Мелом обведено то, чего ещё нет.",
	},
	{
		"view": &"excavator",
		"title": "Экскаватор",
		"text": "Большие наряды приносят к нему части. Почините гусеницу, и он поедет с вами.",
	},
	{
		"view": &"village",
		"title": "Трофеи и находки",
		"text":
		"С каждого наряда сюда приезжает вещь. А в домах спрятаны находки: их можно вынести.",
	},
	{
		"view": &"range",
		"title": "Полигон",
		"text": "Стены, которые не жалко. Любой инструмент можно испытать тут до покупки.",
	},
]

var _steps: Array[Dictionary] = []
var _at := 0
var _offers_ride := false
var _title := Look.label("", &"Name")
var _text := Look.label("", &"Body")
var _pips := Control.new()
var _next: Button
var _plate := PanelContainer.new()


func _init(steps: Array[Dictionary]) -> void:
	super()
	_steps = steps
	name = "Tour"
	cover = 0.0


static func welcome() -> YardTour:
	var steps := WELCOME.duplicate(true)
	for step in steps:
		if step.view == &"excavator" and Digger.drives():
			step.text = "Большие наряды приносят к нему части. Он ждёт вас у начала каждого наряда."
	return YardTour.new(steps)


## The part that has just come home.
static func news(part: Dictionary) -> YardTour:
	var step := {
		"view": &"excavator",
		"title": "%s на месте" % part.title,
		"text": "%s. %s." % [(part.mended as String).trim_suffix("."), part.gives],
	}
	if Digger.is_whole():
		step.text = part.gives + ". Экскаватор собран!"
	elif part.id == &"track":
		step.text = "Экскаватор поехал! Теперь он ждёт вас у начала каждого наряда: садитесь и ломайте."
	var made := YardTour.new([step])
	made._offers_ride = Digger.drives()
	return made


func _build() -> void:
	var rows := column(0.0)
	page.add_child(rows)
	rows.add_child(spring())
	_plate.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_plate.custom_minimum_size.x = WIDE
	var skin := Look.plate(Color(Look.INK, 0.90), Look.HAIRLINE, 2, 33)
	skin.set_content_margin_all(26)
	skin.content_margin_top = 14
	_plate.add_theme_stylebox_override("panel", skin)
	rows.add_child(_plate)
	var inner := column(10.0)
	_plate.add_child(inner)
	inner.add_child(_title)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(WIDE - 52.0, 150)
	inner.add_child(_text)
	_pips.custom_minimum_size = Vector2(_steps.size() * (PIP.x + 8.0), PIP.y + 8.0)
	_pips.draw.connect(_draw_pips)
	inner.add_child(_pips)
	var line := row()
	line.custom_minimum_size.y = ON.y
	inner.add_child(line)
	var aside := button("Прокатиться" if _offers_ride else "Пропустить", _step_aside)
	aside.name = "Aside"
	aside.visible = _offers_ride or _steps.size() > 1
	line.add_child(aside)
	_next = button("Дальше", _go_on, &"Primary")
	_next.name = "Next"
	_next.add_theme_font_size_override("font_size", 46)
	line.add_child(_next)
	for made: Button in [aside, _next]:
		made.custom_minimum_size = ON
		made.size_flags_horizontal = SIZE_EXPAND_FILL
	side_by_side(aside, _next)
	_tell()


func first() -> Control:
	return _next


func _step_aside() -> void:
	if _offers_ride:
		asked.emit(&"ride")
	else:
		left.emit()


func _go_on() -> void:
	if _at == _steps.size() - 1:
		left.emit()
		return
	_at += 1
	_tell()
	turned.emit(_steps[_at].view)
	_plate.modulate.a = 0.0
	Look.motion(_plate).tween_property(_plate, "modulate:a", 1.0, Look.SOFT)


func view() -> StringName:
	return _steps[_at].view


func _tell() -> void:
	_title.text = (_steps[_at].title as String).to_upper()
	_text.text = _steps[_at].text
	_next.text = "ДАЛЬШЕ" if _at < _steps.size() - 1 else "ПОНЯТНО"
	_pips.queue_redraw()


func _draw_pips() -> void:
	if _steps.size() < 2:
		return
	for i in _steps.size():
		var box := Rect2(Vector2(i * (PIP.x + 8.0), 0), PIP)
		_pips.draw_rect(box, Look.ORANGE if i <= _at else Color(Look.BONE, 0.25))
