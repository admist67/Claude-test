class_name SettingsScreen
extends Screen
## Picture, sound and controls, each on a page of its own. Everything acts at once and is saved.

## The brigade is to begin from nothing. Offered only if somebody listens.
signal forget_asked

const TABS := {
	"Графика": ["quality", "fps", "counters"],
	"Звук": ["loud_all", "loud_effects", "loud_nature", "vibration"],
	"Управление": ["look", "look_flipped", "buttons", "left_handed"],
	"Об игре": [],
}
## What a row says, and what there is to choose; numbers without a list get a slider.
const ROWS := {
	"quality": ["Качество", "", {0: "Авто", 1: "Экономно", 2: "Красиво"}],
	"fps":
	[
		"Кадров в секунду",
		"60 плавнее, с 30 телефон меньше греется и дольше живёт.",
		{60: "60", 30: "30"},
	],
	"counters": ["Счётчики", "Частота кадров и нагрузка в углу экрана."],
	"loud_all": ["Общая громкость", ""],
	"loud_effects": ["Удары и взрывы", ""],
	"loud_nature": ["Ветер и птицы", ""],
	"vibration": ["Вибрация", "Отдача инструментов и касания кнопок."],
	"look": ["Скорость обзора", "Насколько поворачивает один взмах пальца."],
	"look_flipped": ["Инверсия по вертикали", "Палец вверх — взгляд вниз, как на штурвале."],
	"buttons": ["Размер кнопок", "", {0.85: "Меньше", 1.0: "Обычный", 1.2: "Больше"}],
	"left_handed": ["Для левшей", "Удар слева, ходьба справа."],
}
const TAB_WIDTH := 300.0
const CONTROL_WIDTH := 500.0
const ROW_HEIGHT := 120.0

var _tabs: Array[Button] = []
var _rows := column(0.0)
var _scroll := ScrollContainer.new()
var _reset: Button
var _forget: Button
var _now := 0


func _build() -> void:
	var all := column(22.0)
	page.add_child(all)
	all.add_child(header("Настройки", "Сохраняются сразу"))
	var line := row(36.0)
	line.size_flags_vertical = SIZE_EXPAND_FILL
	all.add_child(line)
	line.add_child(_side())
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	line.add_child(_scroll)
	show_tab(0)


func first() -> Control:
	return _tabs[_now]


func _side() -> Control:
	var side := column(8.0)
	side.custom_minimum_size.x = TAB_WIDTH
	var group := ButtonGroup.new()
	for title: String in TABS:
		var tab := button(title, show_tab.bind(_tabs.size()), &"Tab")
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab.toggle_mode = true
		tab.button_group = group
		_tabs.append(tab)
		side.add_child(tab)
	side.add_child(spring())
	_reset = button("Сбросить", _put_back)
	_reset.name = "Reset"
	side.add_child(_reset)
	_forget = button("Бригада заново", forget_asked.emit)
	_forget.name = "Forget"
	_forget.add_theme_font_size_override("font_size", 34)
	side.add_child(_forget)
	return side


func refresh() -> void:
	var can_forget := forget_asked.has_connections() and not Advice.is_new()
	_forget.visible = can_forget and (TABS.values()[_now] as Array).is_empty()


func show_tab(which: int) -> void:
	_now = which
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == which)
	for old in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	_scroll.scroll_vertical = 0
	var keys: Array = TABS.values()[which]
	for key: String in keys:
		_rows.add_child(_row(key))
		_rows.add_child(HSeparator.new())
	if keys.is_empty():
		_rows.add_child(AboutText.new())
	_reset.visible = not keys.is_empty()
	refresh()
	_rows.modulate.a = 0.0
	Look.motion(_rows).tween_property(_rows, "modulate:a", 1.0, Look.FAST)


## Only what is on this page: whoever wants the sound back keeps the buttons.
func _put_back() -> void:
	for key: String in TABS.values()[_now]:
		Settings.change(key, Settings.SPECS[key][0])
	show_tab(_now)


func _row(key: String) -> Control:
	var spec: Array = ROWS[key]
	var line := row(24.0)
	line.name = key.to_pascal_case()
	line.custom_minimum_size.y = ROW_HEIGHT
	var words := column(0.0)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Look.label(spec[0], &"Body"))
	var note := Look.label(spec[1], &"Small")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(note)
	line.add_child(words)
	var control: Control
	if spec.size() > 2:
		control = _choice(key, spec[2], note)
	elif Settings.value(key) is bool:
		control = _switch(key)
	else:
		control = _slider(key)
	control.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(control)
	note.visible = not note.text.is_empty()
	return line


func _choice(key: String, choices: Dictionary, note: Label) -> Control:
	var line := row(-2.0)
	line.custom_minimum_size.x = CONTROL_WIDTH
	var group := ButtonGroup.new()
	for value: Variant in choices:
		var pick := func() -> void:
			Settings.change(key, value)
			_explain(key, note)
		var one := button(choices[value], pick, &"Segment")
		one.toggle_mode = true
		one.button_group = group
		one.size_flags_horizontal = SIZE_EXPAND_FILL
		one.set_pressed_no_signal(is_equal_approx(Settings.value(key), value))
		line.add_child(one)
	_explain(key, note)
	return line


## The three qualities each have a sentence of their own.
func _explain(key: String, note: Label) -> void:
	if key == "quality":
		note.text = Settings.quality().line


func _switch(key: String) -> Control:
	var one := button("", func() -> void: pass, &"Segment")
	one.toggle_mode = true
	one.custom_minimum_size.x = 150
	var write := func(yes: bool) -> void: one.text = "ДА" if yes else "НЕТ"
	one.set_pressed_no_signal(Settings.value(key))
	write.call(Settings.value(key))
	one.toggled.connect(
		func(yes: bool) -> void:
			Settings.change(key, yes)
			write.call(yes)
	)
	return one


func _slider(key: String) -> Control:
	var line := row(20.0)
	line.custom_minimum_size.x = CONTROL_WIDTH
	var bar := HSlider.new()
	bar.min_value = Settings.SPECS[key][1]
	bar.max_value = Settings.SPECS[key][2]
	bar.step = 0.05
	bar.custom_minimum_size.y = Look.TOUCH
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.set_value_no_signal(Settings.value(key))
	# A finger that scrolls the page must not turn the volume on its way.
	bar.scrollable = false
	var number := Look.label("", &"Figure")
	number.custom_minimum_size.x = 96
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var write := func(to: float) -> void: number.text = "%d%%" % roundi(to * 100.0)
	write.call(bar.value)
	bar.value_changed.connect(
		func(to: float) -> void:
			Settings.change(key, to)
			write.call(to)
	)
	bar.drag_ended.connect(func(_other: bool) -> void: Feel.play(self, &"tap"))
	line.add_child(bar)
	line.add_child(number)
	return line
