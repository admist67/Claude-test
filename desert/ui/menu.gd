class_name Menu
extends Control
## Pause menu: places, controls, picture, sound, paint and the physics panel.

signal closed
signal place_chosen(index: int)

const QUALITY: Array[String] = ["Низкая", "Средняя", "Высокая"]
const STEERING: Array[String] = ["Кнопки", "Слайдер", "Наклон"]

var tuning := TuningPanel.new()

var _pages: Dictionary[String, Control] = {}
var _tabs := VBoxContainer.new()
var _scroll := ScrollContainer.new()


func setup(places: Array, paints: Array[Paint]) -> void:
	theme = UiLook.theme()
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.02, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var frame := HBoxContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 64.0
	frame.offset_right = -64.0
	frame.offset_top = 28.0
	frame.offset_bottom = -28.0
	frame.add_theme_constant_override("separation", 20)
	add_child(frame)
	var left := PanelContainer.new()
	left.custom_minimum_size.x = 330.0
	left.add_child(_tabs)
	_tabs.add_theme_constant_override("separation", 10)
	frame.add_child(left)
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(_scroll)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 12
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	frame.add_child(right)
	var play := UiLook.button("Ехать дальше")
	play.pressed.connect(closed.emit)
	play.add_theme_stylebox_override("normal", theme.get_stylebox("focus", "Button"))
	play.add_theme_color_override("font_color", UiLook.SAND)
	_tabs.add_child(play)
	_add_page("Места", _places_page(places))
	_add_page("Управление", _controls_page())
	_add_page("Картинка и звук", _picture_page())
	_add_page("Багги", _paint_page(paints))
	_add_page("Настройка физики", tuning)
	_open("Места")


func _add_page(title: String, page: Control) -> void:
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.visible = false
	_pages[title] = page
	if _scroll.get_child_count() == 0 or _scroll.get_node_or_null("Pages") == null:
		var pages := VBoxContainer.new()
		pages.name = "Pages"
		pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_scroll.add_child(pages)
	_scroll.get_node("Pages").add_child(page)
	var tab := UiLook.button(title, true)
	tab.name = "Tab%d" % _pages.size()
	tab.pressed.connect(_open.bind(title))
	_tabs.add_child(tab)


func _open(title: String) -> void:
	var i := 1
	for name_of: String in _pages:
		_pages[name_of].visible = name_of == title
		(_tabs.get_child(i) as Button).set_pressed_no_signal(name_of == title)
		i += 1
	_scroll.scroll_vertical = 0


func _page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	return page


func _places_page(places: Array) -> Control:
	var page := _page()
	page.add_child(UiLook.title("Куда поехать"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	for i in places.size():
		var b := UiLook.button(places[i]["title"])
		b.custom_minimum_size.y = 92.0
		b.pressed.connect(place_chosen.emit.bind(i))
		grid.add_child(b)
	page.add_child(grid)
	page.add_child(UiLook.note("Карта 4 на 4 км, между местами можно доехать самому."))
	return page


func _controls_page() -> Control:
	var page := _page()
	page.add_child(UiLook.title("Руль"))
	page.add_child(_choice(STEERING, &"steering"))
	page.add_child(_slider("Скорость руля кнопками", &"steering_speed", 0.4, 2.0))
	page.add_child(_slider("Наклон до полного руля, °", &"tilt_degrees", 12.0, 50.0))
	page.add_child(_switch("Вибрация при ударах", &"vibration"))
	page.add_child(
		UiLook.note(
			(
				"Свайп по свободному месту поворачивает камеру. В воздухе газ задирает нос,"
				+ " тормоз опускает. Тормоз на месте включает задний ход. Геймпад подключается сам."
			)
		)
	)
	return page


func _picture_page() -> Control:
	var page := _page()
	page.add_child(UiLook.title("Графика"))
	page.add_child(_choice(QUALITY, &"quality"))
	page.add_child(_switch("Держать 60 FPS (снижать чёткость, если тяжело)", &"hold_fps"))
	page.add_child(_switch("Показывать FPS", &"show_fps"))
	page.add_child(UiLook.title("Звук"))
	page.add_child(_slider("Громкость", &"volume", 0.0, 1.0))
	return page


func _paint_page(paints: Array[Paint]) -> Control:
	var page := _page()
	page.add_child(UiLook.title("Цвет"))
	var names: Array[String] = []
	for paint in paints:
		names.append(paint.title)
	page.add_child(_choice(names, &"paint"))
	return page


func _choice(names: Array[String], key: StringName) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var group := ButtonGroup.new()
	for i in names.size():
		var b := UiLook.button(names[i], true)
		b.button_group = group
		b.button_pressed = int(Settings.get(key)) == i
		b.pressed.connect(Settings.change.bind(key, i))
		row.add_child(b)
	return row


func _slider(text: String, key: StringName, least: float, most: float) -> Control:
	var row := HBoxContainer.new()
	var caption := Label.new()
	caption.text = text
	caption.custom_minimum_size.x = 380.0
	var slider := HSlider.new()
	slider.min_value = least
	slider.max_value = most
	slider.step = (most - least) / 100.0
	slider.set_value_no_signal(Settings.get(key))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 56.0
	slider.value_changed.connect(func(now: float) -> void: Settings.change(key, now))
	row.add_child(caption)
	row.add_child(slider)
	return row


func _switch(text: String, key: StringName) -> Control:
	var states: Array[String] = [text + ": выкл", text + ": вкл"]
	var b := UiLook.button(states[int(Settings.get(key))], true)
	b.set_pressed_no_signal(Settings.get(key))
	b.toggled.connect(
		func(is_on: bool) -> void:
			b.text = states[int(is_on)]
			Settings.change(key, is_on)
	)
	return b
