extends SceneTree
## The excavator one drives: it finds room near every place where one begins, one gets in and out,
## every part of it does what it is there for, and nothing of it is left behind:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_digger.gd

const FILE := "user://test_digger.cfg"
const SETTINGS := "user://test_digger_settings.cfg"
const GAME := "res://scenes/game.tscn"
const SIDE_JOBS := 24
## The farmhouse of the order "izba" and a good place to drive at it from.
const HOUSE := [["izba", -13.2, 13.6]]
const BEFORE_IT := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2, 0, 13.6))

var _failed := 0
var _game: Game
var _site: Worksite
var _player: Player


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	seed(3)
	Settings.file = SETTINGS
	Settings.read()
	Settings.change("loud_effects", 0.0)
	Career.file = FILE
	Career.forget()
	await _test_stays_at_home()
	for order in Career.orders():
		if not Digger.part_from(order).is_empty() and order.id != &"crane":
			_finish(order.id)
	for map: StringName in [&"factory", &"site", &"village"]:
		await _open(map)
		await _test_room(map)
	await _test_ride()
	await _test_ram()
	await _test_arm()
	await _test_club()
	await _test_restart()
	await _test_base()
	_game.queue_free()
	await process_frame
	for path: String in [FILE, FILE + ".new", FILE + ".old", SETTINGS]:
		DirAccess.remove_absolute(path)
	print("digger: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _finish(id: StringName) -> void:
	Career.settle(Career.bill(Career.find(id), [], 0.0))


func _open(map: StringName) -> void:
	Game.order = null
	Game.chosen = Atlas.base() if map == Atlas.BASE else null
	for card in Atlas.cards():
		if card.id == map:
			Game.chosen = card
	change_scene_to_file(GAME)
	await process_frame
	while not (current_scene is Game and (current_scene as Game).ready_to_play):
		await process_frame
	_game = current_scene
	_site = _game.demolition
	_site.patient = true
	_player = _game.player


func _machine() -> DrivenDigger:
	return _game._park._machine


## Before its tracks are mended nobody sees it outside the yard.
func _test_stays_at_home() -> void:
	_finish(&"tower")
	await _open(&"village")
	_check(_machine() == null, "without tracks it stays at home")


func _test_room(map: StringName) -> void:
	_check(_machine() != null, "%s: it has come along" % map)
	_check(not _machine().has(&"blade"), "%s: only with what is mended" % map)
	var starts: Dictionary[String, Transform3D] = {"start": _game.map.start}
	for order in Career.orders():
		if order.map == map:
			starts[order.id] = order.start
	while map == &"village" and starts.size() < SIDE_JOBS:
		for job in SideJobs.board().duplicate():
			starts["%s %.1v" % [job.title, job.start.origin]] = job.start
			SideJobs.replace(job, false)
	await physics_frame
	for title in starts:
		var place := _game._park._find(starts[title], _game.map.borders)
		_check(place.origin != Vector3.INF, "%s, %s: there is room for it" % [map, title])
	print("%s: %d places to begin" % [map, starts.size()])


## Gets in and out by the buttons.
func _test_ride() -> void:
	var touch := _game._hud.touch
	_game._act(&"board")
	_check(_player.ride == null, "nobody gets in from afar")
	_player.stand_at(
		_machine().global_transform * Transform3D(Basis.IDENTITY, Vector3(-2.4, 0.05, 0.3))
	)
	await _wait(0.2)
	await process_frame
	_check(touch._buttons[&"board"].shown, "beside it there is a button to get in")
	_game._act(&"board")
	await _wait(0.2)
	_check(_player.ride != null and _player.tool() == _player.ride, "one sits in it")
	_check(not touch._buttons[StringName(Hud.TAKE + "0")].shown, "the tools are out of the way")
	_game._act(StringName(Hud.TAKE + "1"))
	_check(_player.tool() == _player.ride, "and cannot be taken")
	var from := _machine().global_position
	touch.stick = Vector2(0, -1)
	await _wait(2.0)
	touch.stick = Vector2.ZERO
	await _wait(1.0)
	var gone := _machine().global_position.distance_to(from)
	print("drove %.1f m in 2 s" % gone)
	_check(gone > 2.5, "it drives")
	_check(_machine().speed() == 0.0, "and stops")
	_game._act(&"jump")
	await _wait(0.3)
	_check(_player.ride == null, "one gets out")
	var away := _player.global_position.distance_to(_machine().global_position)
	_check(away > 1.5 and away < 5.0, "and stands beside it, %.1f m" % away)
	_check(touch._buttons[StringName(Hud.TAKE + "0")].shown, "the tools are back")
	_check(_player.tool().visible, "one is in the hand")
	_game.restore()
	await _wait(0.5)
	_check(_machine().global_position.distance_to(from) < 0.3, "everything goes back: it does, too")


## Puts a machine with these parts before the farmhouse and gets in.
func _drive(parts: Array[StringName], at: Transform3D) -> void:
	_player.go_home()
	_game.restore()
	_game._park._send_away()
	var machine := DrivenDigger.new(_site, parts, _game.map.borders)
	_game._park.add_child(machine)
	machine.park(at)
	_game._park._machine = machine
	_game._park.seat = DiggerSeat.new(machine)
	_game._park.seat.struck.connect(_game._on_struck.bind(_game._park.seat))
	_player.get_in(_game._park.seat)
	_player._yaw = at.basis.get_euler().y
	await _wait(0.5)


func _gone() -> float:
	var groups := Order.find(_site, HOUSE)[0].group
	var left := 0
	for shard in groups.size():
		left += int(groups[shard] == 0)
	return 1.0 - left / float(groups.size())


func _test_ram() -> void:
	var results: Array[float] = []
	for parts: Array[StringName] in [_names(2), _names(5)]:
		await _drive(parts, BEFORE_IT)
		_player.wish = Vector2(0, -1)
		for i in 900:
			_game._hud.touch.stick = Vector2(0, -1)
			await physics_frame
		_game._hud.touch.stick = Vector2.ZERO
		results.append(_gone())
		print(
			(
				"rams with %d parts: %.1f%% of the house, at %.1v, %d moving"
				% [parts.size(), _gone() * 100.0, _machine().global_position, _site.moving_count()]
			)
		)
	_check(results[0] > 0.01, "without a blade it gets through a wall")
	_check(results[1] > results[0], "with one much better")


func _test_arm() -> void:
	var results: Array[float] = []
	for count: int in [3, 5]:
		await _drive(_names(count), BEFORE_IT.translated(Vector3(-3, 0, 0)))
		_player.tool().press()
		for i in 8:
			_player._yaw = PI * 0.5 + (0.28 if i % 2 else -0.28)
			await _wait(1.0)
		_player.tool().release()
		results.append(_gone())
		print("strikes with %d parts: %.1f%%" % [count, _gone() * 100.0])
		for i in 20:  # from under the rubble it takes longer
			await _wait(0.25)
			if _machine().arm.joints.distance_to(DiggerArm.CARRIED) < 1.0:
				break
		_check(_machine().arm.joints.distance_to(DiggerArm.CARRIED) < 1.0, "the arm comes back")
	_check(results[0] > 0.004, "the stick alone breaks a wall")
	_check(results[1] > results[0], "the bucket breaks more")


## The tied arm goes round with the house of the machine.
func _test_club() -> void:
	await _drive(_names(2), BEFORE_IT.translated(Vector3(-4.2, 0, 0)))
	_player.tool().press()
	await _wait(6.0)
	_player.tool().release()
	print("club: %.1f%%" % (_gone() * 100.0))
	_check(_gone() > 0.002, "a tied arm is a club")


func _names(count: int) -> Array[StringName]:
	var list := Digger.names()
	list.resize(count)
	return list


## An order that is begun while one drives: on foot again, and it is near the new start.
func _test_restart() -> void:
	for id: StringName in [&"fences", &"izba"]:
		if Career.find(id) == null or not Career.is_open(Career.find(id)):
			continue
		_game._start_order(Career.find(id))
		await process_frame
		while not _game.ready_to_play:
			await process_frame
		_check(_player.ride == null, "%s begins on foot" % id)
		_check(_machine() != null, "%s: it has come along" % id)
		var far := _machine().global_position.distance_to(Career.find(id).start.origin)
		_check(far < 15.0, "%s: it is near, %.1f m" % [id, far])
		_game._park.board(_player)
		await _wait(0.2)
		for check in _game._job.foreman.bonuses:
			if check is CheckBlow:
				(check as CheckBlow)._before = -1.0
				_player.ride.struck.emit()
				_check((check as CheckBlow)._before >= 0.0, "%s: its blows are counted" % id)
		_game._act(&"again")
		await _wait(0.3)
		_check(_player.ride == null, "%s again: on foot, too" % id)


## In the yard there is a whole one on hire, and one may begin in its seat.
func _test_base() -> void:
	Game.takes_ride = true
	Game.at_range = true
	await _open(Atlas.BASE)
	_check(_machine() != null and _machine().has(&"blade"), "the one on hire is whole")
	_check(_player.ride != null, "one begins in its seat")
	_check(not Game.takes_ride, "only once")
	_finish(&"crane")
	await _open(Atlas.BASE)
	var home := BaseEarned.digger().origin
	_check(_machine().global_position.distance_to(home) < 0.5, "the own one is at its place")
