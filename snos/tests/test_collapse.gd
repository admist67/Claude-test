extends SceneTree
## Breaks real buildings without a picture: godot --headless --fixed-fps 60 --path . -s res://tests/test_collapse.gd

const HOUSE := "test_house"

var _failed := 0
var _ground: StaticBody3D
var _site: Demolition


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_ground = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	_ground.add_child(shape)
	root.add_child(_ground)
	await _test_untouched_house_stands()
	for wall in ["test_brick_wall", "test_log_wall", "test_concrete", "test_glass", "test_metal"]:
		await _count_blows(wall)
	for dice in [2, 5]:
		await _test_front_wall_gone(dice)
	await _test_corners_blown()
	for house in ["izba", "cottage", "two_storey"]:
		await _test_hole_at_the_foot(house)
	await _test_collapse_runs_from_the_charge()
	# Where the wall inside meets the front the most weight comes down.
	await _test_tall_house_bridges_a_hole("two_storey", Vector3(0.0, 1.2, 0))
	await _test_tall_house_bridges_a_hole("two_storey", Vector3(0.9, 0.8, 0))
	await _test_tall_house_bridges_a_hole("office", Vector3(3.0, 1.2, 0))
	await _test_tall_house_bridges_a_hole("office", Vector3(-4.0, 5.0, 0))
	await _test_single_blows_add_up()
	await _test_blasts_beside_do_no_harm()
	print("collapse: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _open(building: String) -> Structure:
	if _site:
		_site.queue_free()
		await process_frame
	seed(3)
	_site = load("res://destruction/demolition.tscn").instantiate()
	_site.patient = true
	root.add_child(_site)
	var structure := _site.add_building(building, Transform3D.IDENTITY)
	_site.finish_map()
	return structure


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


## Waits until the house has come to rest, but no longer than that.
func _settle(house: Structure, seconds: float) -> void:
	await _wait(0.2)
	for i in int(seconds * 60.0):
		await physics_frame
		if _site.moving_count() == 0 and house.settling <= 0 and not house.needs_solve:
			return


func _report(what: String) -> void:
	print(
		(
			"%s: destroyed %.0f%%, debris %d, moving %d"
			% [what, _site.destroyed() * 100.0, _site.debris_count(), _site.moving_count()]
		)
	)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to, 14)
	)


func _test_untouched_house_stands() -> void:
	var house: Structure = await _open(HOUSE)
	house.needs_solve = true
	await _wait(1.5)
	_check(_site.debris_count() == 0 and house.failing.is_empty(), "the untouched house must stand")


## How many hammer blows at one spot until something falls and until the spot is open.
func _count_blows(wall: String) -> void:
	var structure: Structure = await _open(wall)
	await _wait(0.1)
	var from := Vector3(-0.35, 1.3, 2.0)
	var to := Vector3(-0.35, 1.3, -1.0)
	if wall == "test_concrete":
		from = Vector3(-1.5, 1.2, 3.0)
		to = Vector3(-1.5, 1.2, 0.0)
	var loose_after := 0
	for blow in range(1, 26):
		var hit := _ray(from, to)
		if hit.is_empty():
			print(
				(
					"%s: first piece after %d blows, open after %d, destroyed %.0f%%"
					% [wall, loose_after, blow - 1, _site.destroyed() * 100.0]
				)
			)
			_check(blow > 1, wall + " is not where it should be")
			return
		_site.strike(hit, Vector3.FORWARD, 1000.0, 0.42, 3.4)
		await _wait(0.8)
		if loose_after == 0 and structure.lost_mass > 0.0:
			loose_after = blow
	print("%s: first piece after %d blows, still closed after 25" % [wall, loose_after])
	_check(false, wall + " cannot be broken through")


## Without the wall that carried it a house comes down, however the dice fall.
func _test_front_wall_gone(dice: int) -> void:
	var house: Structure = await _open("two_storey")
	seed(dice)
	var hole := PackedVector3Array()
	for shard in house.center.size():
		if house.center[shard].z > 3.4 and house.center[shard].y < 2.65:
			house.stand_down(shard)
			house.group[shard] = -1
			hole.append(house.center[shard])
	house.wound_at(hole, _site.clock())
	house.needs_solve = true
	var before := _site.destroyed()
	await _settle(house, 7.0)
	_report("two_storey without its front wall, dice %d" % dice)
	_check(_site.destroyed() > before + 0.1, "a house must notice that its front wall is gone")


## A dozen hammer blows at the foot of a wall make a hole there and leave the roof alone.
func _test_hole_at_the_foot(building: String) -> void:
	var house: Structure = await _open(building)
	await _wait(0.1)
	var side := house.box.end.z + 0.6
	var at := house.box.get_center() + Vector3.RIGHT * house.box.size.x * 0.15
	at.y = 0.7
	for blow in 14:
		var hit := _ray(Vector3(at.x, at.y, side), at)
		if not hit.is_empty():
			_site.strike(hit, Vector3.FORWARD, 1000.0, 0.42, 3.4)
		await _wait(0.9)
	await _settle(house, 4.0)
	_check(house.lost_mass > 0.0, "a hammer must make a hole in the " + building)
	var highest := 0.0
	for shard in house.center.size():
		if not house.graph.standing[shard]:
			highest = maxf(highest, house.center[shard].y)
	_report("%s, hole at the foot, damage up to %.1f m" % [building, highest])
	_check(highest < 2.9, "a hole at the foot must not bring down the roof of the " + building)


## The first to fall after a blast is what is near it; three of them bring the house down.
func _test_collapse_runs_from_the_charge() -> void:
	var house: Structure = await _open("two_storey")
	await _wait(0.1)
	var charge := _set_off(house, Vector3(house.middle.x + 0.7, 0.8, house.box.end.z + 1.0))
	await _wait(0.3)
	var farthest := 0.0
	for shard in house.center.size():
		if not house.graph.standing[shard]:
			farthest = maxf(farthest, house.center[shard].distance_to(charge))
	_report("two_storey, 0.3 s after the charge, damage up to %.1f m from it" % farthest)
	_check(farthest < 4.0, "a collapse must start at the charge")
	for x: float in [-2.5, 3.5]:
		_set_off(house, Vector3(house.middle.x + x, 0.8, house.box.end.z + 1.0))
		await _wait(0.1)
	await _settle(house, 9.0)
	_report("two_storey, three charges at one wall")
	_check(_site.destroyed() > 0.3, "three charges must bring a house down")


## One blow makes a hole, and what is above it stays: the weight goes round.
func _test_tall_house_bridges_a_hole(building: String, at: Vector3) -> void:
	var house: Structure = await _open(building)
	await _wait(0.1)
	var middle := house.box.get_center()
	_set_off(house, Vector3(middle.x + at.x, at.y, house.box.end.z + 1.0))
	await _settle(house, 10.0)
	_report("%s, one charge at %.1v" % [building, at])
	_check(house.lost_mass > 0.0, "a charge must make a hole in the " + building)
	_check(_site.destroyed() < 0.1, "one charge must not bring down the " + building)


## Holes made one after another add up; they do not shake the house loose like charges set off
## together.
func _test_single_blows_add_up() -> void:
	var house: Structure = await _open("two_storey")
	await _wait(0.1)
	var before := 0.0
	for side: Vector3 in [Vector3.BACK, Vector3.RIGHT]:
		_set_off(house, Vector3(house.middle.x, 1.2, house.middle.z) + side * 7.0, -side)
		await _wait(1.5)
		_check(house.lost_mass > before, "each charge must make a hole")
		before = house.lost_mass
	await _settle(house, 6.0)
	_report("two_storey, two charges one after another")
	_check(house.shaken == 0.0, "single blasts must not shake a house loose")
	_check(_site.destroyed() < 0.35, "two holes must not bring a house down")


## Explosions beside a hut that do it no harm do not loosen it either.
func _test_blasts_beside_do_no_harm() -> void:
	var hut: Structure = await _open("banya")
	await _wait(0.1)
	var wall := _ray(Vector3(hut.middle.x, 1.2, hut.box.end.z + 3.0), hut.middle)
	var beside: Vector3 = wall.position + Vector3.BACK * 2.0
	var nearest := INF
	for shard in hut.center.size():
		nearest = minf(nearest, hut.center[shard].distance_to(beside))
	_check(nearest < 2.5, "the blast must reach the hut")
	for i in 2:
		_site.explode(beside, 42000.0, 2.5, 11.0)
		await _wait(0.1)
	_check(hut.shaken == 0.0, "a blast that hurts nothing must not shake a hut loose")


## A charge on the first thing that somebody who stands there and looks that way sees.
func _set_off(house: Structure, from: Vector3, way := Vector3.FORWARD) -> Vector3:
	var hit := _ray(from, from + way * house.box.size.length())
	var point: Vector3 = hit.position - way * 0.08
	_site.explode(point, 42000.0, 2.5, 11.0)
	return point


func _test_corners_blown() -> void:
	await _open(HOUSE)
	await _wait(0.1)
	var slowest := 0.0
	for corner: Vector3 in [
		Vector3(-2.3, 0.6, 2.2),
		Vector3(2.3, 0.6, 2.2),
		Vector3(-2.3, 0.6, -2.2),
		Vector3(2.3, 0.6, -2.2)
	]:
		_site.explode(corner, 42000.0, 2.5, 11.0)
		await _wait(0.1)
	for i in 6:
		for n in 60:
			await physics_frame
			slowest = maxf(slowest, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
		_report("four corners blown, second %d" % (i + 1))
	var biggest := 0
	for debris: Debris in _site.get("_debris").values():
		biggest = maxi(biggest, debris.shards.size())
	print("the biggest lump has %d shards" % biggest)
	print("slowest physics step %.1f ms" % (slowest * 1000.0))
	_check(_site.destroyed() > 0.6, "a house without corners must come down")
	_site.restore()
	_check(_site.destroyed() == 0.0 and _site.debris_count() == 0, "restore brings everything back")
