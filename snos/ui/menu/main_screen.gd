class_name MainScreen
extends Screen
## The first page: the name, the two ways to play and the few things around them.

signal asked(what: StringName)

const BIG := 148.0
## The two ways in take this much of the width, or all there is.
const WAYS := 1028.0

var _ways: Control
var _brigade: Button
var _next := Look.label("", &"Small")
var _all := Look.label("Все карты и инструменты сразу", &"Small")
var _logo := Logo.new()


func _build() -> void:
	cover = 0.0
	add_child(_scrim())
	move_child(page, -1)
	var rows := column(0.0)
	page.add_child(rows)
	rows.add_child(_caption())
	rows.add_child(_gap(16))
	rows.add_child(_logo)
	rows.add_child(_gap(12))
	rows.add_child(Look.label("Песочница разрушений", &"Body"))
	rows.add_child(spring())
	_ways = _way_in()
	_ways.size_flags_horizontal = SIZE_SHRINK_BEGIN
	rows.add_child(_ways)
	rows.add_child(_gap(16))
	rows.add_child(_others())
	_logo.topple(0.5)


func first() -> Control:
	return _brigade


func refresh() -> void:
	_next.text = Advice.next_step()


func _keep_off_the_edges() -> void:
	super()
	var free := get_viewport().get_visible_rect().size.x
	free -= 2.0 * (Look.SIDE + Look.side_of(get_viewport()))
	_ways.custom_minimum_size.x = minf(WAYS, free)


## Darkens the side where the words stand; the evening stays untouched on the other.
func _scrim() -> TextureRect:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	fade.colors = PackedColorArray(
		[Color(Look.INK, 0.86), Color(Look.INK, 0.58), Color(Look.INK, 0.0)]
	)
	var across := GradientTexture2D.new()
	across.gradient = fade
	across.height = 4
	var scrim := TextureRect.new()
	scrim.texture = across
	scrim.set_anchors_preset(PRESET_LEFT_WIDE)
	scrim.anchor_right = 0.62
	scrim.offset_left = -BEYOND
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.mouse_filter = MOUSE_FILTER_IGNORE
	return scrim


func _caption() -> Control:
	var line := row(18.0)
	line.add_child(Look.label("НАРЯД НА СНОС", &"Note"))
	var hair := VSeparator.new()
	line.add_child(hair)
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	line.add_child(Look.label("ВЕРСИЯ %s" % version, &"Note"))
	return line


func _way_in() -> Control:
	var line := row()
	_brigade = _big("Бригада", &"brigade", _next, true)
	line.add_child(_brigade)
	line.add_child(_big("Открытая игра", &"play", _all, false))
	return line


## A button with a line below its name.
func _big(title: String, what: StringName, small: Label, primary: bool) -> Button:
	var made := button("", asked.emit.bind(what), &"Primary" if primary else &"")
	made.name = String(what).to_pascal_case()
	made.custom_minimum_size = Vector2(0, BIG)
	made.size_flags_horizontal = SIZE_EXPAND_FILL
	made.size_flags_stretch_ratio = 1.24 if primary else 1.0
	var words := column(-4.0)
	words.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	words.offset_left = 128 if primary else 28
	words.offset_right = -24
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_of := Look.label(title.to_upper(), &"Name")
	name_of.add_theme_font_size_override("font_size", 64 if primary else 54)
	name_of.clip_text = true
	small.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if primary:
		Look.tint(name_of, Look.INK)
		Look.tint(small, Look.INK)
	words.add_child(name_of)
	words.add_child(small)
	made.add_child(words)
	if primary:
		var icon := TextureRect.new()
		icon.texture = load("res://ui/icons/play.svg")
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.modulate = Look.INK
		icon.position = Vector2(42, BIG * 0.5 - 29)
		icon.size = Vector2(58, 58)
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		made.add_child(icon)
	return made


func _others() -> Control:
	var line := row()
	for one: Array in [
		[&"settings", "Настройки", "settings"],
		[&"exit", "Выход", "exit"],
	]:
		var made := button(one[1], asked.emit.bind(one[0]), &"", one[2])
		made.name = String(one[0]).capitalize()
		line.add_child(made)
	side_by_side(line.get_child(0), line.get_child(1))
	return line


static func _gap(height: float) -> Control:
	var made := Control.new()
	made.custom_minimum_size.y = height
	made.mouse_filter = MOUSE_FILTER_IGNORE
	return made
