extends SceneTree
## Every page of the interface, the way into the game and back:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_menu.gd

const FILE := "user://test_settings.cfg"
const PHONE := Vector2i(1206, 540)
const MAP := "test_ground"
const LEFT_BEHIND: Array[StringName] = [&"charge", &"saw", &"beacon"]
const SIDES: Array[Side] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]

var _failed := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.size = PHONE
	_test_settings()
	await _open_menu()
	await _test_pages()
	await _test_every_way_back()
	await _test_swiping()
	await _test_choosing_tools()
	var nodes := await _test_a_round()
	_check(await _test_a_round() <= nodes, "a second round leaves no more nodes than the first")
	_check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) < 1.0, "no nodes are lost")
	DirAccess.remove_absolute(FILE)
	print("menu: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await process_frame


func _write(text: String) -> void:
	FileAccess.open(FILE, FileAccess.WRITE).store_string(text)
	Settings.read()


func _test_settings() -> void:
	Settings.file = FILE
	for broken: String in [
		"", "[game\nquality=", "\u0001\u0002{{{", '[game]\nquality="best"\nfps=[]\n'
	]:
		_write(broken)
		_check(
			Settings.value("quality") == 0 and Settings.value("fps") == 60, "nonsense is ignored"
		)
	_write('[game]\nlook=99.0\nbuttons=1\nloud_all=nan\nleft_behind=[1, "saw", null]\n')
	_check(Settings.value("look") == 2.5, "too much is cut to the most")
	_check(Settings.value("buttons") == 1.0, "a whole number is good enough")
	_check(Settings.value("loud_all") == 1.0, "no number is no loudness")
	_check(Settings.tools().size() == ToolCards.ALL.size() - 1, "only names of tools are kept")
	_write('[game]\nleft_behind=["%s"]\n' % '", "'.join(ToolCards.ids()))
	_check(Settings.tools() == ToolCards.ids(), "with nothing left everything is taken")
	_write("")
	Settings.change("look", 1.7)
	Settings.change("fps", 30)
	Settings.change("loud_effects", 0.5)
	Settings.read()
	_check(Settings.value("look") == 1.7, "a change survives the end of the game")
	_check(Engine.max_fps == 30, "the limit of frames is obeyed after a start")
	var bus := AudioServer.get_bus_index(&"Effects")
	_check(AudioServer.get_bus_volume_db(bus) < -9.0, "half as loud is quieter")
	Settings.restore()
	_check(Engine.max_fps == 60 and Settings.value("look") == 1.0, "restoring puts all back")


func _open_menu() -> void:
	change_scene_to_file("res://scenes/menu.tscn")
	await scene_changed
	await _wait(0.4)


func _pages() -> ScreenStack:
	if current_scene is Game:
		return current_scene.get_node("Hud/Pages")
	return (current_scene as Menu).pages


## With `frames` it does not wait for the page to come to rest, only for so many frames.
func _press(path: String, frames := 0) -> void:
	var button: Button = _pages().top().find_child(path, true, false)
	_check(button != null and button.is_visible_in_tree(), "there is a button %s" % path)
	if button:
		await _tap(button.get_global_rect().get_center(), frames)


func _tap(at: Vector2, frames := 0) -> void:
	_touch(at, true)
	await _wait(0.05)
	_touch(at, false)
	for i in frames:
		await process_frame
	if frames == 0:
		await _wait(0.35)


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_final_transform() * at
	event.pressed = down
	Input.parse_input_event(event)


func _drag(at: Vector2, moved: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = root.get_final_transform() * at
	event.relative = root.get_final_transform().basis_xform(moved)
	Input.parse_input_event(event)


func _key(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _wait(0.3)


## The pages are opened by a finger; a gamepad has to get to every button on each of them.
func _test_pages() -> void:
	_check(_pages().top() is MainScreen, "the menu begins with the main page")
	_check_focus("main page")
	for way: Array in [
		["Play", MapsScreen],
		["Tools", ToolsScreen],
		["Settings", SettingsScreen],
		["Exit", AskScreen]
	]:
		await _press(way[0])
		_check(is_instance_of(_pages().top(), way[1]), "%s opens its page" % way[0])
		_check_focus(way[0])
		if way[0] == "Settings":
			for i in SettingsScreen.TABS.size():
				(_pages().top() as SettingsScreen).show_tab(i)
				await _wait(0.1)
				_check_focus("settings, tab %d" % i)
		_pages().back()
		await _wait(0.3)
		_check(_pages().depth() == 1, "%s closes again" % way[0])
		_check_focus("main page after %s" % way[0])


## What has the focus belongs to the page on top, and from there every button can be reached.
func _check_focus(where: String) -> void:
	var page := _pages().top()
	var focus := root.gui_get_focus_owner()
	_check(focus != null and page.is_ancestor_of(focus), "%s: something has the focus" % where)
	if focus == null:
		return
	var reached: Array[Control] = [focus]
	var next := 0
	while next < reached.size():
		for side in SIDES:
			var beside := reached[next].find_valid_focus_neighbor(side)
			if beside and beside not in reached:
				reached.append(beside)
		next += 1
	for button: BaseButton in page.find_children("*", "BaseButton", true, false):
		if button.is_visible_in_tree() and not button.disabled:
			_check(button in reached, "%s: a gamepad gets to %s" % [where, button.name])


func _test_every_way_back() -> void:
	await _press("Play")
	await _press("Back")
	_check(_pages().depth() == 1, "the button goes back")
	await _press("Play")
	await _press("Tools")
	_check(_pages().depth() == 3, "the tools open over the maps")
	await _key(&"ui_cancel")
	_check(_pages().top() is MapsScreen, "Escape goes one step back")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.3)
	_check(_pages().top() is MainScreen, "Android's gesture goes one step back")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.3)
	_check(_pages().top() is AskScreen, "at the end it asks before leaving")
	await _press("No")
	_check(_pages().depth() == 1, "and one can stay")
	for i in 2:
		root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		for k in 3:
			await process_frame
	await _wait(0.4)
	_check(_pages().top().is_visible_in_tree(), "two quick gestures do not lose the main page")


func _test_swiping() -> void:
	await _press("Play")
	var maps: MapsScreen = _pages().top()
	var row := maps.row_of_maps
	var middle := row.get_global_rect().get_center()
	_check(row.index == 0, "the first map is chosen at first")
	_touch(middle, true)
	for i in 10:
		_drag(middle - Vector2(30.0 * (i + 1), 0), Vector2(-30, 0))
		await process_frame
	_touch(middle - Vector2(300, 0), false)
	await _wait(0.6)
	_check(row.index == 1, "a swipe chooses the next map")
	_check(maps.chosen() == Atlas.cards()[1], "and tells which")
	await _tap(row.tiles[0].get_global_rect().get_center())
	await _wait(0.4)
	_check(row.index == 0, "a tap chooses a map")
	await _key(&"ui_right")
	_check(row.index == 1, "a gamepad chooses a map")
	_check_focus("maps")
	await _press("Back")


func _test_choosing_tools() -> void:
	await _press("Tools")
	await _press("Rocket")
	await _press("Saw")
	_check(Settings.tools() == ToolCards.ids(), "the first touch only tells about a tool")
	var tile: Control = _pages().top().find_child("Cannon", true, false)
	await _tap(tile.get_global_rect().position + Vector2(tile.size.x - 30, 30))
	_check(&"cannon" not in Settings.tools(), "a touch on the tick leaves it")
	await _press("Cannon")
	_check(&"cannon" in Settings.tools(), "and the next touch takes it again")
	for id in ToolCards.ids():
		await _choose(id)
	_check(Settings.tools().size() == 1, "the last tool cannot be left")
	await _press("All")
	_check(Settings.tools() == ToolCards.ids(), "all can be taken at once")
	_check_focus("tools after taking all")
	for id in LEFT_BEHIND:
		await _choose(id)
	Settings.read()
	var along := ToolCards.ALL.size() - LEFT_BEHIND.size()
	_check(Settings.tools().size() == along, "the choice of tools is remembered")
	await _press("Back")


## The first touch asks what it is, the second one takes it along or leaves it.
func _choose(id: StringName) -> void:
	var key := String(id).to_pascal_case()
	var tile: ToolTile = _pages().top().find_child(key, true, false)
	if not tile.told:
		await _press(key)
	await _press(key)


## Menu, game with some tools, pause with all its pages, menu. Returns how many nodes there are.
func _test_a_round() -> float:
	for id in ToolCards.ids():
		Settings.take_tool(id, id not in LEFT_BEHIND)
	await _press("Play")
	var maps: MapsScreen = _pages().top()
	for i in Atlas.cards().size():
		if String(Atlas.cards()[i].id) == MAP:
			maps.row_of_maps.choose(i)
	await _press("Start", 3)
	_check(is_instance_valid(LoadingScreen.current), "the loading screen comes at once")
	var game := await _game()
	_check(Settings.value("last_map") == MAP, "the map is remembered")
	_check(game.map.scene_file_path == Game.chosen.scene, "the chosen map is played")
	_check(_scenes(game) == ToolCards.scenes(Settings.tools()), "with exactly the chosen tools")
	game._act(&"detonate")
	await _test_pause(game)
	await _press("Menu")
	while not current_scene is Menu:
		await process_frame
	_check(not paused and Engine.time_scale == 1.0, "the menu runs at the usual speed")
	_check(Tuning.value("blast") == 1.0, "the knobs of the test panel are back")
	_check(Engine.physics_ticks_per_second == FrameKeeper.TICKS, "and so are the ticks")
	await _wait(3.0)
	return Performance.get_monitor(Performance.OBJECT_NODE_COUNT)


func _game() -> Game:
	while not (current_scene is Game and (current_scene as Game).ready_to_play):
		await process_frame
	await _wait(0.5)
	_check(LoadingScreen.current == null, "the loading screen is gone")
	return current_scene


func _scenes(game: Game) -> Array[String]:
	var list: Array[String] = []
	for tool in game.player.tools:
		list.append(tool.scene_file_path)
	return list


func _test_pause(game: Game) -> void:
	Tuning.change("blast", 2.0)
	game._act(&"slow_motion")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	_check(paused and _pages().top() is PauseScreen, "Android's gesture opens the pause")
	_check_focus("pause")
	await _press("Settings")
	_check(_pages().top() is SettingsScreen, "the settings open from the pause")
	await _key(&"ui_cancel")
	await _press("Tools")
	await _choose(&"charge")
	await _key(&"ui_cancel")
	await _press("Continue")
	_check(not paused and _pages().top() == null, "the game goes on")
	var along := ToolCards.ALL.size() - LEFT_BEHIND.size() + 1
	_check(game.player.tools.size() == along, "with the tool taken along in the pause")
	game._act(&"take_1")
	_check(game.player.tool().has_signal(&"count_changed"), "and it can be used")
	await _test_charges_in_the_pause(game)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _wait(0.4)
	_check(paused, "leaving the app pauses the game")
	await _key(&"pause")
	_check(not paused, "Start ends the pause")
	await _key(&"pause")
	_check(paused, "and begins it")


## Charges on a wall stay there, with their button, whatever else is taken along.
func _test_charges_in_the_pause(game: Game) -> void:
	var tool := game.player.tool()
	tool._placed.append(Node3D.new())
	tool._riders.append({})
	tool._homes.append(Transform3D.IDENTITY)
	tool.count_changed.emit(1)
	await _key(&"pause")
	await _press("Tools")
	await _choose(&"saw")
	await _key(&"ui_cancel")
	await _press("Continue")
	var button: Dictionary = game._hud.touch._buttons[&"detonate"]
	_check(button.shown and button.note == "1", "the red button stays while charges are placed")
	_check(game.player.tool() == tool, "the tool in the hand stays there")
	tool.clear()
