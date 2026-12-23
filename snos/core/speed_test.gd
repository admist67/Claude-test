class_name SpeedTest
extends Control
## Finds out what the phone spends its time on: switches parts of the picture off one after another
## and shows what each of them costs. Also remembers the heaviest moments since the last test.

signal finished

const SETTLE := 0.35
const MEASURE := 0.9
const DUST_AHEAD := 9.0
const INTRO := "Замер: стой на месте, %d из %d"

var game: Game

var _rows: Array[String] = []
var _busy := false
# Milliseconds the scripts took in the longest tick of this second and of the one before.
var _tick_began := 0
var _script_now := 0.0
var _script_before := 0.0
var _seen := 0.0
var _worst_physics := 0.0
var _worst_script := 0.0
var _worst_moving := 0
var _worst_drawing := 0.0

@onready var _text: Label = $Panel/Rows/Text
@onready var _close: Button = $Panel/Rows/Close


func _ready() -> void:
	visible = false
	process_physics_priority = 1000
	_close.pressed.connect(func() -> void: visible = false)
	get_tree().physics_frame.connect(func() -> void: _tick_began = Time.get_ticks_usec())


func _physics_process(_delta: float) -> void:
	_script_now = maxf(_script_now, (Time.get_ticks_usec() - _tick_began) / 1000.0)


func _process(_delta: float) -> void:
	if _busy or not game or not game.ready_to_play:
		return
	var view := get_viewport().get_viewport_rid()
	var drawing := RenderingServer.viewport_get_measured_render_time_cpu(view)
	_worst_drawing = maxf(_worst_drawing, drawing + RenderingServer.get_frame_setup_time_cpu())
	# The engine tells the longest tick of every second once a second.
	var physics := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	if physics == _seen:
		return
	_seen = physics
	if physics > _worst_physics:
		_worst_physics = physics
		_worst_script = minf(maxf(_script_now, _script_before), physics)
		_worst_moving = game.demolition.moving_count()
	_script_before = _script_now
	_script_now = 0.0


func run() -> void:
	if _busy:
		return
	_busy = true
	visible = true
	_close.visible = false
	var heavy := (
		"Самое тяжёлое до замера:\nфизика %.0f мс, из них скрипты %.0f (двигалось %d)\nотрисовка на процессоре %.0f мс"
		% [_worst_physics, _worst_script, _worst_moving, _worst_drawing]
	)
	var keeper: FrameKeeper = game.get_node("FrameKeeper")
	var level := keeper.level
	keeper.process_mode = Node.PROCESS_MODE_DISABLED
	keeper.use(0)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_rows.clear()
	var parts := _parts()
	for i in parts.size():
		_text.text = INTRO % [i + 1, parts.size()]
		var part: Array = parts[i]
		(part[1] as Callable).call(true)
		await _measure(part[0])
		(part[1] as Callable).call(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	keeper.use(level)
	keeper.process_mode = Node.PROCESS_MODE_INHERIT
	var screen := get_viewport().get_visible_rect().size
	_text.text = (
		"Видео / кадр, мс  (%d×%d, обломков %d)\n%s\n\n%s"
		% [screen.x, screen.y, game.demolition.debris_count(), "\n".join(_rows), heavy]
	)
	_worst_physics = 0.0
	_worst_drawing = 0.0
	_close.visible = true
	_busy = false
	finished.emit()
	await _close.pressed


func _measure(title: String) -> void:
	await get_tree().create_timer(SETTLE, true, false, true).timeout
	var view := get_viewport().get_viewport_rid()
	var from := Time.get_ticks_usec()
	var frames := 0
	var picture := 0.0
	while Time.get_ticks_usec() - from < MEASURE * 1000000.0:
		await get_tree().process_frame
		frames += 1
		picture += RenderingServer.viewport_get_measured_render_time_gpu(view)
	var whole := (Time.get_ticks_usec() - from) / 1000.0 / frames
	_rows.append("%.1f / %.1f   %s" % [picture / frames, whole, title])


## What to switch off, and how: the callable gets true to do it and false to take it back.
func _parts() -> Array[Array]:
	var view := get_viewport()
	var sun: DirectionalLight3D = game.get_node("Daylight/Sun")
	var air: Environment = (game.get_node("Daylight/Environment") as WorldEnvironment).environment
	var site := game.demolition
	return [
		["всё как есть", func(_off: bool) -> void: pass],
		["картинка 60 %", func(off: bool) -> void: view.scaling_3d_scale = 0.6 if off else 1.0],
		["без теней", func(off: bool) -> void: sun.shadow_enabled = not off],
		["без разломанного", func(off: bool) -> void: site.canvas.show_broken(not off)],
		["без домов и деревьев", func(off: bool) -> void: site.canvas.visible = not off],
		["без травы и леса", func(off: bool) -> void: game.map.visible = not off],
		["без свечения", func(off: bool) -> void: air.glow_enabled = not off],
		["без сглаживания", _drop_smoothing],
		["без мелких деталей", _drop_detail],
		["плюс облако пыли", _throw_dust],
		["ещё раз как есть", func(_off: bool) -> void: pass],
	]


func _drop_smoothing(off: bool) -> void:
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if off else Viewport.MSAA_2X


func _drop_detail(off: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"fineness", 0.0 if off else 1.0)


func _throw_dust(on: bool) -> void:
	if not on:
		return
	var eye := get_viewport().get_camera_3d()
	var at := eye.global_position - eye.global_basis.z * DUST_AHEAD
	game.demolition.fx.cloud(at, 60)
