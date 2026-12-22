class_name UiLook
extends RefCounted
## One look for buttons, sliders and panels, sized for thumbs.

const SAND := Color("f0c58c")
const NIGHT := Color(0.09, 0.065, 0.055, 0.86)


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 24
	t.set_stylebox("normal", "Button", _box(Color(1, 1, 1, 0.10)))
	t.set_stylebox("hover", "Button", _box(Color(1, 1, 1, 0.10)))
	t.set_stylebox("pressed", "Button", _box(Color(SAND, 0.85)))
	t.set_stylebox("hover_pressed", "Button", _box(Color(SAND, 0.85)))
	t.set_stylebox("disabled", "Button", _box(Color(1, 1, 1, 0.04)))
	t.set_stylebox("focus", "Button", _box(Color(1, 1, 1, 0.0), SAND))
	t.set_color("font_pressed_color", "Button", Color("2a1a10"))
	t.set_color("font_hover_pressed_color", "Button", Color("2a1a10"))
	t.set_stylebox("panel", "PanelContainer", _box(NIGHT, Color(1, 1, 1, 0.10), 24))
	var rail := _box(Color(1, 1, 1, 0.16), Color.TRANSPARENT, 0)
	rail.content_margin_top = 8.0
	rail.content_margin_bottom = 8.0
	t.set_stylebox("slider", "HSlider", rail)
	var filled := rail.duplicate() as StyleBoxFlat
	filled.bg_color = SAND
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	var knob := _knob()
	for state: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(state, "HSlider", knob)
	return t


static func button(text: String, is_toggle := false) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = is_toggle
	b.custom_minimum_size = Vector2(0.0, 68.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## A backing that keeps white text readable over bright sky.
static func dark() -> StyleBox:
	return _box(Color(NIGHT, 0.45), Color(1, 1, 1, 0.25))


static func title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", SAND)
	return l


static func note(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 19)
	l.modulate.a = 0.7
	return l


static func _box(color: Color, border := Color.TRANSPARENT, margin := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(2 if border.a > 0.0 else 0)
	s.set_corner_radius_all(16)
	s.set_content_margin_all(margin)
	return s


static func _knob() -> Texture2D:
	var side := 46
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var far := Vector2(x + 0.5 - side * 0.5, y + 0.5 - side * 0.5).length()
			image.set_pixel(x, y, Color(1.0, 0.96, 0.9, clampf(side * 0.5 - far, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)
