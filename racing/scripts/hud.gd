class_name Hud extends CanvasLayer
## Race HUD: place, lap, time, speed, nitro, drift popup, countdown, results, tuning panel.

signal restart_pressed

var touch: TouchControls
var _place: Label
var _lap: Label
var _time: Label
var _speed: Label
var _kmh: Label
var _center: Label
var _drift: Label
var _results: PanelContainer
var _results_box: VBoxContainer
var _tuning: PanelContainer
var _drift_t := 0.0
var _center_t := 0.0
var _font_b: Font


func _ready() -> void:
	_font_b = load("res://assets/fonts/Nunito-900.ttf")
	touch = TouchControls.new()
	add_child(touch)
	_place = _label(64, Vector2(24, 10))
	_lap = _label(28, Vector2(28, 92))
	_time = _label(26, Vector2(28, 128))
	_speed = _label(64, Vector2.ZERO)
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed.position = Vector2(-120, -120)
	_speed.size = Vector2(240, 80)
	_kmh = _label(22, Vector2.ZERO)
	_kmh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kmh.position = Vector2(-60, -46)
	_kmh.size = Vector2(120, 30)
	_kmh.text = "км/ч"
	_center = _label(120, Vector2.ZERO)
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center.position = Vector2(-400, -170)
	_center.size = Vector2(800, 160)
	_drift = _label(44, Vector2.ZERO)
	_drift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drift.position = Vector2(-300, 120)
	_drift.size = Vector2(600, 60)
	_drift.label_settings.font_color = Color(1.0, 0.85, 0.3)
	_drift.pivot_offset = Vector2(300, 30)
	var gear := Button.new()
	gear.text = "⚙"
	gear.add_theme_font_size_override("font_size", 34)
	gear.position = Vector2(-90, 14)
	gear.size = Vector2(72, 64)
	gear.focus_mode = Control.FOCUS_NONE
	gear.pressed.connect(_toggle_tuning)
	add_child(gear)
	_gear = gear
	_build_results()
	_build_tuning()
	get_viewport().size_changed.connect(_layout)
	_layout()


var _gear: Button


func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	_speed.size = Vector2(240, 80)
	_speed.position = Vector2(vs.x * 0.5 - 120, vs.y - 128)
	_kmh.size = Vector2(120, 30)
	_kmh.position = Vector2(vs.x * 0.5 - 60, vs.y - 52)
	_center.size = Vector2(800, 170)
	_center.position = Vector2(vs.x * 0.5 - 400, vs.y * 0.5 - 190)
	_center.pivot_offset = _center.size * 0.5
	_drift.size = Vector2(600, 60)
	_drift.position = Vector2(vs.x * 0.5 - 300, 110)
	_drift.pivot_offset = Vector2(300, 30)
	_gear.size = Vector2(72, 64)
	_gear.position = Vector2(vs.x - 90, 14)
	_results.size = Vector2(660, 0)
	_results.position = Vector2(vs.x * 0.5 - 330, 40)
	if is_instance_valid(_tuning):
		_tuning.position = Vector2(vs.x - 560, 90)


func _label(fs: int, pos: Vector2) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font = _font_b
	ls.font_size = fs
	ls.outline_size = maxi(4, fs / 7)
	ls.outline_color = Color(0, 0, 0, 0.75)
	l.label_settings = ls
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func set_info(place: int, total: int, lap: int, laps: int, time_s: float, best: float) -> void:
	_place.text = "%d/%d" % [place, total]
	_lap.text = "КРУГ %d/%d" % [clampi(lap, 1, laps), laps]
	var t := "ВРЕМЯ " + fmt_time(time_s)
	if best > 0.0:
		t += "    ЛУЧШИЙ КРУГ " + fmt_time(best)
	_time.text = t


func set_speed(kmh: float, nitro: float, nitro_on: bool) -> void:
	_speed.text = str(int(round(kmh)))
	touch.set_nitro(nitro, nitro_on)


static func fmt_time(t: float) -> String:
	var m := int(t / 60.0)
	var s := t - m * 60.0
	return "%d:%04.1f" % [m, s]


func flash(text: String, color := Color.WHITE, hold := 0.9) -> void:
	_center.text = text
	_center.label_settings.font_color = color
	_center.scale = Vector2.ONE * 1.3
	_center.pivot_offset = _center.size * 0.5
	_center.modulate.a = 1.0
	_center_t = hold


func drift_popup(score: float, final := false) -> void:
	_drift.text = ("ДРИФТ  +%d" % int(score)) if not final else ("ДРИФТ!  +%d" % int(score))
	_drift.modulate.a = 1.0
	_drift_t = 1.0 if final else 0.3
	if final:
		_drift.scale = Vector2.ONE * 1.35


func _process(dt: float) -> void:
	if _center_t > 0.0:
		_center_t -= dt
		_center.scale = _center.scale.lerp(Vector2.ONE, dt * 8.0)
	else:
		_center.modulate.a = move_toward(_center.modulate.a, 0.0, dt * 3.0)
	if _drift_t > 0.0:
		_drift_t -= dt
		_drift.scale = _drift.scale.lerp(Vector2.ONE, dt * 6.0)
	else:
		_drift.modulate.a = move_toward(_drift.modulate.a, 0.0, dt * 3.0)


# ---------------------------------------------------------------- results

func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.14, 0.92)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(24)
	return sb


func _build_results() -> void:
	_results = PanelContainer.new()
	_results.add_theme_stylebox_override("panel", _panel_style())
	_results.position = Vector2(-330, -260)
	_results.size = Vector2(660, 520)
	_results.visible = false
	_results_box = VBoxContainer.new()
	_results_box.add_theme_constant_override("separation", 8)
	_results.add_child(_results_box)
	add_child(_results)


func show_results(rows: Array, player_place: int, best_lap: float) -> void:
	touch.release_all()
	touch.visible = false
	for c in _results_box.get_children():
		c.queue_free()
	var title := Label.new()
	var titles := {1: "ПОБЕДА!", 2: "2-е МЕСТО", 3: "3-е МЕСТО"}
	title.text = titles.get(player_place, "%d-е МЕСТО" % player_place)
	title.add_theme_font_override("font", _font_b)
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if player_place == 1 else Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_box.add_child(title)
	for r in rows:
		var l := Label.new()
		l.text = "%d.  %s   %s" % [r.place, r.name, r.time]
		l.add_theme_font_size_override("font_size", 28)
		if r.player:
			l.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0))
		_results_box.add_child(l)
	if best_lap > 0.0:
		var b := Label.new()
		b.text = "Лучший круг: " + fmt_time(best_lap)
		b.add_theme_font_size_override("font_size", 24)
		_results_box.add_child(b)
	var again := Button.new()
	again.text = "ЕЩЁ РАЗ"
	again.add_theme_font_size_override("font_size", 36)
	again.custom_minimum_size = Vector2(0, 80)
	again.pressed.connect(func(): restart_pressed.emit())
	_results_box.add_child(again)
	_results.visible = true


# ---------------------------------------------------------------- tuning

const TUNE := [
	["max_speed", "Макс. скорость", 25.0, 60.0],
	["accel", "Разгон", 6.0, 30.0],
	["steer_rate", "Руль", 1.0, 3.5],
	["grip", "Сцепление", 3.0, 20.0],
	["drift_grip", "Выход из заноса (меньше = больше угол)", 1.0, 8.0],
	["drift_steer_mult", "Руль в дрифте", 0.8, 2.2],
	["drift_min_speed", "Мин. скорость дрифта", 5.0, 25.0],
	["nitro_gain", "Заряд нитро от дрифта", 0.1, 1.5],
	["nitro_accel", "Сила нитро", 5.0, 35.0],
	["camera_distance", "Камера: дальность", 4.0, 12.0],
	["camera_height", "Камера: высота", 1.2, 5.0],
]


func _build_tuning() -> void:
	_tuning = PanelContainer.new()
	_tuning.add_theme_stylebox_override("panel", _panel_style())
	_tuning.position = Vector2(-560, 90)
	_tuning.size = Vector2(540, 600)
	_tuning.visible = false
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 560)
	_tuning.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	for row in TUNE:
		var key: String = row[0]
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 20)
		box.add_child(l)
		var s := HSlider.new()
		s.min_value = row[2]
		s.max_value = row[3]
		s.step = (row[3] - row[2]) / 100.0
		s.value = float(Game.tuning.get(key, row[2]))
		s.custom_minimum_size = Vector2(460, 40)
		s.focus_mode = Control.FOCUS_NONE
		var upd := func(v: float):
			Game.tuning[key] = v
			l.text = "%s: %.2f" % [row[1], v]
		upd.call(s.value)
		s.value_changed.connect(upd)
		s.drag_ended.connect(func(_c): Game.save_tuning())
		box.add_child(s)
	var reset := Button.new()
	reset.text = "Сбросить всё"
	reset.add_theme_font_size_override("font_size", 24)
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func():
		Game.reset_tuning()
		_tuning.queue_free()
		_build_tuning()
		_layout()
		_tuning.visible = true
	)
	box.add_child(reset)
	add_child(_tuning)


func _toggle_tuning() -> void:
	_tuning.visible = not _tuning.visible
	get_tree().paused = _tuning.visible
