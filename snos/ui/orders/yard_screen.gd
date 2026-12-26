class_name YardScreen
extends Screen
## A closer look at one thing of the yard, with a list beside it: the parts of the excavator, or
## what has been brought home from every order.

const WIDE := 560.0

## The thing as BaseView calls it.
var what: StringName

var _title: String
var _note: String
var _lines: Array[Control] = []
var _end: String


func _init(thing: StringName, title: String, note: String, end := "") -> void:
	super()
	what = thing
	name = String(thing).to_pascal_case()
	_title = title
	_note = note
	_end = end
	cover = 0.0


static func excavator() -> YardScreen:
	Settings.change("seen_parts", Digger.count())
	var made := YardScreen.new(
		&"excavator",
		"Экскаватор",
		"Починено %d из %d" % [Digger.count(), Digger.PARTS.size()],
		"Части достаются за большие наряды в конце каждой карты. Соберём все, и он поедет."
	)
	for part: Dictionary in Digger.PARTS:
		var had := Digger.has(part.id)
		var said := "на месте" if had else ""
		if not had:
			var order := Career.find(part.order) if part.order else null
			said = "наряд № %d" % order.number if order else "впереди"
		made._add(part.title, said, had, part.line)
	return made


static func trophies() -> YardScreen:
	Settings.change("seen_trophies", Trophies.count())
	var made := YardScreen.new(
		&"trophies",
		"Трофеи",
		"Привезли %d из %d" % [Trophies.count(), Trophies.list().size()],
		"" if Trophies.count() else "Сдайте наряд, и с него сюда что-нибудь приедет."
	)
	for trophy: Dictionary in Trophies.list():
		var order := Career.find(trophy.order)
		var had := Trophies.has(trophy.order)
		made._add(
			trophy.title if had else "?",
			"" if had else "наряд № %d" % order.number,
			had,
			trophy.line if had else ""
		)
	return made


func _add(title: String, said: String, had: bool, line: String) -> void:
	var rows := column(-6.0)
	var mark := TickRow.Mark.DONE if had else TickRow.Mark.OPEN
	rows.add_child(TickRow.new(title, said, mark, true, 38.0))
	if line:
		var words := Look.label(line, &"Small")
		words.add_theme_font_size_override("font_size", 20)
		Look.tint(words, Look.DUST)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = WIDE - 40.0
		var inset := MarginContainer.new()
		inset.add_theme_constant_override("margin_left", 38)
		inset.add_child(words)
		rows.add_child(inset)
	_lines.append(rows)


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
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(scroll)
	var list := column(8.0)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(list)
	for line in _lines:
		list.add_child(line)
	if _end:
		var words := Look.label(_end, &"Small")
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = WIDE
		Look.tint(words, Look.BONE)
		rows.add_child(words)


func first() -> Control:
	return page.find_child("Back", true, false)
