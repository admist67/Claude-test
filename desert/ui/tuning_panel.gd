class_name TuningPanel
extends VBoxContainer
## Sliders for every number worth turning on the phone. Works on live resources: the change is felt
## as soon as the menu closes, and only differences from the data files are saved.

signal tuned

const PAGES: Dictionary[String, Dictionary] = {
	"Подвеска":
	{
		"spring_front": "Жёсткость спереди",
		"spring_rear": "Жёсткость сзади",
		"travel": "Ход подвески, м",
		"damping_bump": "Гашение удара",
		"damping_rebound": "Гашение отскока",
		"anti_roll_front": "Против крена спереди",
		"anti_roll_rear": "Против крена сзади",
	},
	"Сцепление":
	{
		"grip_front": "Передние колёса",
		"grip_rear": "Задние колёса",
		"roll_resistance": "Устойчивость к перевороту",
		"mass_height": "Высота центра тяжести, м",
		"mass_back": "Тяжесть назад, м",
		"yaw_calm": "Гашение вращения",
	},
	"Мотор":
	{
		"torque": "Тяга",
		"traction_help": "Помощь при пробуксовке",
		"differential_lock": "Блокировка колёс",
		"air_drag": "Сопротивление воздуха",
		"engine_brake": "Торможение мотором",
	},
	"Руль":
	{
		"steer_slow": "Поворот колёс на месте, °",
		"steer_fast": "Поворот колёс на скорости, °",
		"steer_speed": "Скорость поворота",
		"steer_return": "Скорость возврата",
		"counter_steer": "Помощь в заносе",
	},
	"Прыжки":
	{
		"air_pitch": "Наклон газом и тормозом",
		"air_roll": "Крен рулём",
		"air_level": "Выравнивание",
		"air_calm": "Гашение вращения",
		"mass": "Масса, кг",
	},
	"Песок":
	{
		"grip": "Сцепление",
		"slide": "Сцепление в скольжении",
		"peak_angle": "Мягкость бокового срыва",
		"rolling": "Вязкость",
		"bump": "Мелкие неровности, м",
	},
	"Глина":
	{
		"grip": "Сцепление",
		"slide": "Сцепление в скольжении",
		"peak_angle": "Мягкость бокового срыва",
		"rolling": "Вязкость",
		"bump": "Мелкие неровности, м",
	},
}

var _targets: Dictionary[String, Resource] = {}
var _keys: Dictionary[String, String] = {}
var _factory: Dictionary[String, float] = {}
var _tabs := HFlowContainer.new()
var _rows := VBoxContainer.new()
var _status := UiLook.note("")
var _page := "Подвеска"


## `key` names the vehicle in the saved file.
func setup(key: String, tuning: VehicleTuning, sand: Surface, clay: Surface) -> void:
	for page in PAGES:
		_targets[page] = {"Песок": sand, "Глина": clay}.get(page, tuning)
		_keys[page] = {"Песок": "sand", "Глина": "clay"}.get(page, key)
		for property: String in PAGES[page]:
			var id := _keys[page] + "/" + property
			_factory[id] = _targets[page].get(property)
			if Settings.tuning.has(id):
				_targets[page].set(property, Settings.tuning[id])
	add_theme_constant_override("separation", 14)
	_rows.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	for page in PAGES:
		var b := UiLook.button(page, true)
		b.size_flags_horizontal = Control.SIZE_FILL
		b.custom_minimum_size.y = 56.0
		b.button_group = group
		b.button_pressed = page == _page
		b.pressed.connect(_show.bind(page))
		_tabs.add_child(b)
	var actions := HBoxContainer.new()
	var reset := UiLook.button("Вернуть как было")
	reset.pressed.connect(_reset)
	var copy := UiLook.button("Скопировать изменения")
	copy.pressed.connect(_copy)
	actions.add_child(reset)
	actions.add_child(copy)
	for part: Control in [_tabs, _rows, actions, _status]:
		add_child(part)
	_show(_page)
	tuned.emit()


func _show(page: String) -> void:
	_page = page
	for row in _rows.get_children():
		row.queue_free()
	var target := _targets[page]
	var ranges: Dictionary[String, PackedStringArray] = {}
	for info in target.get_property_list():
		if info["hint"] == PROPERTY_HINT_RANGE:
			ranges[info["name"]] = String(info["hint_string"]).split(",")
	for property: String in PAGES[page]:
		var bounds := ranges[property]
		_rows.add_child(_row(target, property, float(bounds[0]), float(bounds[1])))
	_report()


func _row(target: Resource, property: String, least: float, most: float) -> Control:
	var row := HBoxContainer.new()
	var caption := Label.new()
	caption.text = PAGES[_page][property]
	caption.custom_minimum_size.x = 380.0
	var value := Label.new()
	value.custom_minimum_size.x = 96.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var slider := HSlider.new()
	slider.min_value = least
	slider.max_value = most
	slider.step = (most - least) / 200.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 52.0
	slider.set_value_no_signal(target.get(property))
	var id := _keys[_page] + "/" + property
	value.text = _pretty(target.get(property))
	slider.value_changed.connect(
		func(now: float) -> void:
			target.set(property, now)
			Settings.tuning[id] = now
			value.text = _pretty(now)
			_report()
			tuned.emit()
	)
	slider.drag_ended.connect(func(_is_changed: bool) -> void: Settings.save())
	for part: Control in [caption, slider, value]:
		row.add_child(part)
	return row


func _reset() -> void:
	for page in PAGES:
		for property: String in PAGES[page]:
			_targets[page].set(property, _factory[_keys[page] + "/" + property])
	Settings.tuning.clear()
	Settings.save()
	tuned.emit()
	_show(_page)


func _copy() -> void:
	var lines := PackedStringArray()
	for id in Settings.tuning:
		lines.append("%s = %s" % [id, _pretty(Settings.tuning[id])])
	DisplayServer.clipboard_set("\n".join(lines))
	_status.text = "Скопировано: %d. Вставь это в чат." % lines.size()


func _report() -> void:
	_status.text = (
		"Изменено: %d. Настройка сохраняется сама." % Settings.tuning.size()
		if not Settings.tuning.is_empty()
		else "Закрой меню, чтобы проверить в езде."
	)


func _pretty(value: float) -> String:
	return ("%.0f" if absf(value) >= 100.0 else ("%.3f" if absf(value) < 0.1 else "%.2f")) % value
