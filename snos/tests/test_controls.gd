extends SceneTree
## Fingers on the glass drive the whole scene: godot --headless --fixed-fps 60 --path . -s res://tests/test_controls.gd

const CUTOUT := 100.0

var _failed := 0
var _scene: Node3D
var _player: Player
var _demolition: Demolition
var _screen := Vector2.ZERO


func _initialize() -> void:
	_run()


func _run() -> void:
	Settings.file = "user://test_settings.cfg"
	DirAccess.remove_absolute(Settings.file)
	Settings.read()
	Look.pretended_cutout = CUTOUT  # as on a phone with a camera in the glass
	_scene = load("res://scenes/gyms/test_ground.tscn").instantiate()
	root.add_child(_scene)
	_player = _scene.get_node("Player")
	_demolition = _scene.get_node("Demolition")
	_demolition.patient = true
	await _wait(0.5)
	_screen = root.get_visible_rect().size
	await _test_walk_and_look()
	await _test_hammer_through_the_glass()
	await _test_charge()
	await _test_guns()
	await _test_machines()
	await _test_beacon()
	await _test_barrel()
	await _test_reset_and_pause()
	await _test_other_hands()
	print("controls: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = root.get_final_transform() * at
	event.pressed = down
	Input.parse_input_event(event)


func _drag(finger: int, at: Vector2, moved: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = root.get_final_transform() * at
	event.relative = root.get_final_transform().basis_xform(moved)
	Input.parse_input_event(event)


## Offsets as in the scene: from the right bottom corner, or from the right top one.
func _tap(offset: Vector2, low := true, hold := 0.1) -> void:
	var at := Vector2(_screen.x - CUTOUT - offset.x, _screen.y - offset.y if low else offset.y)
	_touch(5, at, true)
	await _wait(hold)
	_touch(5, at, false)
	await _wait(0.05)


## The strip of tools stands at the bottom middle.
func _take(tool: int) -> void:
	var glass: TouchControls = _scene.get_node("Hud/Touch")
	var at := glass.strip_place(tool)
	await _tap(Vector2(glass.size.x - at.x, glass.size.y - at.y))
	_check(_player.tool_index == tool, "the strip gives tool %d" % tool)


func _test_walk_and_look() -> void:
	var from := _player.global_position
	_touch(0, Vector2(250, 500), true)
	_touch(1, Vector2(1000, 300), true)
	_drag(0, Vector2(250, 380), Vector2(0, -120))
	await _wait(1.0)
	var way := _player.global_position - from
	_check(way.z < -3.0, "the joystick pushed forward runs forward, went %.1v" % way)
	var before: float = _player.get("_yaw")
	_drag(1, Vector2(1100, 300), Vector2(100, 0))
	await _wait(0.1)
	_check(float(_player.get("_yaw")) < before - 0.2, "swiping right looks right while walking")
	_touch(0, Vector2(250, 380), false)
	_touch(1, Vector2(1100, 300), false)
	await _wait(0.8)
	from = _player.global_position
	await _wait(0.3)
	_check(from.distance_to(_player.global_position) < 0.05, "lifting the thumb stops")
	await _tap(Vector2(330, 110))
	_check(_player.global_position.y > 0.1, "the jump button jumps")
	await _wait(1.0)


func _stand(at: Vector3, target: Vector3) -> void:
	_player.global_position = at
	var way := (target - at - Vector3.UP * Player.EYES).normalized()
	_player.set("_yaw", atan2(-way.x, -way.z))
	_player.set("_pitch", asin(way.y))
	await _wait(0.2)


func _test_hammer_through_the_glass() -> void:
	await _stand(Vector3(6.6, 0, 1.0), Vector3(8.9, 1.2, 1.4))
	await _tap(Vector2(180, 215), true, 2.2)
	await _wait(0.5)
	_check(_demolition.destroyed() > 0.0, "holding the hit button breaks the window")
	print("window after two blows: debris %d" % _demolition.debris_count())


func _test_charge() -> void:
	await _stand(Vector3(0.8, 0, -7.4), Vector3(1.0, 0.9, -9.5))
	await _take(1)
	await _wait(0.4)
	var before := _demolition.destroyed()
	await _tap(Vector2(180, 215))
	await _wait(0.4)
	await _tap(Vector2(355, 270))
	await _wait(2.0)
	print(
		(
			"brick wall after one charge: destroyed %.1f%% more"
			% ((_demolition.destroyed() - before) * 100.0)
		)
	)
	_check(
		_demolition.destroyed() > before + 0.02, "a charge set and fired by touch blows the wall"
	)


func _test_guns() -> void:
	for shot: Array in [
		[2, "cannon", Vector3(3.2, 0, -3.8), Vector3(5.7, 1.2, -7.6)],
		[3, "rocket launcher", Vector3(3.2, 0, -1.0), Vector3(8.7, 1.4, -2.3)],
	]:
		await _stand(shot[2], shot[3])
		await _take(shot[0])
		await _wait(0.5)
		var before := _demolition.destroyed()
		await _tap(Vector2(180, 215))
		await _wait(2.0)
		var more := (_demolition.destroyed() - before) * 100.0
		print("one shot of the %s: destroyed %.2f%% more" % [shot[1], more])
		_check(more > 0.05, "the %s breaks what it is aimed at" % shot[1])


func _test_machines() -> void:
	for work: Array in [
		[4, "saw", Vector3(5.0, 0, -6.3), Vector3(5.9, 1.2, -7.6), 4.0],
		[5, "breaker", Vector3(0.9, 0, -8.2), Vector3(1.0, 1.4, -9.5), 3.0],
		[6, "winch", Vector3(0.8, 0, -1.5), Vector3(1.0, 1.4, -9.5), 3.0],
		[8, "disc launcher", Vector3(6.6, 0, 1.0), Vector3(8.9, 1.2, 1.4), 2.0],
	]:
		await _tap(Vector2(362, 62), false)  # everything whole again
		await _stand(work[2], work[3])
		await _take(work[0])
		await _wait(0.4)
		var before := _demolition.destroyed()
		await _tap(Vector2(180, 215), true, work[4])
		await _wait(1.0)
		var more := (_demolition.destroyed() - before) * 100.0
		print("%.0f seconds with the %s: destroyed %.2f%% more" % [work[4], work[1], more])
		_check(more > 0.01, "the %s breaks what it is held against" % work[1])
	_check(
		(_player.tools[6].get_node("Cable") as Node3D).visible == false,
		"the cable is wound up once the button is let go"
	)


func _test_beacon() -> void:
	await _stand(Vector3(3.2, 0, -1.0), Vector3(-4.0, 1.6, -7.0))
	await _take(7)
	await _wait(0.4)
	var before := _demolition.destroyed()
	await _tap(Vector2(180, 215))
	await _wait(1.0)
	_check(not get_nodes_in_group(Demolition.RUBBLE).is_empty(), "the beacon is thrown")
	_check(_demolition.destroyed() == before, "a beacon alone breaks nothing")
	await _wait(5.0)
	var more := (_demolition.destroyed() - before) * 100.0
	print("one bomb: destroyed %.2f%% more" % more)
	_check(more > 1.0, "a bomb falls on the beacon")


## A barrel at the wall, a walk back with powder behind the heels, the red button.
func _test_barrel() -> void:
	await _tap(Vector2(362, 62), false)  # everything whole again
	await _stand(Vector3(0.8, 0, -7.4), Vector3(1.0, 0.2, -9.5))
	await _take(9)
	await _wait(0.4)
	await _tap(Vector2(180, 215))
	await _wait(0.3)
	var tool := _player.tool()
	_check(tool.call(&"count") == 1, "a barrel is put down")
	_touch(0, Vector2(250, 500), true)
	_drag(0, Vector2(250, 620), Vector2(0, 120))
	await _wait(1.2)
	_touch(0, Vector2(250, 620), false)
	await _wait(0.3)
	var trail: PowderTrail = tool.get(&"_trail")
	var tip := trail.near(_player.global_position, 0.8)
	_check(tip >= 0, "powder has fallen up to the feet of the player")
	var before := _demolition.destroyed()
	await _tap(Vector2(355, 270))
	await _wait(0.6)
	_check(trail.burning(), "the red button lights the powder")
	_check(_demolition.destroyed() == before, "the barrel waits for the fire")
	await _wait(5.0)
	var more := (_demolition.destroyed() - before) * 100.0
	print("one barrel: destroyed %.2f%% more" % more)
	_check(more > 1.0, "the fire has run to the barrel, and the wall is open")
	_check(tool.call(&"count") == 0 and not trail.burning(), "nothing burns any more")


func _test_reset_and_pause() -> void:
	await _tap(Vector2(362, 62), false)
	_check(_demolition.destroyed() == 0.0, "the reset button restores the map")
	await _wait(0.1)
	_check(get_nodes_in_group(Demolition.RUBBLE).is_empty(), "the reset takes away spent balls")
	await _tap(Vector2(262, 62), false)
	_check((_scene.get_node("Hud/Safe/Panel") as Control).visible, "the panel opens")
	await _tap(Vector2(262, 62), false)
	await _tap(Vector2(162, 62), false)
	_check(Engine.time_scale < 1.0, "slow motion turns on")
	await _tap(Vector2(162, 62), false)
	_check(Engine.time_scale == 1.0, "slow motion turns off")
	await _tap(Vector2(62, 62), false)
	_check(paused, "the pause button pauses")
	(_scene.get_node("Hud/Pages") as ScreenStack).back()
	_check(not paused, "going back from the pause goes on")


## The buttons as the settings want them, and a gamepad that goes through the tools.
func _test_other_hands() -> void:
	await _take(9)
	for tool in [0, 1]:
		for down: bool in [true, false]:
			var event := InputEventAction.new()
			event.action = &"next_tool"
			event.pressed = down
			Input.parse_input_event(event)
			await _wait(0.1)
		_check(_player.tool_index == tool, "the gamepad's next tool is number %d" % tool)
	var walls: float = _screen.x - 2.0 * CUTOUT
	Settings.change("left_handed", true)
	await _take(5)
	await _wait(0.5)
	await _tap(Vector2(walls - 330, 110))
	_check(_player.global_position.y > 0.1, "for the left hand the jump button is on the left")
	await _wait(1.0)
	var from := _player.global_position
	_touch(0, Vector2(_screen.x - 300, 500), true)
	_drag(0, Vector2(_screen.x - 300, 380), Vector2(0, -120))
	await _wait(0.5)
	_touch(0, Vector2(_screen.x - 300, 380), false)
	_check(from.distance_to(_player.global_position) > 1.0, "and the joystick is on the right")
	Settings.change("left_handed", false)
	Settings.change("buttons", 1.2)
	await _wait(0.5)
	await _tap(Vector2(330, 110) * 1.2)
	_check(_player.global_position.y > 0.1, "bigger buttons stand farther from the corner")
	Settings.restore()
