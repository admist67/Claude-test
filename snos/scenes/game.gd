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
## Set together with the yard of the brigade as the chosen map: a tool or a modification that is
## tried there before it is bought.
static var to_try := &""
## Begin at the walls there that stand for trying things.
static var at_range := false
## Begin there in the seat of the excavator.
static var takes_ride := false

@export var map_scene: PackedScene

var map: GameMap
## False while the map is still being put together.
var ready_to_play := false

var _slow := false
var _loading: LoadingScreen
var _taken: Array[String] = []
## Something else is fitted than the file of the brigade says.
var _refitted := false
var _card: MapCard
## What the order needs beside the game; none in the open game.
var _job: Job
var _park: DiggerPark

@onready var demolition: Worksite = $Demolition
@onready var player: Player = $Player
@onready var _keeper: FrameKeeper = $FrameKeeper
@onready var _hud: Hud = $Hud


func _ready() -> void:
	Mods.trial = to_try
	to_try = &""
	_card = _find_card()
	_loading = LoadingScreen.over(get_tree(), _card)
	map = (map_scene if map_scene else load(_card.scene) as PackedScene).instantiate()
	add_child(map)
	_park = DiggerPark.new(demolition)
	_park.changed.connect(_show_hand)
	add_child(_park)
	# The ground is shared by all maps, and the paths of the last one would still be on it.
	map.ground().set_shader_parameter("yard_map", null)
	_set_weather()
	($Ground as MeshInstance3D).material_override = map.ground()
	player.settle(_start(), map.borders)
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


## In the villages around it is not always the evening of Lipovka.
func _set_weather() -> void:
	var look := order.look if order and order.look else map.look
	($Daylight as Daylight).apply(StyleVariants.named(look), map.ground())


func _start() -> Transform3D:
	if order:
		return order.start
	if (Mods.trial or at_range) and is_at_base():
		return map.call(&"trial_start")
	return map.start


## In the yard of the brigade: nothing is earned, and one has what the brigade has.
static func is_at_base() -> bool:
	return order == null and chosen != null and chosen.id == Atlas.BASE


func _exit_tree() -> void:
	Mods.trial = &""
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
	_offer_trial()
	demolition.process_mode = Node.PROCESS_MODE_INHERIT
	await _bring_digger()
	player.process_mode = Node.PROCESS_MODE_INHERIT
	_hud.show_controls(true)
	_loading.finish()
	ready_to_play = true
	print("%s: ready to play" % map.name)


## Near the place where one begins, if the brigade has one that drives.
func _bring_digger() -> void:
	await _park.bring(_start(), map.borders, is_at_base())
	if _park.seat:
		_park.seat.struck.connect(_on_struck.bind(_park.seat))
	if takes_ride:
		_park.board(player)
	takes_ride = false
	var knows: bool = Settings.value("rides") >= Settings.SPECS["rides"][2]
	if player.ride == null and _park.seat and Mods.trial == &"" and not knows:
		_hud.tell(Hud.HIRED if is_at_base() and not Digger.is_whole() else Hud.PARKED)


## The tools the menu has chosen, or all that the brigade has earned.
static func tools_along() -> Array[StringName]:
	if order:
		return Career.tools()
	if not is_at_base():
		return Settings.tools()
	return ToolCards.ids().filter(
		func(id: StringName) -> bool: return Career.owns(id) or id == Mods.trial
	)


## Gives the player the tools. In a running game what stays keeps its state.
func _equip() -> void:
	var all := map_scene != null and order == null
	var wanted := ToolCards.scenes(ToolCards.ids() if all else tools_along())
	if wanted == _taken:
		_fit_all()
		return
	_taken = wanted
	var scenes: Array[PackedScene] = []
	for path in wanted:
		scenes.append(load(path))
	player.equip(demolition, scenes)
	for item in player.tools:
		item.id = ToolCards.id_of(item.scene_file_path)
		if not item.struck.is_connected(_on_struck):
			item.struck.connect(_on_struck.bind(item))
		if (
			item.has_signal(&"count_changed")
			and not item.is_connected(&"count_changed", _count_red)
		):
			item.connect(&"count_changed", _count_red)
	_hud.show_tools(player.tools)
	_fit_all()
	_show_hand()


## Something may have been bought or fitted on a page.
func _fit_all() -> void:
	for item in player.tools:
		if item.mod != Mods.fitted(item.id):
			item.fit(Mods.fitted(item.id))
	_hud.show_modes(player.tool())


func _on_struck(by: PlayerTool) -> void:
	if _job:
		_job.foreman.struck(by)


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
	for prop in Search.props(order):
		stage.add_child(prop)
	for i in 4:
		await get_tree().process_frame
	stage.queue_free()
	for item in player.tools:
		item.visible = item == player.tool()
		item.position = Vector3.ZERO


## What is on trial is in the hand, and there is a button to buy it.
func _offer_trial() -> void:
	if Mods.trial == &"":
		return
	var mod := Mods.of(Mods.trial)
	var tool: StringName = mod.tool if mod else Mods.trial
	for i in player.tools.size():
		if player.tools[i].id == tool:
			_take(i)
			if mod:
				_fit(Mods.along(tool).find(mod.id) + 1)
	_hud.offer_to_buy(Mods.trial)


func _buy() -> void:
	if not Career.buy(Mods.trial):
		return
	Feel.play(self, &"bought")
	Settings.buzz(90, 0.9)
	Mods.trial = &""
	_hud.offer(&"")
	_hud.show_modes(player.tool())


func restore() -> void:
	for item in player.tools:
		item.clear()
	demolition.restore()
	map.restore()
	_park.go_home()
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
	player.go_home()
	restore()


## How long the graphics chip takes for a picture, for the counters.
func picture_ms() -> float:
	return _keeper.picture_ms


func _act(action: StringName) -> void:
	if action.begins_with(Hud.TAKE) and player.ride == null:
		_take(action.trim_prefix(Hud.TAKE).to_int())
		return
	if action.begins_with(Hud.MODE):
		_fit(action.trim_prefix(Hud.MODE).to_int())
		return
	match action:
		&"use":
			player.tool().press()
		&"jump":
			player.jump()
		&"next_tool" when player.ride == null:
			_take(player.tool_index + 1)
		&"board":
			_board()
		&"next_mode" when player.ride == null:
			var item := player.tool()
			_fit((Mods.along(item.id).find(item.mod) + 2) % (Mods.along(item.id).size() + 1))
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
		&"buy":
			_buy()


func _stop_acting(action: StringName) -> void:
	if action == &"use":
		player.tool().release()


## Another way for the tool in the hand to work: 0 as it was made, then its modifications.
func _fit(which: int) -> void:
	var item := player.tool()
	var mods := Mods.along(item.id)
	var wanted: StringName = mods[which - 1] if which else &""
	if wanted == item.mod:
		return
	if item.trigger:
		item.release()
	Mods.fit(item.id, wanted)
	_refitted = true
	item.fit(wanted)
	item.take_out()
	Feel.play(self, &"tick")
	_hud.show_modes(item)


func _take(index: int) -> void:
	player.take(index)
	_show_hand()


## What is in the hand now, or the levers of the excavator.
func _show_hand() -> void:
	_hud.show_ride(player.ride)
	_hud.show_tool(player.tool(), player.tool_index)
	_count_red()


func _board() -> void:
	if _park.is_near(player):
		_park.board(player)
		Settings.change("rides", Settings.value("rides") + 1)


func _pause() -> void:
	if not ready_to_play or _hud.speed.busy or _hud.pages.top():
		return
	var title := _card.title if _card else String(map.name)
	var foreman := _job.foreman if _job else null
	var page := PauseScreen.new(title, demolition.destroyed(), foreman, is_at_base())
	page.name = "Pause"
	page.asked.connect(_on_asked)
	_stop_for(page)


## Every way out of the game goes over a page, or the phone puts it away.
func _write_fitted() -> void:
	if _refitted:
		_refitted = false
		Career.save()


func _stop_for(page: Screen) -> void:
	_write_fitted()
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
	if Career.owns(Mods.trial):  # bought on a page meanwhile
		Mods.trial = &""
		_hud.offer(&"")
	elif Mods.trial:
		_hud.offer_to_buy(Mods.trial)
	get_tree().paused = false
	_hud.show_controls(true)


func _on_asked(what: StringName) -> void:
	if not ready_to_play:
		return
	# Finished work is never thrown away: whatever comes next, it is paid before.
	if _job and _job.is_due() and what in [&"restart", &"brigade", &"open", &"base", &"menu"]:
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
			var brigade := BrigadeScreen.new(order != null and order.side != "")
			brigade.asked.connect(_on_asked)
			if _hud.pages.top() is BillScreen:  # that work is over, there is nothing to go back to
				_hud.pages.clear()
				brigade.leads_home = true
			_hud.pages.push(brigade)
		&"order":
			_start_order((_hud.pages.top() as BrigadeScreen).chosen())
		&"shop":
			_open_shop()
		&"mods":
			_open_mods((_hud.pages.top() as ShopScreen).told())
		&"try" when _hud.pages.top() is ModsScreen:
			_try((_hud.pages.top() as ModsScreen).touched())
		&"try":
			_try((_hud.pages.top() as ShopScreen).told())
		&"tools":
			_hud.pages.push(ToolsScreen.new())
		&"settings":
			_hud.pages.push(SettingsScreen.new())
		&"open":
			_go_open()
		&"base":
			Menu.opens = &"base"
			_leave()
		&"menu":
			_leave()


## Nothing that is not finished yet may be lost for a look at a tool.
func _can_try() -> bool:
	return _job == null or _job.paid


func _open_shop() -> void:
	var brigade := _hud.pages.top() as BrigadeScreen
	var shop := ShopScreen.for_order(brigade.chosen() if brigade else null)
	shop.can_try = _can_try()
	shop.asked.connect(_on_asked)
	_hud.pages.push(shop)


func _open_mods(tool: StringName) -> void:
	var mods := ModsScreen.new(tool)
	mods.can_try = _can_try()
	mods.asked.connect(_on_asked)
	_hud.pages.push(mods)


## To the yard of the brigade with something that is not bought yet.
func _try(what: StringName) -> void:
	if not ready_to_play:
		return
	Feel.play(self, &"go")
	if is_at_base():
		ready_to_play = false
		await _hud.draw_curtain()
		Mods.trial = what
		_hud.pages.clear()
		_equip()
		await _rehearse()
		player.settle(_start(), map.borders)
		restore()
		_offer_trial()
		_go_on()
		await _bring_digger()
		_hud.lift_curtain()
		ready_to_play = true
		return
	ready_to_play = false
	order = null
	chosen = Atlas.base()
	to_try = what
	at_range = true
	_hud.pages.hide()
	LoadingScreen.over(get_tree(), chosen).read_and_go([scene_file_path, chosen.scene])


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
	_set_weather()
	_equip()
	await _rehearse()
	restore()
	if _job == null:
		_begin_job()
	_go_on()
	await _bring_digger()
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
	_set_weather()
	_hud.pages.clear()
	_equip()
	await _rehearse()
	restore()
	get_tree().paused = false
	await _bring_digger()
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
			_write_fitted()
			_pause.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not ready_to_play:
		return
	for action: StringName in [
		&"use", &"detonate", &"slow_motion", &"pause", &"next_tool", &"next_mode", &"board"
	]:
		# An analog trigger sends many events on its way: only the first one counts.
		if Input.is_action_just_pressed_by_event(action, event):
			_act(action)
		elif Input.is_action_just_released_by_event(action, event):
			_stop_acting(action)


func _process(delta: float) -> void:
	if not ready_to_play:
		return
	player.wish = _hud.touch.stick
	_hud.show_board(_park.is_near(player))
	_hud.follow(self, delta / Engine.time_scale)
