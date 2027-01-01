extends SceneTree
## Every order of the factory with the tools of the player: that it can be done, that the chimney
## can be spoiled, what the special bonuses need, and that nothing hangs in the air afterwards:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_orders_factory.gd

const FILE := "user://test_orders_factory.cfg"
const SETTINGS := "user://test_orders_factory_settings.cfg"
const GAME := "res://scenes/game.tscn"
const HUGE := 400000.0
const CHARGE := 42000.0
## Among the tanks and drums of the fuel depot.
const DEPOT := Vector3(30.2, 1.0, -41.9)
const PATIENCE := 26.0
## The lowest point of whatever stands on the ground is no higher.
const GROUND := 0.4

var _failed := 0
var _game: Game
var _site: Worksite


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	# Another number is another round, a second one is how slow the phone is: -- 12 8
	var given := OS.get_cmdline_user_args()
	seed(int(given[0]) if given else 9)
	SupportJob.looks = int(given[1]) if given.size() > 1 else 4
	Settings.file = SETTINGS
	Settings.read()
	Settings.change("loud_effects", 0.0)  # hours pass in minutes here, too fast for the mixer
	Career.file = FILE
	Career.forget()
	for id in ToolCards.ids():
		if not Career.owns(id):
			Career._owned.append(id)
	_finish(&"tower")
	Game.order = Career.find(&"gatehouse")
	change_scene_to_file(GAME)
	await scene_changed
	_game = current_scene
	while not _game.ready_to_play:
		await process_frame
	_site = _game.demolition
	_site.patient = true
	_test_names()
	await _test_gatehouse()
	await _test_silos()
	await _test_gantry()
	await _test_fuel()
	await _test_kiln()
	await _test_office()
	await _test_stack()
	await _test_works()
	_game.queue_free()
	await process_frame
	for path: String in [FILE, FILE + ".new", FILE + ".old", SETTINGS]:
		DirAccess.remove_absolute(path)
	print("orders_factory: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


## Until nothing of it gives way any more. The slower the phone the longer a collapse takes.
func _stands_still(one: Structure) -> void:
	for i in int(PATIENCE * 4.0):
		await _wait(0.25)
		if one.settling <= 0 and not one.needs_solve and one.failing.is_empty():
			return


## This one has been handed in, without its bonuses.
func _finish(id: StringName) -> void:
	Career.settle(Career.bill(Career.find(id), [], 0.0))


func _start(id: StringName) -> void:
	_check(Career.is_open(Career.find(id)), "%s can be started" % id)
	_game._start_order(Career.find(id))
	await _wait(0.4)
	_check(_goal().state == Check.State.OPEN, "%s is not done at once" % id)
	print("%s: %.1f s" % [id, Time.get_ticks_msec() / 1000.0])


func _again() -> void:
	_game._act(&"again")
	await _wait(0.4)


func _goal() -> Check:
	return _game._job.foreman.goal


func _bonus(which: int) -> Check:
	return _game._job.foreman.bonuses[which]


func _target(which := 0) -> Structure:
	return Order.find(_site, Game.order.targets)[which]


## Until the goal is met or lost.
func _expect(met: bool, what: String) -> void:
	for i in int(PATIENCE * 4.0):
		if _goal().state in [Check.State.MET, Check.State.LOST]:
			break
		await _wait(0.25)
	await _wait(0.25)
	var want := Check.State.MET if met else Check.State.LOST
	_check(_goal().state == want, "%s, it says %s" % [what, _goal().count])


func _expect_bonus(which: int, longest: float) -> void:
	for i in int(longest * 4.0):
		if _bonus(which).met():
			return
		await _wait(0.25)
	var said := [Game.order.id, _bonus(which).text(), _bonus(which).count]
	_check(false, "%s: the bonus «%s» can be had, it says %s" % said)


func _take(tool: StringName) -> void:
	_game._take(ToolCards.ids().find(tool))
	await _wait(0.1)


func _stand(x: float, z: float, y := 0.05) -> void:
	_game.player.stand_at(Transform3D(Basis.IDENTITY, Vector3(x, y, z)))
	await _wait(0.05)


func _look(at: Vector3) -> void:
	for i in 2:
		var way := at - _game.player.eyes().origin
		_game.player._yaw = atan2(-way.x, -way.z)
		_game.player._pitch = atan2(way.y, Vector2(way.x, way.z).length())
		await physics_frame
		await process_frame


## One press of the button, with the time the tool needs before the next one.
func _press(at: Vector3, pause := 0.4) -> void:
	await _look(at)
	_game.player.tool().press()
	await _wait(0.1)
	_game.player.tool().release()
	await _wait(pause)


func _barrels(places: Array[Vector2], floor_at := 0.0) -> void:
	await _take(&"barrel")
	for at in places:
		await _stand(at.x + 1.2, at.y, floor_at)
		await _press(Vector3(at.x, floor_at, at.y), 0.5)


## The hook flies there and the rope pulls until something gives way.
func _pull(at: Vector3) -> void:
	await _wait(0.6)
	await _look(at)
	_game.player.tool().press()
	await _wait(1.6)
	_game.player.tool().release()
	await _wait(0.4)


## One blow with whatever is in the hands, stronger than any tool.
func _blast(places: Array) -> void:
	_game._on_struck(_game.player.tool())
	for at: Vector3 in places:
		_site.explode(at, HUGE, 3.6, 11.0)
		await _wait(0.09)


## Low on the four sides of a box, and in its middle.
func _round(box: AABB) -> Array[Vector3]:
	var list: Array[Vector3] = []
	var middle := box.get_center()
	middle.y = 1.4
	for part: Vector2 in [
		Vector2.ZERO, Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(0.4, 0.4), Vector2(-0.4, 0.4)
	]:
		list.append(middle + Vector3(part.x * box.size.x, 0, part.y * box.size.z))
	return list


## What the tables name really stands there.
func _test_names() -> void:
	for order in District.of(&"factory").orders:
		var lines: Array = order.targets + order.leans + order.away
		for bonus in order.bonuses:
			lines.append_array(bonus.get("targets", []))
		for name: Array in lines:
			var found := Order.find(_site, [name])
			_check(found.size() > 0, "%s: there is a %s" % [order.id, name[0]])
			if name.size() == 3 and found.size() == 1:
				var away := Vector2(found[0].middle.x - name[1], found[0].middle.z - name[2])
				_check(away.length() < 1.5, "%s: %s is where it should be" % [order.id, name])


func _test_gatehouse() -> void:
	await _start(&"gatehouse")
	_check(_bonus(1).state == Check.State.OPEN, "the way in is not free, there is the gate")
	await _blast(_round(_target().box))
	await _expect(true, "the gatehouse comes down")
	for one in Order.find(_site, Game.order.bonuses[0].targets):
		await _blast(_round(one.box))
	await _expect_bonus(0, 4.0)
	var way: Lane.Strip = _bonus(1)._place
	for i in 12:
		if _bonus(1).met():
			break
		var left: Array[Vector3] = []
		for one in _bonus(1)._targets:
			for debris in _site.pieces_of(one):
				if debris.mass * way.share_of(debris) > 5.0:
					left.append(debris.now.origin)
		await _blast(left)
		await _wait(1.0)
	_check(_bonus(1).met(), "and the way in can be cleared, %s" % _bonus(1).count)
	_finish(&"gatehouse")


## The legs of the farthest silo are shot from the side to which all of them shall fall.
func _test_silos() -> void:
	await _start(&"silos")
	await _take(&"cannon")
	await _stand(-38.0, -3.0)
	await _press(Vector3(-32.2, 1.4, -15.0), 4.0)
	await _press(Vector3(-29.8, 1.4, -15.0), 1.0)
	await _expect(true, "one silo pushes over the next one")
	await _expect_bonus(0, 1.0)
	await _again()
	await _take(&"cannon")
	await _stand(-38.0, 1.5)
	await _press(Vector3(-32.2, 1.4, -5.8), 2.0)
	await _press(Vector3(-29.8, 1.4, -5.8), 1.0)
	await _expect_bonus(1, 14.0)
	_check(_goal().state == Check.State.OPEN, "the nearest one falls alone, %s" % _goal().count)
	_finish(&"silos")


func _test_gantry() -> void:
	await _start(&"gantry")
	await _take(&"winch")
	await _stand(26.0, 27.0)
	for leg: Vector3 in [
		Vector3(38.5, 1.7, 16.2), Vector3(38.5, 1.7, 19.85), Vector3(38.5, 0.9, 18.0)
	]:
		if _target().lost_mass < _target().total_mass * 0.5:
			await _pull(leg)
	await _expect(true, "without the legs at one end the crane comes down")
	await _expect_bonus(0, 5.0)
	_finish(&"gantry")


## One rocket sets off a chain, own barrels lead it on to what stands apart.
func _test_fuel() -> void:
	await _start(&"fuel")
	await _take(&"rocket")
	await _stand(14.0, -41.0)
	await _press(Vector3(30.2, 2.0, -44.0))
	await _expect(true, "one rocket is enough for both tanks")
	await _wait(3.0)
	_check(_bonus(0).state != Check.State.MET, "but the wagon stands")
	for go in 3:  # the wagon does not always break in two
		await _again()
		await _barrels(
			[
				Vector2(24.2, -33.5),
				Vector2(25.4, -35.5),
				Vector2(37.8, -40.0),
				Vector2(39.6, -41.5),
				Vector2(39.6, -39.0)
			]
		)
		await _take(&"rocket")
		await _stand(14.0, -41.0)
		await _press(Vector3(30.2, 2.0, -44.0))
		await _wait(8.0)
		if _bonus(0).met():
			break
	await _expect_bonus(0, 0.5)
	await _expect_bonus(1, 4.0)
	_finish(&"fuel")


func _test_kiln() -> void:
	await _start(&"kiln")
	var blasts := [0]
	var tell := func(_point: Vector3, _radius: float) -> void: blasts[0] += 1
	_site.blasted.connect(tell)
	_site.explode(DEPOT, CHARGE, 2.5, 11.0)
	await _wait(5.0)
	_site.blasted.disconnect(tell)
	_check(blasts[0] == 1, "no fuel is left where the depot was, %d blasts" % blasts[0])
	await _again()
	await _take(&"beacon")
	await _stand(31.0, -25.0)
	for i in 3:
		if not _bonus(1).met():
			await _press(Vector3(41.0, 1.0 + i, -25.3), 5.0)
	_check(_bonus(1).met(), "a bomb finds the loco, %s" % _bonus(1).count)
	for i in 3:
		if _goal().state == Check.State.OPEN:
			await _blast(_round(_target().box))
			await _stands_still(_target())
	await _expect(true, "the kiln comes down")
	_finish(&"kiln")


## Barrels all over the ground floor, and one for the board outside.
func _test_office() -> void:
	await _start(&"office")
	await _barrels([Vector2(-26.4, 28.5)])
	await _barrels(
		[
			Vector2(-23, 17.5),
			Vector2(-20.5, 17.5),
			Vector2(-18, 17.5),
			Vector2(-15.5, 17.5),
			Vector2(-13, 17.5),
			Vector2(-10.5, 17.5),
			Vector2(-24, 20),
			Vector2(-21, 20)
		],
		0.3
	)
	await _stand(-10.0, 32.0)
	_game._act(&"detonate")
	await _expect(true, "without its ground floor the office comes down")
	await _expect_bonus(0, 6.0)
	await _expect_bonus(1, 1.0)
	_finish(&"office")


## It goes over to the side where it was blown up, whichever that is.
func _test_stack() -> void:
	await _start(&"stack")
	for along: bool in [false, true]:
		if along:
			await _again()
		await _take(&"charge")
		var x := 8.7 if along else 18.1
		for i in 4:
			var z := -5.0 + (i - 1.5) * 0.9
			await _stand(x, z)
			await _press(Vector3(13.4, 0.8, z), 0.3)
		await _stand(-2.0, 6.0)
		_game._act(&"detonate")
		var side := "the road" if along else "the railway"
		await _expect(along, "blown up on the side of %s it falls there" % side)
	_check(_bonus(1).state == Check.State.LOST, "and that was not without a bang")
	_finish(&"stack")


## They are paid one by one, and what is left stands on the ground, with all else done.
func _test_works() -> void:
	_check(District.of(&"site").is_open(), "the chimney was the last one before the next place")
	await _start(&"works")
	for one in _site.structures:
		if one.lost_mass == 0.0:
			_check(one.box.position.y < GROUND, "%s hangs in the air" % one.blueprint.name)
	await _wait(2.0)
	_check(_site.destroyed() > 0.0, "the finished lots are empty")
	for i in Game.order.targets.size():
		var one := _target(i)
		for go in 6:
			if one.lost_mass < one.total_mass * 0.6:
				await _blast(_round(one.box))
				await _stands_still(one)
		_check(one.lost_mass > one.total_mass * 0.6, "%s can go" % one.blueprint.name)
	await _wait(0.5)
	_check(_goal().count == "6 из 6", "all six count, it says %s" % _goal().count)
