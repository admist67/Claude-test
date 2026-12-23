extends Node3D
## Build check: proves the APK runs, and measures on the phone the two limits the design depends on:
## how many moving pieces Jolt carries and how fast GDScript works out what holds what.

const SAVE_PATH := "user://build_check.cfg"
const CALM_BLOCKS := 12
const WAVE := 50
const WAVE_SECONDS := 2.0
const MAX_BLOCKS := 800
const FLOOR_FPS := 30.0
const GRAPH_SIZES: Array[int] = [200, 500, 1000]
const GRAPH_RUNS := 20
const VIBRATION_MS := 40

var _launches := 0
var _worst_ms := 0.0
var _refresh := 0.0
var _report := ""
var _blocks: Array[RigidBody3D] = []
var _block_shape := BoxShape3D.new()

@onready var _info: Label = %Info
@onready var _pieces_button: Button = %PiecesButton
@onready var _links_button: Button = %LinksButton
@onready var _pile: MultiMesh = ($Pile as MultiMeshInstance3D).multimesh
@onready var _spawn: Marker3D = $Spawn
@onready var _camera_pivot: Node3D = $CameraPivot


func _ready() -> void:
	_launches = _count_launch()
	_block_shape.size = (_pile.mesh as BoxMesh).size
	_pile.instance_count = MAX_BLOCKS
	_pile.visible_instance_count = 0
	_add_blocks(CALM_BLOCKS, true)
	_pieces_button.pressed.connect(_measure_pieces)
	_links_button.pressed.connect(_measure_links)


func _process(delta: float) -> void:
	for i in _blocks.size():
		_pile.set_instance_transform(i, _blocks[i].get_global_transform_interpolated())
	_worst_ms = maxf(_worst_ms, delta * 1000.0)
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.5
		_info.text = _describe()
		_worst_ms = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_camera_pivot.rotate_y(-(event as InputEventScreenDrag).relative.x * 0.003)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _describe() -> String:
	var screen := DisplayServer.screen_get_size()
	var lines := PackedStringArray(
		[
			"СНОС · проверка сборки · версия %s" % _setting("application/config/version"),
			"FPS: %d   худший кадр: %.1f мс" % [Engine.get_frames_per_second(), _worst_ms],
			"Обломков: %d" % _blocks.size(),
			"Экран: %d×%d, %.0f Гц" % [screen.x, screen.y, DisplayServer.screen_get_refresh_rate()],
			(
				"Видеочип: %s, рендерер %s"
				% [
					RenderingServer.get_video_adapter_name(),
					RenderingServer.get_current_rendering_method()
				]
			),
			"Физика: %s   запуск №%d" % [_setting("physics/3d/physics_engine"), _launches],
		]
	)
	return "\n".join(lines) + "\n\n" + _report


func _setting(path: String) -> String:
	return str(ProjectSettings.get_setting(path))


func _set_busy(busy: bool) -> void:
	_pieces_button.disabled = busy
	_links_button.disabled = busy


## Adds waves of blocks that never sleep until the phone drops under 30 FPS.
func _measure_pieces() -> void:
	_set_busy(true)
	Input.vibrate_handheld(VIBRATION_MS)
	_clear_blocks()
	_report = "Замер обломков (никто не засыпает):\n"
	while _blocks.size() < MAX_BLOCKS:
		_add_blocks(WAVE, false)
		await get_tree().create_timer(WAVE_SECONDS * 0.5).timeout
		var frames := Engine.get_process_frames()
		var began := Time.get_ticks_usec()
		await get_tree().create_timer(WAVE_SECONDS * 0.5).timeout
		var seconds := (Time.get_ticks_usec() - began) / 1e6
		var fps := (Engine.get_process_frames() - frames) / seconds
		var physics_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		if _blocks.size() % (WAVE * 2) == 0 or fps < FLOOR_FPS:
			_report += "%d шт: %.0f FPS, физика %.1f мс\n" % [_blocks.size(), fps, physics_ms]
		if fps < FLOOR_FPS:
			break
	_report += "Готово"
	Input.vibrate_handheld(VIBRATION_MS)
	_clear_blocks()
	_add_blocks(CALM_BLOCKS, true)
	_set_busy(false)


func _measure_links() -> void:
	_set_busy(true)
	Input.vibrate_handheld(VIBRATION_MS)
	_report = "Замер связей (GDScript, один пересчёт):\n"
	for size in GRAPH_SIZES:
		await get_tree().process_frame
		var graph := _make_house_graph(size)
		var began := Time.get_ticks_usec()
		for run in GRAPH_RUNS:
			graph.solve()
		var ms := (Time.get_ticks_usec() - began) / 1000.0 / GRAPH_RUNS
		_report += (
			"%d частей, %d связей: %.2f мс\n" % [graph.mass.size(), graph.bond_a.size(), ms]
		)
	_report += "Готово"
	_set_busy(false)


## A solid stack four elements deep with about as many bonds per element as a real house.
func _make_house_graph(size: int) -> SupportGraph:
	var graph := SupportGraph.new()
	var depth := 4
	var width := 10
	var layer := depth * width
	for i in size:
		graph.add_element(50.0, i < layer)
		if i % width > 0:
			graph.add_bond(i - 1, i, 500.0)
		if i % layer >= width:
			graph.add_bond(i - width, i, 500.0)
		if i >= layer:
			graph.add_bond(i - layer, i, 2000.0)
	graph.build()
	return graph


func _add_blocks(count: int, can_sleep: bool) -> void:
	for n in count:
		var block := RigidBody3D.new()
		block.can_sleep = can_sleep
		block.mass = 20.0
		var shape := CollisionShape3D.new()
		shape.shape = _block_shape
		block.add_child(shape)
		block.position = (
			_spawn.position + Vector3((n % 5) * 0.8 - 1.6, (n / 10) * 0.8, (n / 5 % 2) * 0.8)
		)
		block.rotation = Vector3(n * 0.7, n * 1.1, n * 0.3)
		add_child(block)
		_blocks.append(block)
	_pile.visible_instance_count = _blocks.size()


func _clear_blocks() -> void:
	for block in _blocks:
		block.queue_free()
	_blocks.clear()
	_pile.visible_instance_count = 0


func _count_launch() -> int:
	var save := ConfigFile.new()
	save.load(SAVE_PATH)
	var launches := save.get_value("check", "launches", 0) as int + 1
	save.set_value("check", "launches", launches)
	save.save(SAVE_PATH)
	return launches
