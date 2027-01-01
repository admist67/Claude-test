extends SceneTree
## The hidden things of all three places: where they lie, what they stand, how one gets them:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_finds.gd

const FILE := "user://test_finds.cfg"
const SETTINGS := "user://test_finds_settings.cfg"
const GAME := "res://scenes/game.tscn"
const CHARGE := 42000.0
const REACH := 2.8
const PUSH := 11.0
## Seconds for which they lie untouched, and metres they may settle meanwhile.
const LIES := 5.0
const SETTLES := 0.03
## An order of every place that brings none of the houses of its finds down for good.
const ORDERS: Array[StringName] = [&"birches", &"gantry", &"scaffolds"]
## Where one stands in the house to have it, on its floor.
const BESIDE := {
	&"samovar": Vector3(0.7, 0.5, -1.6),
	&"radio": Vector3(-1.4, 3.5, 1.3),
	&"cat": Vector3(-1.0, 0.06, 0.3),
	&"typewriter": Vector3(2.4, 6.55, 2.0),
	&"guitar": Vector3(1.0, 0.38, 0.4),
	&"capsule": Vector3(-0.6, 0.3, -2.0),
}

var _failed := 0
var _game: Game
var _site: Worksite


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	seed(4)
	Settings.file = SETTINGS
	Settings.read()
	Settings.change("loud_effects", 0.0)  # hours pass in minutes here, too fast for the mixer
	Career.file = FILE
	Career.forget()
	_test_lines()
	await _open(ORDERS[0])
	await _test_village()
	await _open(ORDERS[1])
	await _test_factory()
	await _open(ORDERS[2])
	await _test_site()
	await _test_elsewhere()
	_game.queue_free()
	await process_frame
	for path: String in [FILE, FILE + ".new", FILE + ".old", SETTINGS]:
		DirAccess.remove_absolute(path)
	print("finds: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _test_lines() -> void:
	for line in Finds.LIST:
		var id: StringName = line.id
		for text: String in [line.hint, line.line]:
			_check(text.length() <= 80, "%s: %d letters" % [id, text.length()])
			_check(not "!" in text and not "—" in text, "%s is told calmly" % id)
		var order := Finds.order_of(line)
		_check(order != null and order.each == 0, "%s: its house comes back" % id)
		_check(Find.MAKES.has(id), "%s is made of something" % id)
		var whole := Finds.model(id)
		var broken := Finds.pieces(id)
		_check(whole.get_child_count() == 1, "%s has a model" % id)
		_check(broken.get_child_count() in range(4, 10), "%s has pieces" % id)
		whole.free()
		broken.free()


## The game with this order, its three finds have lain untouched for a while.
func _open(id: StringName) -> void:
	Game.order = Career.find(id)
	change_scene_to_file(GAME)
	await scene_changed
	_game = current_scene
	await _ready_to_play()
	_site = _game.demolition
	_site.patient = true
	_check(_finds().size() == 3, "three things wait at %s" % id)
	await _wait(LIES)
	for find in _finds():
		var called: StringName = find.line.id
		var home := find._house.place * (find.line.at as Vector3)
		_check(not find.over, "%s stays whole" % called)
		_check(find.global_position.distance_to(home) < SETTLES, "%s stays put" % called)
		_check(find.sleeping, "%s sleeps" % called)
		_check(find._house.box.encloses(find.room()), "%s is in its house" % called)
	print("%s: asleep they take %.1f us of a tick" % [id, _test_load()])


func _ready_to_play() -> void:
	while not _game.ready_to_play:
		await process_frame


func _finds() -> Array[Find]:
	return _game._job.search.finds


func _find(id: StringName) -> Find:
	for find in _finds():
		if find.line.id == id:
			return find
	return null


func _chip() -> FindChip:
	return _game._hud.order.find


## Microseconds that the sleeping ones take of a tick, all together.
func _test_load() -> float:
	var search := _game._job.search
	var start := Time.get_ticks_usec()
	for i in 600:
		search._physics_process(1.0 / 60.0)
		for find in _finds():
			find._physics_process(1.0 / 60.0)
	var each := (Time.get_ticks_usec() - start) / 600.0
	_check(each < 60.0, "they cost next to nothing")
	return each


func _stand(place: Vector3) -> void:
	_game.player.stand_at(Transform3D(Basis.IDENTITY, place))
	await _wait(0.4)


func _stand_beside(id: StringName) -> void:
	await _stand(_find(id)._house.place * (BESIDE[id] as Vector3))


func _restart() -> void:
	_game._act(&"again")
	await _wait(0.5)


func _boom(at: Vector3) -> void:
	_site.explode(at, CHARGE, REACH, PUSH)


## Whoever comes near has it, it is written down, and it does not come again.
func _fetch(id: StringName) -> void:
	var find := _find(id)
	_check(find != null and not find.over, "%s is whole" % id)
	await _stand_beside(id)
	_check(Finds.has(id) and _find(id) == null, "%s is got" % id)
	_check(_chip()._news.contains("теперь на базе"), "and the screen says so")
	await _wait(1.0)
	_check(not is_instance_valid(find), "%s is gone from there" % id)
	Career.read()
	_check(Finds.has(id), "%s is saved" % id)


## A blast close by leaves pieces, a new attempt the whole thing.
func _break(id: StringName) -> void:
	var find := _find(id)
	_boom(find.middle() + Vector3(0.8, 0.2, 0.0))
	await _wait(0.3)
	_check(find.over and find._pieces.size() >= 4, "%s goes to pieces" % id)
	_check(_chip()._news.contains("«Заново»"), "%s: the screen says what to do" % id)
	_check(not Finds.has(id), "%s is not got" % id)
	await _restart()
	_check(_find(id) != null and not _find(id).over, "%s is there again" % id)


func _test_village() -> void:
	# One wall of the house is opened from outside, on the other side of the room.
	var izba := _find(&"samovar")._house
	_boom(izba.place * Vector3(3.2, 1.2, 2.4))
	await _wait(3.0)
	_check(izba.lost_mass > 0.0, "the wall is open")
	await _fetch(&"samovar")
	await _break(&"radio")
	_check(_find(&"samovar") == null and _finds().size() == 2, "what is got does not come again")
	# A hammer spoils it as well, but a knock does not.
	var radio := _find(&"radio")
	_site.dent({"collider": radio, "position": radio.middle(), "normal": Vector3.UP}, 300.0)
	await _wait(0.1)
	_check(not radio.over, "a knock does no harm")
	_site.dent({"collider": radio, "position": radio.middle(), "normal": Vector3.UP}, 1000.0)
	await _wait(0.1)
	_check(radio.over, "a blow does")
	await _test_roof()


## Whoever walks into it does it no harm, and neither does a new attempt right beside it.
func _test_walk(barn: Structure) -> void:
	for from: Vector3 in [Vector3(1.6, 0.05, 2.2), Vector3(-1.8, 0.05, 2.6)]:
		await _stand(barn.place * from)
		var bike := _find(&"motorbike")
		var way := bike.middle() - _game.player.global_position
		_game.player._yaw = atan2(-way.x, -way.z)
		_game._hud.touch.stick = Vector2(0, -0.4)
		await _wait(2.5)
		_game._hud.touch.stick = Vector2.ZERO
		_check(not bike.over, "a walk against it does no harm")
		await _restart()
		_check(not _find(&"motorbike").over, "nor does a new attempt right beside it")


## The crane needs the sky over it.
func _test_roof() -> void:
	await _test_walk(_find(&"motorbike")._house)
	var bike := _find(&"motorbike")
	var barn := bike._house
	var near := barn.place * Vector3(1.6, 0.05, 2.2)
	await _stand(near)
	_check(not Finds.has(&"motorbike"), "under a roof it stays")
	_check(_chip()._news.contains("над ним крыша"), "and the screen says why")
	await _stand(barn.place * Vector3(0, 0.05, 16.0))
	var blasts := 0
	while _game._job.search._over(bike) and not bike.over and blasts < 35:
		var side := Vector3.RIGHT.rotated(Vector3.UP, TAU * blasts / 7.0) * (blasts / 7 % 3 + 1.4)
		_boom(barn.place * (bike.line.at * Vector3(1, 0, 1) + side + Vector3.UP * 5.4))
		blasts += 1
		await _wait(0.2 if blasts % 7 else 2.0)
	_check(not bike.over, "the roof falls round it")
	print("the sky is open after %d blasts" % blasts)
	await _stand(near + Vector3.UP)
	_check(Finds.has(&"motorbike"), "the crane takes it: %s" % _chip()._news)
	var crane := _site.find_children("*", "CraneLift", true, false)
	await _wait(2.0)
	_check(crane.size() == 1 and is_instance_valid(crane[0]), "it takes a moment")
	await _wait(4.0)
	_check(not is_instance_valid(crane[0]), "and is gone")


func _test_factory() -> void:
	await _fetch(&"cat")
	await _break(&"typewriter")
	await _fetch(&"typewriter")
	# A rope brings the trolley out through the gate, there it is lifted.
	var trolley := _find(&"trolley")
	var hall := trolley._house
	var hand := hall.place * Vector3(-5.5, 1.6, 16.0)
	var hit := {"collider": trolley, "position": trolley.middle(), "rid": trolley.get_rid()}
	var rider := _site.grip(hit)
	for i in 300:
		_site.haul(rider, hand, 4200.0, 1.0 / 60.0)
		await physics_frame
	_check(not trolley.over and trolley.middle().distance_to(hand) < 5.0, "it is hauled out")
	await _stand(hall.place * Vector3(-5.5, 0.05, 15.0))
	_check(Finds.has(&"trolley"), "and lifted: %s" % _chip()._news)


func _test_site() -> void:
	await _break(&"boat")
	await _fetch(&"guitar")
	await _fetch(&"capsule")
	await _restart()
	_check(_finds().size() == 1, "only the boat is left")
	var boat := _find(&"boat")
	await _stand(boat._house.place * Vector3(-2.5, 24.13, 4.5))
	_check(Finds.has(&"boat"), "from the roof it is lifted at once")


## Neither in work beside the orders nor in the open game.
func _test_elsewhere() -> void:
	Finds.take_saved([])
	for order in Career.orders():
		if not SideJobs.is_open():
			Career.settle(Career.bill(order, [], 0.0))
	_game._start_order(SideJobs.board()[0])
	while not (current_scene is Game and (current_scene as Game).ready_to_play):
		await process_frame
	_game = current_scene
	_site = _game.demolition
	_site.patient = true
	await _wait(0.5)
	_check(Game.order.side != "" and _finds().is_empty(), "none in side jobs")
	_check(not _chip().visible, "and nothing on the screen")
	_game._go_open()
	await _ready_to_play()
	await _wait(0.5)
	_check(_game._job == null, "the open game")
	_check(_site.find_children("*", "Find", true, false).is_empty(), "knows of no finds")
