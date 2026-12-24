extends SceneTree
## Writes ui/theme/theme.tres from the numbers in ui/theme/look.gd:
## godot --headless --path . -s res://tools/make_theme.gd

const PATH := "res://ui/theme/theme.tres"

var _theme := Theme.new()


func _initialize() -> void:
	_theme.default_font = Look.TEXT
	_theme.default_font_size = 26
	_labels()
	_buttons()
	_sliders()
	_rest()
	print("theme: ", error_string(ResourceSaver.save(_theme, PATH)))
	quit()


func _labels() -> void:
	_theme.set_color("font_color", "Label", Look.BONE)
	_theme.set_constant("line_spacing", "Label", 2)
	for kind: Array in [
		[&"Title", Look.HEAD, 80, Look.BONE],
		[&"Name", Look.HEAD, 54, Look.BONE],
		[&"Figure", Look.HEAD, 44, Look.BONE],
		[&"Body", Look.TEXT, 28, Look.BONE],
		[&"Small", Look.TEXT, 24, Look.DUST],
		[&"Note", Look.NOTE, 20, Look.DUST],
	]:
		_theme.set_type_variation(kind[0], &"Label")
		_theme.set_font("font", kind[0], kind[1])
		_theme.set_font_size("font_size", kind[0], kind[2])
		_theme.set_color("font_color", kind[0], kind[3])


func _buttons() -> void:
	var hair := Look.HAIRLINE
	var lit := Color(Look.BONE, 0.5)
	_button(
		&"Button", 46, Look.BONE, Look.plate(Look.PLATE, hair, 2), Look.plate(Look.SOOT, lit, 2)
	)
	_button(&"Primary", 64, Look.INK, Look.plate(Look.ORANGE), Look.plate(Look.ORANGE))
	_theme.set_stylebox("pressed", &"Primary", _filled(Look.EMBER))
	_theme.set_stylebox("hover_pressed", &"Primary", _filled(Look.EMBER))
	var flat := Look.plate(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0.0)
	_button(&"Tab", 46, Look.DUST, flat, flat)
	var chosen := Look.plate(Look.SOOT, Look.ORANGE, 0)
	chosen.border_width_left = 6
	for state: String in ["pressed", "hover_pressed"]:
		_theme.set_stylebox(state, &"Tab", _padded(chosen))
		_theme.set_color("font_%s_color" % state, &"Tab", Look.BONE)
	_button(&"Segment", 40, Look.DUST, Look.plate(Look.SOOT, hair, 2, 0.0), flat)
	_theme.set_stylebox("hover", &"Segment", _padded(Look.plate(Look.SOOT, lit, 2, 0.0)))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := _theme.get_stylebox(state, &"Segment")
		box.content_margin_left = 14
		box.content_margin_right = 14


## All states of one kind of button. What is held or on is orange with ink on it.
func _button(kind: StringName, size: int, color: Color, still: StyleBox, hover: StyleBox) -> void:
	if kind != &"Button":
		_theme.set_type_variation(kind, &"Button")
	_theme.set_font("font", kind, Look.HEAD)
	_theme.set_font_size("font_size", kind, size)
	_theme.set_constant("h_separation", kind, 14)
	_theme.set_constant("icon_max_width", kind, roundi(size * 0.86))
	for state: String in ["", "_hover", "_focus"]:
		_theme.set_color("font%s_color" % state, kind, color)
		_theme.set_color("icon%s_color" % (state if state else "_normal"), kind, color)
	for state: String in ["pressed", "hover_pressed"]:
		_theme.set_color("font_%s_color" % state, kind, Look.INK)
		_theme.set_color("icon_%s_color" % state, kind, Look.INK)
		_theme.set_stylebox(state, kind, _filled(Look.ORANGE))
	_theme.set_color("font_disabled_color", kind, Color(color, 0.35))
	_theme.set_color("icon_disabled_color", kind, Color(color, 0.35))
	_theme.set_stylebox("normal", kind, _padded(still))
	_theme.set_stylebox("disabled", kind, _padded(still))
	_theme.set_stylebox("hover", kind, _padded(hover))
	_theme.set_stylebox("focus", kind, _outline())


func _filled(color: Color) -> StyleBox:
	return _padded(Look.plate(color))


func _padded(box: StyleBox) -> StyleBox:
	box.content_margin_left = 26
	box.content_margin_right = 26
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box


## Drawn round what the gamepad or the keyboard points at.
func _outline() -> StyleBox:
	var box := Look.plate(Color.TRANSPARENT, Look.BONE, 4, Look.CUT + 4.0)
	box.draw_center = false
	box.set_expand_margin_all(8)
	return box


func _sliders() -> void:
	var rail := Look.plate(Look.SOOT, Look.HAIRLINE, 2, 0.0)
	rail.content_margin_top = 6
	rail.content_margin_bottom = 6
	_theme.set_stylebox("slider", "HSlider", rail)
	var done := Look.plate(Look.ORANGE, Look.ORANGE, 0, 0.0)
	_theme.set_stylebox("grabber_area", "HSlider", done)
	_theme.set_stylebox("grabber_area_highlight", "HSlider", done)
	var grabber: Texture2D = load("res://ui/theme/grabber.svg")
	_theme.set_icon("grabber", "HSlider", grabber)
	_theme.set_icon("grabber_disabled", "HSlider", grabber)
	_theme.set_icon("grabber_highlight", "HSlider", load("res://ui/theme/grabber_held.svg"))
	_theme.set_stylebox("focus", "HSlider", _outline())


func _rest() -> void:
	var plate := _padded(Look.plate(Look.PLATE, Look.HAIRLINE, 2))
	plate.content_margin_top = 18
	plate.content_margin_bottom = 24
	_theme.set_stylebox("panel", "PanelContainer", plate)
	_theme.set_stylebox("panel", "Panel", Look.plate(Look.PLATE, Look.HAIRLINE, 2))
	var back := Look.plate(Color(Look.BONE, 0.16), Color.TRANSPARENT, 0, 0.0)
	_theme.set_stylebox("background", "ProgressBar", back)
	_theme.set_stylebox("fill", "ProgressBar", Look.plate(Look.ORANGE, Look.ORANGE, 0, 0.0))
	var line := StyleBoxLine.new()
	line.color = Look.HAIRLINE
	line.thickness = 2
	_theme.set_stylebox("separator", "HSeparator", line)
	var upright: StyleBoxLine = line.duplicate()
	upright.vertical = true
	_theme.set_stylebox("separator", "VSeparator", upright)
	var bar := Look.plate(Color(Look.BONE, 0.3), Color.TRANSPARENT, 0, 0.0)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		_theme.set_stylebox(state, "VScrollBar", bar)
	var track := Look.plate(Color(Look.BONE, 0.06), Color.TRANSPARENT, 0, 0.0)
	track.content_margin_left = 3
	track.content_margin_right = 3
	_theme.set_stylebox("scroll", "VScrollBar", track)
	_theme.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	for side: String in ["left", "right", "top", "bottom"]:
		_theme.set_constant("margin_" + side, "MarginContainer", 0)
	_theme.set_constant("separation", "HBoxContainer", int(Look.GAP))
	_theme.set_constant("separation", "VBoxContainer", int(Look.GAP))
