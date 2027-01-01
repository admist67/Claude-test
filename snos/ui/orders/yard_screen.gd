class_name YardScreen
extends Screen
## A closer look at one thing of the yard, with a list beside it: the parts of the excavator, what
## has been brought home from the orders, one wall for each place, or what was found in the houses.

signal asked(what: StringName)
## Another wall is told about: the camera has to go there.
signal turned(to: StringName)

const WIDE := 560.0
## What the scroll bar takes of a long list, with the gap beside it.
const BAR := 24.0

## The thing as BaseView calls it.
var what: StringName

var _title: String
var _note: String
var _end := Look.label("", &"Small")
var _list := column(8.0)
var _scroll := ScrollContainer.new()
var _tabs: Array[Button] = []
## There is a machine to take for a ride.
var _rides := false


func _init(thing: StringName, title: String, note: String) -> void:
	super()
	what = thing
	name = String(thing).to_pascal_case()
	_title = title
	_note = note
	cover = 0.0


static func excavator() -> YardScreen:
	Settings.change("seen_parts", Digger.count())
	var whole := Digger.is_whole()
	var parts := "Починено %d из %d" % [Digger.count(), Digger.PARTS.size()]
	var made := YardScreen.new(&"excavator", "Экскаватор", "Собран" if whole else parts)
	if Digger.drives():
		made._end.text = "Он ждёт у начала каждого наряда и на картах открытой игры."
	else:
		made._end.text = "С двигателем и гусеницей он поедет с вами на наряды. А пока есть прокатный."
	made._rides = true
	for part: Dictionary in Digger.PARTS:
		var had := Digger.has(part.id)
		var said := "на месте" if had else "наряд № %d" % Career.find(part.order).number
		made._add(part.title, said, had, part.mended if had else part.line, part.gives)
	return made


## Begins with the last wall where something hangs.
static func trophies() -> YardScreen:
	Settings.change("seen_trophies", Trophies.count())
	var note := "Привезли %d из %d" % [Trophies.count(), Trophies.list().size()]
	var made := YardScreen.new(&"trophies", "Трофеи", note)
	var from: District = null
	for place in District.all():
		if from == null or place.done_count():
			from = place
		made._add_tab(place)
	made._show_wall(from)
	return made


static func finds() -> YardScreen:
	Settings.change("seen_finds", Finds.count())
	var note := "Нашли %d из %d" % [Finds.count(), Finds.LIST.size()]
	var made := YardScreen.new(&"finds", "Находки", note)
	if Finds.count() == Finds.LIST.size():
		made._end.text = "Все дома. Чай теперь пьют под музыку."
	else:
		made._end.text = "Вещи спрятаны в домах. Найдите и не разбейте: она переедет к чайному столу."
	for find: Dictionary in Finds.LIST:
		var order := Finds.order_of(find)
		if Finds.has(find.id):
			made._add(find.title, "", true, find.line)
		elif Career.is_open(order) or Career.is_done(order):
			made._add("?", "наряд № %d" % order.number, false, find.hint)
		else:
			made._add("?", "впереди", false, "")
	return made


func _add_tab(place: District) -> void:
	var made := button(place.title, _turn_to.bind(place))
	made.name = String(place.map).to_pascal_case()
	made.toggle_mode = true
	made.size_flags_horizontal = SIZE_EXPAND_FILL
	made.add_theme_font_size_override("font_size", 32)
	_tabs.append(made)


func _turn_to(place: District) -> void:
	_show_wall(place)
	turned.emit(what)


## What came from one place; its wall is called as its map.
func _show_wall(place: District) -> void:
	what = place.map
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(District.all()[i] == place)
	for line in _list.get_children():
		_list.remove_child(line)
		line.queue_free()
	_scroll.scroll_vertical = 0
	for order in place.orders:
		var trophy := Trophies.from(order)
		if Trophies.has(order.id):
			_add(trophy.title, "", true, trophy.line)
		else:
			_add("?", "наряд № %d" % order.number, false, "")
	_end.text = ""
	if not place.is_open():
		_end.text = "Сюда позовут после наряда № %d." % Career.find(place.after).number
	elif place.done_count() < place.orders.size():
		_end.text = "С каждого наряда приезжает одна вещь. Латунный номер — все премии взяты."
	_end.visible = _end.text != ""


## `good` is what one has of it.
func _add(title: String, said: String, had: bool, line: String, good := "") -> void:
	var rows := column(-6.0)
	var mark := TickRow.Mark.DONE if had else TickRow.Mark.OPEN
	rows.add_child(TickRow.new(title, said, mark, true, 38.0))
	for told: String in [good, line]:
		if told == "":
			continue
		var words := Look.label(told, &"Small")
		words.add_theme_font_size_override("font_size", 20)
		Look.tint(words, Look.BONE if told == good else Look.DUST)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = WIDE - 40.0 - BAR
		var inset := MarginContainer.new()
		inset.add_theme_constant_override("margin_left", 38)
		inset.add_child(words)
		rows.add_child(inset)
	_list.add_child(rows)


func _build() -> void:
	var plate := Panel.new()
	plate.add_theme_stylebox_override(
		"panel", Look.plate(Color(Look.INK, 0.88), Look.HAIRLINE, 0, 48)
	)
	plate.set_anchors_preset(PRESET_LEFT_WIDE)
	plate.offset_left = -BEYOND
	plate.offset_right = WIDE + 2.0 * Look.SIDE + Look.side_of(get_viewport())
	add_child(plate)
	move_child(page, -1)
	var rows := column(14.0)
	rows.custom_minimum_size.x = WIDE
	rows.size_flags_horizontal = SIZE_SHRINK_BEGIN
	page.add_child(rows)
	rows.add_child(header(_title, _note))
	if _tabs:
		rows.add_child(_tab_row())
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(_scroll)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	var beside := MarginContainer.new()
	beside.size_flags_horizontal = SIZE_EXPAND_FILL
	beside.add_theme_constant_override("margin_right", int(BAR * 0.5))
	beside.add_child(_list)
	_scroll.add_child(beside)
	_end.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end.custom_minimum_size.x = WIDE
	_end.visible = _end.text != ""
	Look.tint(_end, Look.BONE)
	rows.add_child(_end)
	if _rides:
		var ride := button("Прокатиться", asked.emit.bind(&"ride"), &"Primary", "digger")
		ride.name = "Ride"
		ride.add_theme_font_size_override("font_size", 46)
		rows.add_child(ride)


func _tab_row() -> Control:
	var line := row(0.0)
	for tab in _tabs:
		line.add_child(tab)
	for i in range(1, _tabs.size()):
		side_by_side(_tabs[i - 1], _tabs[i])
	return line


func first() -> Control:
	return page.find_child("Back", true, false)
