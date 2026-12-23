extends Node3D
## Test ground of stage 4: a wall of every material, one simple house, hammer and explosives.

const GREENERY := "res://maps/village/style/"
const HOUSE_AT := Vector3(-6.6, 0, -8.4)
## Walls stand on an arc round the start: building, angle in degrees, distance.
const WALLS := [
	["test_brick_wall", 6.0, 9.5],
	["test_log_wall", 37.0, 9.5],
	["test_concrete", 68.0, 9.8],
	["test_glass", 99.0, 9.0],
	["test_metal", 128.0, 9.0],
]
const TREES := [
	[0, -19.0, -15.0, 1.0],
	[1, -9.0, -25.0, 1.1],
	[2, 4.0, -23.0, 0.9],
	[0, 15.0, -20.0, 1.0],
	[1, 25.0, -7.0, 1.0],
	[2, 22.0, 9.0, 1.0],
	[0, 9.0, 23.0, 1.1],
	[1, -12.0, 21.0, 1.0],
	[2, -24.0, 4.0, 1.0],
	[0, -33.0, -24.0, 1.2],
	[1, 32.0, -28.0, 1.2],
	[0, 36.0, 21.0, 1.2],
]
const TUFTS := 1500
const SLOW := 0.2
const TAKE := "take_"
const COUNTERS := "FPS %d (мин. %d)\nДвижутся %d · обломков %d\nРасчёт связей %.1f мс\nФизика %.1f мс · картинка %d%%"

var _slow := false
var _was_waiting := false
var _worst_frame := 0.0
var _shown_fps := 0
var _since := 0.0

@onready var demolition: Demolition = $Demolition
@onready var player: Player = $Player
@onready var _touch: TouchControls = $Hud/Touch
@onready var _panel: TuningPanel = $Hud/Safe/Panel
@onready var _counters: Label = $Hud/Safe/Counters
@onready var _destroyed: Label = $Hud/Safe/Destroyed
@onready var _pause: Control = $Hud/Pause


func _ready() -> void:
	($Daylight as Daylight).apply(StyleVariants.ALL[0], SurfaceLibrary.solid("ground"))
	($Ground as MeshInstance3D).material_override = SurfaceLibrary.solid("ground")
	_plant()
	demolition.add_building("test_house", Transform3D(Basis(Vector3.UP, 0.62), HOUSE_AT))
	for wall: Array in WALLS:
		var angle := deg_to_rad(wall[1])
		var at := Vector3(sin(angle), 0, -cos(angle)) * float(wall[2])
		demolition.add_building(wall[0], Transform3D(Basis(Vector3.UP, -angle), at))
	var hands: Array[PackedScene] = [
		preload("res://tools_player/hammer/hammer.tscn"),
		preload("res://tools_player/charge/charge.tscn"),
		preload("res://tools_player/cannon/cannon.tscn"),
		preload("res://tools_player/rocket/rocket.tscn"),
	]
	player.equip(demolition, hands)
	($FrameKeeper as FrameKeeper).demolition = demolition
	player.tools[1].connect(&"count_changed", _on_charges_changed)
	_make_buttons()
	_keep_off_the_notch()
	get_viewport().size_changed.connect(_keep_off_the_notch)
	($Hud/Pause/Center/Rows/Continue as Button).pressed.connect(_set_paused.bind(false))
	($Hud/Pause/Center/Rows/Restart as Button).pressed.connect(_start_over)


func restore() -> void:
	player.tools[1].call(&"clear")
	demolition.restore()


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
	for i in player.tools.size():
		_touch.change_button(StringName(TAKE + str(i)), {"lit": i == player.tool_index})


func _on_charges_changed(count: int) -> void:
	_touch.change_button(&"detonate", {"shown": count > 0, "note": str(count)})


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	_pause.visible = paused
	_touch.let_go()
	_touch.visible = not paused
	if paused:
		($Hud/Pause/Center/Rows/Continue as Button).grab_focus()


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
	for action: StringName in [&"use", &"detonate", &"slow_motion", &"pause", &"next_tool"]:
		if event.is_action_pressed(action):
			_act(action)
		elif event.is_action_released(action):
			_stop_acting(action)


func _process(delta: float) -> void:
	player.wish = _touch.stick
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
			roundi(get_viewport().scaling_3d_scale * 100.0),
		]
	)
	_destroyed.text = "Разрушено %d%%" % roundi(demolition.destroyed() * 100.0)
	_since = 0.0
	_worst_frame = 0.0


func _plant() -> void:
	for tree: Array in TREES:
		var node: Node3D = load(GREENERY + "tree_%d.glb" % tree[0]).instantiate()
		var turn := Basis(Vector3.UP, tree[1] * 1.7).scaled(Vector3.ONE * tree[3])
		node.transform = Transform3D(turn, Vector3(tree[1], 0, tree[2]))
		add_child(node)
		SurfaceLibrary.dress(node)
	var source: Node3D = load(GREENERY + "grass_0.glb").instantiate()
	var tuft := (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	source.free()
	SurfaceLibrary.dress_mesh(tuft)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = tuft
	field.instance_count = TUFTS
	for i in TUFTS:
		var angle := random.randf() * TAU
		var far := 13.5 + 24.0 * pow(random.randf(), 1.3)
		var turn := Basis(Vector3.UP, random.randf() * TAU)
		var size := random.randf_range(0.6, 1.3)
		var spot := Vector3(sin(angle) * far, 0, cos(angle) * far)
		field.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * size), spot))
	var grass := MultiMeshInstance3D.new()
	grass.multimesh = field
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)
