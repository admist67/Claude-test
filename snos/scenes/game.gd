class_name Game
extends Node3D
## Player, tools, buttons and light around whatever map there is to break.

const SLOW := 0.2
const HINT_TIME := 3.5
const TAKE := "take_"
const COUNTERS := (
	"FPS %d (мин. %d)\nДвижутся %d · обломков %d\n"
	+ "Расчёт связей %.1f мс\nФизика %.1f мс · видео %.1f мс\nКартинка %d%%"
)
const TOOLS: Array[PackedScene] = [
	preload("res://tools_player/hammer/hammer.tscn"),
	preload("res://tools_player/charge/charge.tscn"),
	preload("res://tools_player/cannon/cannon.tscn"),
	preload("res://tools_player/rocket/rocket.tscn"),
	preload("res://tools_player/saw/saw.tscn"),
	preload("res://tools_player/breaker/breaker.tscn"),
	preload("res://tools_player/winch/winch.tscn"),
	preload("res://tools_player/beacon/beacon.tscn"),
]

@export var map_scene: PackedScene

var map: GameMap
## False while the map is still being put together.
var ready_to_play := false

var _slow := false
var _was_waiting := false
var _worst_frame := 0.0
var _since := 0.0
var _hint_left := 0.0

@onready var demolition: Worksite = $Demolition
@onready var player: Player = $Player
@onready var _touch: TouchControls = $Hud/Touch
@onready var _panel: TuningPanel = $Hud/Safe/Panel
@onready var _counters: Label = $Hud/Safe/Counters
@onready var _destroyed: Label = $Hud/Safe/Destroyed
@onready var _hint: Label = $Hud/Safe/Hint
@onready var _speed: SpeedTest = $Hud/Safe/SpeedTest
@onready var _pause: Control = $Hud/Pause
@onready var _loading: Control = $Hud/Loading


func _ready() -> void:
	($Daylight as Daylight).apply(StyleVariants.ALL[0], SurfaceLibrary.solid("ground"))
	($Ground as MeshInstance3D).material_override = SurfaceLibrary.solid("ground")
	map = map_scene.instantiate()
	add_child(map)
	player.settle(map.start, map.borders)
	player.equip(demolition, TOOLS)
	($FrameKeeper as FrameKeeper).demolition = demolition
	($FrameKeeper as FrameKeeper).sun = $Daylight/Sun
	_speed.start(self, $FrameKeeper)
	_panel.speed_test_asked.connect(_test_speed)
	player.tools[1].connect(&"count_changed", _on_charges_changed)
	_make_buttons()
	_keep_off_the_notch()
	get_viewport().size_changed.connect(_keep_off_the_notch)
	($Hud/Pause/Center/Rows/Continue as Button).pressed.connect(_set_paused.bind(false))
	($Hud/Pause/Center/Rows/Restart as Button).pressed.connect(_start_over)
	await _build()


func _build() -> void:
	var bar: ProgressBar = $Hud/Loading/Center/Rows/Bar
	map.progressed.connect(func(part: float) -> void: bar.value = part)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	demolition.process_mode = Node.PROCESS_MODE_DISABLED
	_touch.visible = false
	await map.build(demolition)
	demolition.finish_map()
	await _rehearse()
	demolition.process_mode = Node.PROCESS_MODE_INHERIT
	player.process_mode = Node.PROCESS_MODE_INHERIT
	_touch.visible = not get_tree().paused
	_loading.visible = false
	ready_to_play = true
	print("%s: ready to play" % map.name)


## Shows all tools and what flies out of them for a few frames behind the loading screen.
func _rehearse() -> void:
	var stage := Node3D.new()
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	player.get_viewport().get_camera_3d().add_child(stage)
	stage.position = Vector3(0, 0, -4)
	for item in player.tools:
		item.visible = true
		item.position = Vector3(0, 0, -2)
		for scene in item.throws:
			var thing: Node3D = scene.instantiate()
			stage.add_child(thing)
			SurfaceLibrary.dress(thing)
	for i in 4:
		await get_tree().process_frame
	stage.queue_free()
	for item in player.tools:
		item.visible = item == player.tool()
		item.position = Vector3.ZERO


func restore() -> void:
	for item in player.tools:
		item.clear()
	demolition.restore()
	map.restore()


func _make_buttons() -> void:
	var icon := func(key: String) -> Texture2D: return load("res://ui/icons/%s.svg" % key)
	_touch.add_button(&"use", icon.call("hammer"), Vector2(180, 215), 82.0)
	_touch.add_button(&"jump", icon.call("jump"), Vector2(330, 110), 56.0)
	_touch.add_button(&"detonate", icon.call("blast"), Vector2(355, 270), 62.0)
	var actions: Array[StringName] = []
	var icons: Array[Texture2D] = []
	for i in player.tools.size():
		actions.append(TAKE + str(i))
		icons.append(player.tools[i].icon)
	_touch.add_strip(actions, icons)
	_show_tool()
	_touch.add_button(&"pause", icon.call("pause"), Vector2(62, 62), 40.0, false)
	_touch.add_button(&"reset", icon.call("reset"), Vector2(162, 62), 40.0, false)
	_touch.add_button(&"slow_motion", icon.call("slow"), Vector2(262, 62), 40.0, false)
	_touch.add_button(&"tune", icon.call("tune"), Vector2(362, 62), 40.0, false)
	_touch.change_button(&"detonate", {"shown": false, "lit": true})
	_touch.covered.append(_panel)
	_touch.looked.connect(player.look)
	_touch.pressed.connect(_act)
	_touch.released.connect(_stop_acting)


func _act(action: StringName) -> void:
	if action.begins_with(TAKE):
		player.take(action.trim_prefix(TAKE).to_int())
		_show_tool()
		return
	match action:
		&"use":
			player.tool().press()
		&"jump":
			player.jump()
		&"next_tool":
			player.take(player.tool_index + 1)
			_show_tool()
		&"detonate":
			player.tools[1].call(&"detonate")
		&"slow_motion":
			_slow = not _slow
			Engine.time_scale = SLOW if _slow else 1.0
			_touch.change_button(&"slow_motion", {"lit": _slow})
		&"reset":
			restore()
		&"tune":
			_panel.visible = not _panel.visible
			_touch.change_button(&"tune", {"lit": _panel.visible})
		&"pause":
			_set_paused(true)


func _stop_acting(action: StringName) -> void:
	if action == &"use":
		player.tool().release()


func _show_tool() -> void:
	_touch.change_button(&"use", {"icon": player.tool().icon})
	_hint.text = player.tool().hint
	_hint_left = HINT_TIME if _hint.text else 0.0
	for i in player.tools.size():
		_touch.change_button(StringName(TAKE + str(i)), {"lit": i == player.tool_index})


func _on_charges_changed(count: int) -> void:
	_touch.change_button(&"detonate", {"shown": count > 0, "note": str(count)})


func _set_paused(paused: bool) -> void:
	if not ready_to_play or _speed.busy:
		return
	get_tree().paused = paused
	_pause.visible = paused
	_touch.let_go()
	_touch.visible = not paused
	if paused:
		($Hud/Pause/Center/Rows/Continue as Button).grab_focus()


func _test_speed() -> void:
	_panel.visible = false
	_touch.let_go()
	_touch.visible = false
	await _speed.run()
	_touch.visible = true


func _start_over() -> void:
	restore()
	player.go_home()
	_set_paused(false)


func _keep_off_the_notch() -> void:
	var screen := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if OS.get_name() != "Android" or screen.x <= 0.0:
		return
	var scale_to_view := get_viewport().get_visible_rect().size.x / screen.x
	var side := maxf(safe.position.x, screen.x - safe.end.x) * scale_to_view
	for control: Control in [_touch, $Hud/Safe]:
		control.offset_left = side
		control.offset_right = -side


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready():
			_set_paused(true)


func _unhandled_input(event: InputEvent) -> void:
	if not ready_to_play:
		return
	for action: StringName in [&"use", &"detonate", &"slow_motion", &"pause", &"next_tool"]:
		if event.is_action_pressed(action):
			_act(action)
		elif event.is_action_released(action):
			_stop_acting(action)


func _process(delta: float) -> void:
	if not ready_to_play:
		return
	player.wish = _touch.stick
	_hint_left = maxf(_hint_left - delta / Engine.time_scale, 0.0)
	_hint.modulate.a = minf(_hint_left / 0.4, 1.0)
	_hint.visible = _hint_left > 0.0
	var wait := player.tool().waiting()
	if wait > 0.0 or _was_waiting:
		_touch.change_button(&"use", {"wait": wait})
	_was_waiting = wait > 0.0
	var real := delta / Engine.time_scale
	_worst_frame = maxf(_worst_frame, real)
	_since += real
	if _since < 0.5:
		return
	_counters.text = (
		COUNTERS
		% [
			Engine.get_frames_per_second(),
			roundi(1.0 / _worst_frame),
			demolition.moving_count(),
			demolition.debris_count(),
			demolition.solve_ms,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			($FrameKeeper as FrameKeeper).picture_ms,
			roundi(get_viewport().scaling_3d_scale * 100.0),
		]
	)
	_destroyed.text = "Разрушено %d%%" % roundi(demolition.destroyed() * 100.0)
	_since = 0.0
	_worst_frame = 0.0
