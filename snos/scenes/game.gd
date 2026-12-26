class_name Game
extends Node3D
## Player, tools, buttons and light around whatever map there is to break.

const SLOW := 0.2
const MENU := "res://scenes/menu.tscn"

## What the menu has chosen. A scene with a map of its own plays that one, with all tools: for
## tests and for starting it right from the editor.
static var chosen: MapCard
## The order of the brigade that is to be done on its map, or none in the open game.
static var order: Order

@export var map_scene: PackedScene

var map: GameMap
## False while the map is still being put together.
var ready_to_play := false

var _slow := false
var _loading: LoadingScreen
var _taken: Array[String] = []
var _card: MapCard
## What the order needs beside the game; none in the open game.
var _job: Job

@onready var demolition: Worksite = $Demolition
@onready var player: Player = $Player
@onready var _keeper: FrameKeeper = $FrameKeeper
@onready var _hud: Hud = $Hud


func _ready() -> void:
	_card = _find_card()
	_loading = LoadingScreen.over(get_tree(), _card)
	map = (map_scene if map_scene else load(_card.scene) as PackedScene).instantiate()
	add_child(map)
	# The ground is shared by all maps, and the paths of the last one would still be on it.
	map.ground().set_shader_parameter("yard_map", null)
	($Daylight as Daylight).apply(StyleVariants.named(map.look), map.ground())
	($Ground as MeshInstance3D).material_override = map.ground()
	player.settle(order.start if order else map.start, map.borders)
	_equip()
	_keeper.demolition = demolition
	_keeper.sun = $Daylight/Sun
	_keeper.map = map
	_hud.speed.start(self, _keeper)
	_hud.panel.speed_test_asked.connect(_test_speed)
	_hud.touch.looked.connect(player.look)
	_hud.acted.connect(_act)
	_hud.stopped.connect(_stop_acting)
	_hud.pages.emptied.connect(_on_emptied)
	_hud.pages.covered.connect(func(entirely: bool) -> void: get_viewport().disable_3d = entirely)
	await _build()


func _exit_tree() -> void:
	get_viewport().disable_3d = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	Tuning.restore()


func _find_card() -> MapCard:
	if order:
		return order.card()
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
	if order:
		_begin_job()
	demolition.process_mode = Node.PROCESS_MODE_INHERIT
	player.process_mode = Node.PROCESS_MODE_INHERIT
	_hud.show_controls(true)
	_loading.finish()
	ready_to_play = true
	print("%s: ready to play" % map.name)


## The tools the menu has chosen, or all that the brigade has earned.
static func tools_along() -> Array[StringName]:
	return Career.tools() if order else Settings.tools()


## Gives the player the tools. In a running game what stays keeps its state.
func _equip() -> void:
	var all := map_scene != null and order == null
	var wanted := ToolCards.scenes(ToolCards.ids() if all else tools_along())
	if wanted == _taken:
		return
	_taken = wanted
	var scenes: Array[PackedScene] = []
	for path in wanted:
		scenes.append(load(path))
	player.equip(demolition, scenes)
	for item in player.tools:
		if not item.struck.is_connected(_on_struck):
			item.struck.connect(_on_struck)
		if (
			item.has_signal(&"count_changed")
			and not item.is_connected(&"count_changed", _count_red)
		):
			item.connect(&"count_changed", _count_red)
	_hud.show_tools(player.tools)
	_hud.show_tool(player.tool(), player.tool_index)
	_count_red()


func _on_struck() -> void:
	if _job:
		_job.foreman.struck()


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
	if _job:
		_begin_job()


## What was just bought is in the hand, or else the tool the order is made for.
func _begin_job() -> void:
	if _job == null:
		_job = Job.new(demolition, player, _hud)
		add_child(_job)
	Career.keep(null)
	_job.begin(order)
	var wanted := Career.newest if Career.newest else order.tool
	Career.newest = &""
	for i in player.tools.size():
		if player.tools[i].scene_file_path in ToolCards.scenes([wanted]):
			_take(i)


## All over again, from the place where one came in.
func _begin_again() -> void:
	restore()
	player.go_home()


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
		&"hand_in":
			_hand_in()
		&"again":
			_begin_again()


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
	var title := _card.title if _card else String(map.name)
	var page := PauseScreen.new(title, demolition.destroyed(), _job.foreman if _job else null)
	page.name = "Pause"
	page.asked.connect(_on_asked)
	_stop_for(page)


func _stop_for(page: Screen) -> void:
	get_tree().paused = true
	if player.tool().trigger:
		player.tool().release()
	_hud.show_controls(false)
	_hud.pages.push(page)


## The work is done and gets paid; `then` is what the player wants after that.
func _hand_in(then := &"brigade") -> void:
	if _job == null or not _job.is_due():
		return
	var bill := _job.foreman.bill()
	Career.settle(bill)
	_job.paid = true
	_hud.pages.clear()
	var page := BillScreen.new(bill, then)
	page.asked.connect(_on_asked)
	_stop_for(page)


## The way back from the last page. Behind a curtain or the loading screen it leads nowhere.
func _on_emptied() -> void:
	if ready_to_play:
		_go_on()


func _go_on() -> void:
	_equip()
	get_tree().paused = false
	_hud.show_controls(true)


func _on_asked(what: StringName) -> void:
	if not ready_to_play:
		return
	# Finished work is never thrown away: whatever comes next, it is paid before.
	if _job and _job.is_due() and what in [&"restart", &"brigade", &"open", &"menu"]:
		_hand_in(&"brigade" if what == &"restart" else what)
		return
	match what:
		&"restart":
			_equip()
			_begin_again()
			_hud.pages.clear()
			_go_on()
		&"hand_in":
			_hand_in()
		&"brigade" when Advice.is_new() and order == null:
			_start_order(Career.next())
		&"brigade":
			var brigade := BrigadeScreen.new()
			brigade.asked.connect(_on_asked)
			if _hud.pages.top() is BillScreen:  # that work is over, there is nothing to go back to
				_hud.pages.clear()
				brigade.leads_home = true
			_hud.pages.push(brigade)
		&"order":
			_start_order((_hud.pages.top() as BrigadeScreen).chosen())
		&"shop":
			_hud.pages.push(ShopScreen.for_order((_hud.pages.top() as BrigadeScreen).chosen()))
		&"tools":
			_hud.pages.push(ToolsScreen.new())
		&"settings":
			_hud.pages.push(SettingsScreen.new())
		&"open":
			_go_open()
		&"menu":
			_leave()


## Another order: on the same map the site is only put up again.
func _start_order(next: Order) -> void:
	if not ready_to_play or next == null or not Career.is_open(next):
		return
	ready_to_play = false
	Feel.play(self, &"go")
	order = next
	var card := next.card()
	if _card == null or _card.id != card.id:
		_hud.pages.hide()
		LoadingScreen.over(get_tree(), card).read_and_go([scene_file_path, card.scene])
		return
	await _hud.draw_curtain()
	_hud.pages.clear()  # under a page nothing of the site is drawn
	_card = card
	player.settle(next.start, map.borders)
	_equip()
	await _rehearse()
	restore()
	if _job == null:
		_begin_job()
	_go_on()
	_hud.lift_curtain()
	ready_to_play = true


## The order is dropped: the whole place and all tools are there, as if one came from the menu.
func _go_open() -> void:
	ready_to_play = false
	await _hud.draw_curtain()
	order = null
	_job.drop()
	_job = null
	Settings.change("last_map", String(_card.id))
	for card in Atlas.cards():
		if card.id == _card.id:
			chosen = card
	_card = _find_card()
	player.settle(map.start, map.borders)
	_hud.pages.clear()
	_equip()
	await _rehearse()
	restore()
	get_tree().paused = false
	_hud.show_controls(true)
	_hud.lift_curtain()
	ready_to_play = true


func _leave() -> void:
	if not ready_to_play:
		return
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
			if _job and _job.is_due():
				Career.keep(_job.foreman.bill())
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
