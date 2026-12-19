extends CanvasLayer
## Debug harness of the gyms (debug builds only): sliders built from the bound tuning resource,
## the same keys in every gym — Tab panel, P dump, R restart, 1/2 presets, T slow motion ×0.25,
## O overlay — and a ⚙ button with the same actions for the phone.

signal action(name: String)  # "restart", "preset_a", "preset_b", "tutorial"

const K := preload("res://ui/ui_kit.gd")

var target: Resource
var mech_id := ""
var _state := Callable()
var _gear: Button
var _panel: PanelContainer
var _box: VBoxContainer
var _overlay: Label
var _worst := 0.0
var _worst_shown := 0.0
var _acc := 0.0
var _hold := 0.0  # seconds the overlay keeps a message


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	layer = 100
	K.fonts()
	_gear = Button.new()
	_gear.text = "⚙"
	_gear.focus_mode = Control.FOCUS_NONE
	_gear.add_theme_font_override("font", K.monob)
	_gear.add_theme_font_size_override("font_size", 26)
	_gear.add_theme_stylebox_override("normal", K.sb(Color(K.BG, 0.7), 24, K.LINE, 2))
	_gear.add_theme_stylebox_override("pressed", K.sb(Color(K.MINT, 0.3), 24, K.MINT, 2))
	_gear.add_theme_stylebox_override("hover", K.sb(Color(K.BG, 0.7), 24, K.LINE, 2))
	_gear.size = Vector2(48, 48)
	_gear.pressed.connect(toggle)
	_gear.visible = false
	add_child(_gear)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", K.sb(Color("0c0f20", 0.94), 16, K.LINE, 2))
	_panel.visible = false
	add_child(_panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(430, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 2)
	scroll.add_child(_box)
	_overlay = Label.new()
	_overlay.add_theme_font_override("font", K.mono)
	_overlay.add_theme_font_size_override("font_size", 15)
	_overlay.add_theme_color_override("font_color", Color("ece9f7"))
	_overlay.add_theme_color_override("font_outline_color", Color("141830"))
	_overlay.add_theme_constant_override("outline_size", 6)
	_overlay.visible = "--overlay" in OS.get_cmdline_user_args()
	add_child(_overlay)
	get_viewport().size_changed.connect(_place)
	_place()


func bind(res: Resource, id: String, state := Callable()) -> void:
	if not is_inside_tree():
		return
	target = res
	mech_id = id
	_state = state
	_gear.visible = true
	_rebuild()


func unbind() -> void:
	if not is_inside_tree():
		return
	target = null
	_gear.visible = false
	_panel.visible = false


func toggle() -> void:
	_panel.visible = not _panel.visible and target != null


func _place() -> void:
	var s := get_viewport().get_visible_rect().size
	_gear.position = Vector2(s.x - 66, 124)
	_panel.position = Vector2(16, 16)
	_panel.size = Vector2(450, s.y - 32)
	(_panel.get_child(0) as ScrollContainer).custom_minimum_size.y = s.y - 56
	_overlay.position = Vector2(30, s.y - 50)


func _rebuild() -> void:
	for c in _box.get_children():
		c.free()
	var row := HFlowContainer.new()
	_box.add_child(row)
	for a in [
		["Заново R", "restart"],
		["A 1", "preset_a"],
		["B 2", "preset_b"],
		["×0.25 T", "slow"],
		["Оверлей O", "overlay"],
		["Сохранить P", "dump"],
		["Обучение заново", "tutorial"]
	]:
		var b := Button.new()
		b.text = a[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(130, 44)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(_do.bind(a[1]))
		row.add_child(b)
	var title := Label.new()
	title.text = "%s · %s" % [mech_id, target.resource_path.get_file()]
	title.add_theme_color_override("font_color", K.MINT)
	_box.add_child(title)
	for p in target.get_property_list():
		if p["hint"] != PROPERTY_HINT_RANGE:
			continue
		var r: PackedStringArray = p["hint_string"].split(",")
		var n: String = p["name"]
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 16)
		var s := HSlider.new()
		s.min_value = float(r[0])
		s.max_value = float(r[1])
		s.step = float(r[2]) if r.size() > 2 else 0.01
		s.value = target.get(n)
		s.custom_minimum_size = Vector2(400, 30)
		s.focus_mode = Control.FOCUS_NONE
		l.text = "%s = %s" % [n, s.value]
		s.value_changed.connect(_on_slider.bind(n, l, p["type"] == TYPE_INT))
		_box.add_child(l)
		_box.add_child(s)


func _on_slider(v: float, n: String, l: Label, is_int: bool) -> void:
	target.set(n, int(v) if is_int else v)
	l.text = "%s = %s" % [n, target.get(n)]


func _do(what: String) -> void:
	match what:
		"slow":
			Engine.time_scale = 0.25 if Engine.time_scale > 0.5 else 1.0
		"overlay":
			_overlay.visible = not _overlay.visible
		"dump":
			_dump()
		_:
			action.emit(what)


func _input(e: InputEvent) -> void:  # not _unhandled: Tab eats GUI focus
	var k := e as InputEventKey
	if not k or not k.pressed or k.echo:
		return
	match k.physical_keycode:
		KEY_TAB:
			toggle()
		KEY_P:
			_dump()
		KEY_R:
			_do("restart")
		KEY_1:
			_do("preset_a")
		KEY_2:
			_do("preset_b")
		KEY_T:
			_do("slow")
		KEY_O:
			_do("overlay")


func _process(delta: float) -> void:
	if not _overlay.visible:
		return
	if _hold > 0.0:
		_hold -= delta
		return
	_worst = maxf(_worst, delta / maxf(Engine.time_scale, 0.01))
	_acc += delta
	if _acc >= 1.0:
		_acc = 0.0
		_worst_shown = _worst
		_worst = 0.0
	var st: String = _state.call() if _state.is_valid() else ""
	_overlay.text = (
		"%d fps · worst %.0f ms · seed %d · ×%.2f\n%s"
		% [
			Engine.get_frames_per_second(),
			_worst_shown * 1000.0,
			Rng.seed_value,
			Engine.time_scale,
			st
		]
	)


func _dump() -> void:
	if not target:
		return
	var d := {}
	for p in target.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			d[p["name"]] = target.get(p["name"])
	var dir := OS.get_user_data_dir() + "/tuning"
	if OS.has_feature("editor") or not OS.has_feature("mobile"):
		dir = ProjectSettings.globalize_path("res://.studioigor/captures/tuning")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := "%s/%s-%d.json" % [dir, mech_id, int(Time.get_unix_time_from_system())]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d, "  "))
	print("TUNING ", JSON.stringify(d))
	DisplayServer.clipboard_set(JSON.stringify(d))
	_overlay.visible = true
	_overlay.text = "Сохранено и скопировано в буфер:\n" + JSON.stringify(d)
	_hold = 4.0
