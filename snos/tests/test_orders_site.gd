extends SceneTree
## Every order of the building site: that it can be done, that it can be spoiled, and what is left
## of the yard when all of them are done:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_orders_site.gd

const FILE := "user://test_orders_site.cfg"
const SETTINGS := "user://test_orders_site_settings.cfg"
const GAME := "res://scenes/game.tscn"
## Joules, metres and push of a charge, of a barrel, and of a blow that leaves nothing.
const CHARGE := [42000.0, 2.5, 11.0]
const BARREL := [54000.0, 2.9, 12.0]
const HUGE := [400000.0, 3.6, 11.0]
const PATIENCE := 26.0
## Any charge of a chain follows the last one so quickly.
const NEXT := 0.09
const WINCH := 4200.0
## The outer columns of the ground floor, the same in the frame and in the tower.
const COLUMNS: Array[Vector2] = [
	Vector2(-10.1, 5.0),
	Vector2(-6.3, 5.0),
	Vector2(-2.5, 5.0),
	Vector2(2.5, 5.0),
	Vector2(6.3, 5.0),
	Vector2(10.1, 5.0),
	Vector2(10.1, -0.9),
	Vector2(10.1, -5.7),
	Vector2(6.3, -5.7),
	Vector2(2.5, -5.7),
	Vector2(-6.3, -5.7),
	Vector2(-10.1, -5.7),
]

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
	for order in Career.orders():
		if order.map != SiteOrders.MAP:
			_finish(order.id)
	Career.buy(&"charge")
	Game.order = Career.find(&"huts")
	change_scene_to_file(GAME)
	await _settled()
	_test_names()
	await _test_huts()
	await _test_scaffolds()
	await _test_wing()
	await _test_donor()
	await _test_crane()
	await _test_frame()
	await _test_highrise()
	await _test_leftovers()
	await _test_empty_yard()
	_game.queue_free()
	await process_frame
	for path: String in [FILE, FILE + ".new", FILE + ".old", SETTINGS]:
		DirAccess.remove_absolute(path)
	print("orders_site: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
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


## This has been handed in, without its bonuses.
func _finish(id: StringName) -> void:
	Career.settle(Career.bill(Career.find(id), [], 0.0))


func _settled() -> void:
	while not (current_scene is Game and (current_scene as Game).ready_to_play):
		await process_frame
	_game = current_scene
	_site = _game.demolition
	_site.patient = true


func _start(id: StringName) -> void:
	_check(Career.is_open(Career.find(id)), "%s can be started" % id)
	_game._start_order(Career.find(id))
	await _settled()
	_check(_game._job.foreman.order.id == id, "%s has begun" % id)
	_check(_goal().state == Check.State.OPEN, "%s is not done at once" % id)
	var ground := PhysicsShapeQueryParameters3D.new()
	var man := CapsuleShape3D.new()
	man.radius = 0.6
	man.height = 1.6
	ground.shape = man
	ground.transform = Game.order.start.translated(Vector3.UP * 1.3)
	ground.collision_mask = 1 | Structure.LAYER | Demolition.BIG_LAYER
	await physics_frame
	var hits := root.world_3d.direct_space_state.intersect_shape(ground, 1)
	_check(hits.is_empty(), "%s: there is room where it starts" % id)
	print("%s: %.1f s" % [id, Time.get_ticks_msec() / 1000.0])


func _again() -> void:
	_game._act(&"again")
	await _wait(0.3)


func _goal() -> Check:
	return _game._job.foreman.goal


func _bonus(which: int) -> Check:
	return _game._job.foreman.bonuses[which]


func _is_away(one: Structure) -> bool:
	return not one.graph.standing.has(1)


func _targets() -> Array[Structure]:
	return Order.find(_site, Game.order.targets)


## One press of the red button.
func _blow(places: Array, what := CHARGE) -> void:
	_game._on_struck(_game.player.tool())
	for at: Vector3 in places:
		_site.explode(at, what[0], what[1], what[2])
		await _wait(NEXT)


## The goal is met before long, and these bonuses are earned.
func _expect(what: String, earned: Array[int] = []) -> void:
	for i in int(PATIENCE * 4.0):
		if _goal().state == Check.State.MET:
			break
		await _wait(0.25)
	_check(_goal().state == Check.State.MET, "%s, it says %s" % [what, _goal().count])
	for i in earned:
		var bonus := _bonus(i)
		for quarter in 16:
			if bonus.met():
				break
			await _wait(0.25)
		_check(bonus.met(), "%s: «%s», it says %s" % [Game.order.id, bonus.text(), bonus.count])


## What the table names really stands there.
func _test_names() -> void:
	for order in District.of(SiteOrders.MAP).orders:
		var lines: Array = order.targets + order.leans + order.away
		for bonus in order.bonuses:
			lines.append_array(bonus.get("targets", []))
		for name: Array in lines:
			var found := Order.find(_site, [name])
			_check(found.size() == 1, "%s: there is a %s" % [order.id, name[0]])
			if found:
				var away := Vector2(found[0].middle.x - name[1], found[0].middle.z - name[2])
				_check(away.length() < 1.5, "%s: %s is where it should be" % [order.id, name])


## Two of them stand side by side: one chain is enough for both.
func _test_huts() -> void:
	var list: Array[Vector3] = []
	for hut: Structure in _targets().slice(1):
		for spot: Vector2 in [Vector2(-2, -1), Vector2(1, -1), Vector2(2, 1), Vector2(-1, 1)]:
			var middle := hut.box.get_center()
			list.append(Vector3(middle.x + spot.x, 1.6, middle.z + spot.y * 1.3))
	await _blow(list)
	await _wait(3.0)
	_check(_goal().count == "2 из 3", "two huts are gone, it says %s" % _goal().count)
	await _blow([_targets()[0].box.get_center()], HUGE)
	await _expect("three huts are gone", [1])
	_finish(&"huts")


## A hook thrown at any low pipe takes 1 to 27 pulls for one scaffold.
func _test_scaffolds() -> void:
	await _start(&"scaffolds")
	for scaffold in _targets():
		var hand := Vector3(scaffold.middle.x - 9.0, 1.6, scaffold.middle.z)
		for throw in 40:
			if scaffold.lost_mass > scaffold.total_mass * 0.6:
				break
			await _reel(hand, _low_part(scaffold), 6.0)
	await _expect("the winch gets both scaffolds down")
	_finish(&"scaffolds")


## Anything that still stands and is as high as a man looks.
func _low_part(one: Structure) -> Vector3:
	var list: Array[Vector3] = []
	for shard in one.center.size():
		var height := one.center[shard].y
		if one.group[shard] == 0 and height > 0.8 and height < 4.0:
			list.append(one.center[shard])
	return list.pick_random() if list else one.middle


## Throws the hook there and pulls until it comes off, time is up or the bucket is in the square.
func _reel(hand: Vector3, at: Vector3, longest: float, square: Lane.Strip = null) -> void:
	await physics_frame
	var ask := PhysicsRayQueryParameters3D.create(hand, hand + (at - hand) * 1.5, 15)
	var hit := root.world_3d.direct_space_state.intersect_ray(ask)
	var rider := _site.ride(hit) if hit else {}
	if rider.is_empty():
		return
	for i in int(longest * 60.0):
		await physics_frame
		if _site.haul(rider, hand, WINCH, 1.0 / 60.0) == Worksite.SLACK:
			break
		if square and (_goal().state != Check.State.OPEN or square.has(_bucket())):
			break
	await _wait(0.5)


## Barrels round the walls, and one that leads the fire to the generator.
func _test_wing() -> void:
	await _start(&"wing")
	var wing := _targets()[0].box.grow(-1.6)
	var list: Array[Vector3] = [Vector3(24.8, 0.5, -19.0)]
	for part: Vector2 in [
		Vector2(0, 0.05),
		Vector2(0, 0.35),
		Vector2(0, 0.65),
		Vector2(0, 0.95),
		Vector2(0.5, 1),
		Vector2(1, 0.75),
		Vector2(1, 0.25),
		Vector2(0.5, 0)
	]:
		var at := wing.position + Vector3(part.x * wing.size.x, 0, part.y * wing.size.z)
		list.append(Vector3(at.x, 0.5, at.z))
	await _blow(list, BARREL)
	await _expect("the wing comes down at once", [0, 1])
	_finish(&"wing")


func _test_donor() -> void:
	await _start(&"donor")
	var digger := _targets()[0]
	var bucket := digger.place * SiteOrders.BUCKET.get_center()
	var hand := Game.order.start.origin + Vector3.UP * 1.5
	for throw in 8:
		if _goal().state == Check.State.OPEN:
			await _reel(hand, await _rim(hand), 12.0, Lane.Strip.new(Game.order.lane))
	await _expect("the winch brings the bucket")
	await _again()
	await _blow([digger.box.end], HUGE)
	await _wait(1.5)
	_check(_goal().state == Check.State.OPEN, "without its cab it still has a bucket")
	await _blow([bucket], HUGE)
	await _wait(1.5)
	_check(_goal().state == Check.State.OPEN, "its pieces will do")
	_check(_bonus(0).state == Check.State.LOST, "but nobody will call it whole")
	_finish(&"donor")


## A spot of the bucket that a hook meets: its middle is hollow.
func _rim(hand: Vector3) -> Vector3:
	await physics_frame
	for aside: Vector3 in [
		Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(0, 0.5, 0), Vector3(0, -0.3, 0)
	]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var at := _bucket() + aside + (_bucket() - hand).cross(Vector3.UP).normalized() * turn
			var ask := PhysicsRayQueryParameters3D.create(hand, hand + (at - hand) * 1.5, 15)
			var hit := root.world_3d.direct_space_state.intersect_ray(ask)
			var rider := _site.ride(hit) if hit else {}
			if rider and rider.structure == _targets()[0]:
				return at
	return _bucket()


## Where the sign over it points.
func _bucket() -> Vector3:
	return _goal().marks()[0] + Vector3.DOWN * 1.8


## Blown up in the north it falls on the frame, and that is no quiet work.
func _test_crane() -> void:
	await _start(&"crane")
	_test_quiet()
	_game._take(ToolCards.ids().find(&"charge"))
	await _wait(0.3)
	var foot := _targets()[0].place.origin
	await _blow([foot + Vector3(0, 1.5, -2.2)])
	await _expect("one charge fells the crane", [0])
	_check(_bonus(1).state == Check.State.LOST, "a charge is an explosive")
	_finish(&"crane")


## Without explosions: the modification counts, not only the tool.
func _test_quiet() -> void:
	for line: Array in [
		[&"disc", &"", true],
		[&"disc", &"blasting", false],
		[&"beacon", &"", false],
		[&"beacon", &"iron", true],
		[&"cannon", &"", true]
	]:
		var tool := PlayerTool.new()
		tool.id = line[0]
		tool.mod = line[1]
		var said: bool = (_bonus(1) as CheckOnly)._is_allowed(tool)
		_check(said == line[2], "%s with «%s» is judged rightly" % [line[0], line[1]])
		tool.free()


func _test_frame() -> void:
	await _start(&"frame")
	_check(_is_away(Order.find(_site, Career.find(&"crane").targets)[0]), "the crane is away")
	await _blow(_columns())
	await _expect("without its columns the frame is down", [0])
	_finish(&"frame")


func _test_highrise() -> void:
	await _start(&"highrise")
	await _blow(_columns().slice(0, 6))
	await _wait(5.0)
	_check(_goal().state == Check.State.OPEN, "half of the columns are not enough")
	await _again()
	await _blow(_columns())
	await _stands_still(_targets()[0])
	for rest in 4:  # now and then a corner stays up
		if _goal().state == Check.State.OPEN:
			await _blow([_low_part(_targets()[0])], HUGE)
			await _stands_still(_targets()[0])
	await _expect("all of them are", [0])
	_finish(&"highrise")


## A charge on the outside of every column.
func _columns() -> Array[Vector3]:
	var list: Array[Vector3] = []
	for at in COLUMNS:
		var out := Vector3(0, 0, signf(at.y)) if absf(at.y) > 4.0 else Vector3(signf(at.x), 0, 0)
		list.append(_targets()[0].place * (Vector3(at.x, 1.3, at.y) + out * 0.3))
	return list


## Paid one by one.
func _test_leftovers() -> void:
	await _start(&"leftovers")
	var list := _targets()
	for i in list.size():
		var box := list[i].box.grow(-1.5)
		for blow in 2:
			for corner in 4:
				var at := box.position + box.size * Vector3(corner % 2, 0.4, corner / 2)
				await _blow([at], HUGE)
			await _stands_still(list[i])
	await _expect("one of them is enough")
	await _wait(3.0)
	_check(_goal().count == "6 из 6", "any of them can go, it says %s" % _goal().count)
	Career.settle(Career.bill(Game.order, [true, true, true, true, true, true], 0.0))


## Everything that was asked for is away, and what is left stands on its own feet.
func _test_empty_yard() -> void:
	_game._start_order(Career.find(&"huts"))
	await _settled()
	await _wait(2.0)
	_check(_site.moving_count() == 0, "nothing falls in the empty yard")
	for one in _site.structures:
		if not _is_away(one):
			_check(one.box.position.y < 0.5, "%s hangs in the air" % one.blueprint.name)
