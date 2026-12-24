class_name MainScreen
extends Screen
## The first page: the name, the way into the game and the few things around it.

signal asked(what: StringName)

const PLAY_SIZE := Vector2(344, 128)
const LAST_WIDTH := 300.0
const LAST_SIDE := 28.0

var _play: Button
var _last: Button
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
	rows.add_child(_way_in())
	rows.add_child(_gap(16))
	rows.add_child(_others())
	_logo.topple(0.5)


func first() -> Control:
	return _play


func refresh() -> void:
	var map := Settings.last_map()
	_last.visible = map != null
	if map:
		(_last.get_node("Words/Name") as Label).text = map.title.to_upper()
		var words: Control = _last.get_node("Words")
		var wide := words.get_combined_minimum_size().x + 2.0 * LAST_SIDE
		_last.custom_minimum_size.x = maxf(LAST_WIDTH, wide)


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
	_play = button("Играть", asked.emit.bind(&"play"), &"Primary", "play")
	_play.name = "Play"
	_play.custom_minimum_size = PLAY_SIZE
	_play.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_play.add_theme_constant_override("h_separation", 22)
	line.add_child(_play)
	_last = button("", asked.emit.bind(&"last"))
	_last.name = "Last"
	_last.custom_minimum_size = Vector2(LAST_WIDTH, PLAY_SIZE.y)
	var words := column(-4.0)
	words.name = "Words"
	words.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	words.offset_left = LAST_SIDE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Look.label("СНОВА НА ОБЪЕКТ", &"Note"))
	var place := Look.label("", &"Name")
	place.name = "Name"
	words.add_child(place)
	_last.add_child(words)
	line.add_child(_last)
	return line


func _others() -> Control:
	var line := row()
	for one: Array in [
		[&"tools", "Инструменты", "hammer"],
		[&"settings", "Настройки", "settings"],
		[&"exit", "Выход", "exit"],
	]:
		var made := button(one[1], asked.emit.bind(one[0]), &"", one[2])
		made.name = String(one[0]).capitalize()
		line.add_child(made)
	return line


static func _gap(height: float) -> Control:
	var made := Control.new()
	made.custom_minimum_size.y = height
	made.mouse_filter = MOUSE_FILTER_IGNORE
	return made
