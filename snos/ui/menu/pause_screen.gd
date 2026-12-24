class_name PauseScreen
extends Screen
## The game stands still behind it: go on, begin again, or do something about the rest.

signal asked(what: StringName)

const WIDE := 604.0
const WAYS := [
	[&"restart", "Заново", "reset"],
	[&"tools", "Инструменты", "hammer"],
	[&"settings", "Настройки", "settings"],
	[&"menu", "В меню", "exit"],
]

var _title: String
var _share := 0.0
var _continue: Button


func _init(title := "", share := 0.0) -> void:
	super()
	_title = title
	_share = share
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
	var rows := column(12.0)
	rows.custom_minimum_size.x = WIDE
	rows.size_flags_horizontal = SIZE_SHRINK_BEGIN
	page.add_child(rows)
	plate.offset_right = WIDE + 2.0 * Look.SIDE + Look.side_of(get_viewport())
	var words := column(-10.0)
	words.add_child(
		Look.label("%s · РАЗРУШЕНО %d%%" % [_title.to_upper(), roundi(_share * 100)], &"Note")
	)
	words.add_child(Look.label("ПАУЗА", &"Title"))
	rows.add_child(words)
	rows.add_child(spring())
	_continue = button("Продолжить", left.emit, &"Primary", "play")
	_continue.name = "Continue"
	_continue.custom_minimum_size.y = 112
	_continue.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_continue.add_theme_constant_override("h_separation", 22)
	rows.add_child(_continue)
	var pairs := GridContainer.new()
	pairs.columns = 2
	pairs.add_theme_constant_override("h_separation", 12)
	pairs.add_theme_constant_override("v_separation", 12)
	rows.add_child(pairs)
	for way: Array in WAYS:
		var made := button(way[1], asked.emit.bind(way[0]), &"", way[2])
		made.name = String(way[0]).to_pascal_case()
		made.alignment = HORIZONTAL_ALIGNMENT_LEFT
		made.size_flags_horizontal = SIZE_EXPAND_FILL
		pairs.add_child(made)


func first() -> Control:
	return _continue
