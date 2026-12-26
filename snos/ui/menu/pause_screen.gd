class_name PauseScreen
extends Screen
## The game stands still behind it: go on, begin again, or do something about the rest.

signal asked(what: StringName)

const WIDE := 640.0
const WAYS := [
	[&"restart", "Заново", "reset"],
	[&"tools", "Инструменты", "hammer"],
	[&"settings", "Настройки", "settings"],
	[&"menu", "В меню", "exit"],
]
## In an order everything that was bought goes along, so there are no tools to choose.
const ORDER_WAYS := [
	[&"restart", "Заново", "reset"],
	[&"brigade", "К нарядам", "back"],
	[&"settings", "Настройки", "settings"],
	[&"menu", "В меню", "exit"],
]

## In the yard of the brigade.
const BASE_WAYS := [
	[&"restart", "Починить всё", "reset"],
	[&"shop", "Магазин", "shop"],
	[&"settings", "Настройки", "settings"],
	[&"menu", "В меню", "exit"],
]

var _title: String
var _share := 0.0
var _foreman: Foreman
var _at_base := false
var _continue: Button


## `foreman` watches over the order that is being worked on, if there is one.
func _init(title := "", share := 0.0, foreman: Foreman = null, at_base := false) -> void:
	super()
	_at_base = at_base
	_title = title
	_share = share
	_foreman = foreman
	cover = 0.35


func _build() -> void:
	var plate := Panel.new()
	plate.add_theme_stylebox_override(
		"panel", Look.plate(Color(Look.INK, 0.92), Look.HAIRLINE, 0, 48)
	)
	plate.set_anchors_preset(PRESET_LEFT_WIDE)
	plate.offset_left = -BEYOND
	add_child(plate)
	move_child(page, -1)
	var rows := column(10.0)
	rows.custom_minimum_size.x = WIDE
	rows.size_flags_horizontal = SIZE_SHRINK_BEGIN
	page.add_child(rows)
	plate.offset_right = WIDE + 2.0 * Look.SIDE + Look.side_of(get_viewport())
	var words := column(-10.0)
	var note := "%s · РАЗРУШЕНО %d%%" % [_title.to_upper(), roundi(_share * 100)]
	if _foreman:
		note = "%s · %s" % [_foreman.order.heading(), _foreman.order.title.to_upper()]
	words.add_child(Look.label(note, &"Note"))
	words.add_child(Look.label("ПАУЗА", &"Title"))
	rows.add_child(words)
	if _foreman:
		rows.add_child(_lines_of_order())
	rows.add_child(spring())
	_continue = button("Продолжить", left.emit, &"Primary", "play")
	_continue.name = "Continue"
	_continue.custom_minimum_size.y = 104
	_continue.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_continue.add_theme_constant_override("h_separation", 22)
	_continue.size_flags_horizontal = SIZE_EXPAND_FILL
	var line := row(12.0)
	line.add_child(_continue)
	rows.add_child(line)
	if _foreman and _foreman.is_done():
		var hand_in := button("Сдать", asked.emit.bind(&"hand_in"), &"", "check")
		hand_in.name = "HandIn"
		hand_in.custom_minimum_size.x = 204
		line.add_child(hand_in)
		side_by_side(_continue, hand_in)
	var pairs := GridContainer.new()
	pairs.columns = 2
	pairs.add_theme_constant_override("h_separation", 12)
	pairs.add_theme_constant_override("v_separation", 10)
	rows.add_child(pairs)
	var ways := ORDER_WAYS if _foreman else BASE_WAYS if _at_base else WAYS
	for way: Array in ways:
		pairs.add_child(_way(way[0], way[1], way[2]))
	for i in range(1, pairs.get_child_count(), 2):
		side_by_side(pairs.get_child(i - 1), pairs.get_child(i))
	# Over to the other way of playing.
	if _foreman:
		rows.add_child(_way(&"open", "Открытая игра", "open"))
	elif _at_base:
		rows.add_child(_way(&"base", "Закончить прогулку", "back"))
	else:
		var next := Career.next()
		var title := "Бригада: наряд %d" % next.number if next else "Бригада"
		rows.add_child(_way(&"brigade", title, "brigade"))


func _way(what: StringName, words: String, icon: String) -> Button:
	var made := button(words, asked.emit.bind(what), &"", icon)
	made.name = String(what).to_pascal_case()
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.size_flags_horizontal = SIZE_EXPAND_FILL
	return made


## The order: what it asks for and how far it is.
func _lines_of_order() -> Control:
	var list := column(0.0)
	var checks: Array = [_foreman.goal]
	if _foreman.order.each == 0:
		checks += _foreman.bonuses
	for check: Check in checks:
		var said := check.count
		if check.state == Check.State.LOST:
			said = "не вышло"
		elif check.met():
			said = ""
		var mark := TickRow.of(check, _foreman.goal)
		list.add_child(TickRow.new(check.text(), said, mark, false, 36.0))
	return list


func first() -> Control:
	return _continue
