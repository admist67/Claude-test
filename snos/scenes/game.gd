class_name Game
extends Node3D
## Player, tools, buttons and light around whatever map there is to break.

const SLOW := 0.2
const MENU := "res://scenes/menu.tscn"

## What the menu has chosen. A scene with a map of its own plays that one, with all tools: for
## tests and for starting it right from the editor.
static var chosen: MapCard

@export var map_scene: PackedScene

var map: GameMap
## False while the map is still being put together.
var ready_to_play := false

var _slow := false
var _loading: LoadingScreen
var _taken: Array[String] = []

@onready var demolition: Worksite = $Demolition
@onready var player: Player = $Player
@onready var _keeper: FrameKeeper = $FrameKeeper
@onready var _hud: Hud = $Hud


func _ready() -> void:
	var card := _card()
	_loading = LoadingScreen.over(get_tree(), card)
	map = (map_scene if map_scene else load(card.scene) as PackedScene).instantiate()
	add_child(map)
	# The ground is shared by all maps, and the paths of the last one would still be on it.
	map.ground().set_shader_parameter("yard_map", null)
	($Daylight as Daylight).apply(StyleVariants.named(map.look), map.ground())
	($Ground as MeshInstance3D).material_override = map.ground()
	player.settle(map.start, map.borders)
	_equip()
	_keeper.demolition = demolition
	_keeper.sun = $Daylight/Sun
	_keeper.map = map
	_hud.speed.start(self, _keeper)
	_hud.panel.speed_test_asked.connect(_test_speed)
	_hud.touch.looked.connect(player.look)
	_hud.acted.connect(_act)
	_hud.stopped.connect(_stop_acting)
	_hud.pages.emptied.connect(_go_on)
	await _build()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Tuning.restore()


func _card() -> MapCard:
	if map_scene:
		for card in Atlas.cards():
			if card.scene == map_scene.resource_path:
				return card
		return null
	return chosen if chosen else Atlas.cards()[0]


func _build() -> void:
	map.progressed.connect(
		func(part: float) -> void: _loading.show_progress(lerpf(LoadingScreen.READING, 1.0, part))
	)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	demolition.process_mode = Node.PROCESS_MODE_DISABLED
	_hud.show_controls(false)
	await map.build(demolition)
	demolition.finish_map()
	_keeper.take_quality()
	await _rehearse()
	demolition.process_mode = Node.PROCESS_MODE_INHERIT
	player.process_mode = Node.PROCESS_MODE_INHERIT
	_hud.show_controls(true)
	_loading.finish()
	ready_to_play = true
	print("%s: ready to play" % map.name)


## Gives the player the tools the menu has chosen. In a running game what stays keeps its state.
func _equip() -> void:
	var wanted := ToolCards.scenes(ToolCards.ids() if map_scene else Settings.tools())
	if wanted == _taken:
		return
	_taken = wanted
	var scenes: Array[PackedScene] = []
	for path in wanted:
		scenes.append(load(path))
	player.equip(demolition, scenes)
	for item in player.tools:
		if (
			item.has_signal(&"count_changed")
			and not item.is_connected(&"count_changed", _count_red)
		):
			item.connect(&"count_changed", _count_red)
	_hud.show_tools(player.tools)
	_hud.show_tool(player.tool(), player.tool_index)
	_count_red()


## The tools that wait for the red button: the one in hand if it does, or else all of them.
func _waiting() -> Array[PlayerTool]:
	var list: Array[PlayerTool] = []
	for item in player.tools:
		if item.has_signal(&"count_changed") and item.call(&"count") > 0:
			if item == player.tool():
				return [item]
			list.append(item)
	return list


func _count_red(_count := 0) -> void:
	var all := 0
	for item in _waiting():
		all += item.call(&"count")
	_hud.show_charges(all)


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


## How long the graphics chip takes for a picture, for the counters.
func picture_ms() -> float:
	return _keeper.picture_ms


func _act(action: StringName) -> void:
	if action.begins_with(Hud.TAKE):
		_take(action.trim_prefix(Hud.TAKE).to_int())
		return
	match action:
		&"use":
			player.tool().press()
		&"jump":
			player.jump()
		&"next_tool":
			_take(player.tool_index + 1)
		&"detonate":
			for item in _waiting():
				item.call(&"detonate")
		&"slow_motion":
			_slow = not _slow
			Engine.time_scale = SLOW if _slow else 1.0
			_hud.light(&"slow_motion", _slow)
		&"reset":
			restore()
		&"tune":
			_hud.panel.visible = not _hud.panel.visible
			_hud.light(&"tune", _hud.panel.visible)
		&"pause":
			_pause()


func _stop_acting(action: StringName) -> void:
	if action == &"use":
		player.tool().release()


func _take(index: int) -> void:
	player.take(index)
	_hud.show_tool(player.tool(), player.tool_index)
	_count_red()


func _pause() -> void:
	if not ready_to_play or _hud.speed.busy or _hud.pages.top():
		return
	get_tree().paused = true
	if player.tool().trigger:
		player.tool().release()
	_hud.show_controls(false)
	var card := _card()
	var page := PauseScreen.new(card.title if card else String(map.name), demolition.destroyed())
	page.name = "Pause"
	page.asked.connect(_on_asked)
	_hud.pages.push(page)


## The last page of the pause is closed.
func _go_on() -> void:
	_equip()
	get_tree().paused = false
	_hud.show_controls(true)


func _on_asked(what: StringName) -> void:
	match what:
		&"restart":
			restore()
			player.go_home()
			_hud.pages.back()
		&"tools":
			_hud.pages.push(ToolsScreen.new())
		&"settings":
			_hud.pages.push(SettingsScreen.new())
		&"menu":
			_leave()


func _leave() -> void:
	ready_to_play = false
	await _hud.draw_curtain()
	get_tree().change_scene_to_file(MENU)


func _test_speed() -> void:
	_hud.panel.visible = false
	_hud.touch.let_go()
	_hud.touch.visible = false
	await _hud.speed.run()
	_hud.touch.visible = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready():
			_pause.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not ready_to_play:
		return
	for action: StringName in [&"use", &"detonate", &"slow_motion", &"pause", &"next_tool"]:
		# An analog trigger sends many events on its way: only the first one counts.
		if Input.is_action_just_pressed_by_event(action, event):
			_act(action)
		elif Input.is_action_just_released_by_event(action, event):
			_stop_acting(action)


func _process(delta: float) -> void:
	if not ready_to_play:
		return
	player.wish = _hud.touch.stick
	_hud.follow(self, delta / Engine.time_scale)
