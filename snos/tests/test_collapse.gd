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
	await _test_front_wall_gone()
	await _test_corners_blown()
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


func _test_front_wall_gone() -> void:
	var house: Structure = await _open(HOUSE)
	for shard in house.center.size():
		if house.center[shard].z > 1.75 and house.center[shard].y < 2.65:
			house.stand_down(shard)
			house.group[shard] = -1
	house.needs_solve = true
	for i in 5:
		await _wait(1.0)
		_report("front wall gone, second %d" % (i + 1))
	_print_strained(house)
	_check(_site.destroyed() > 0.3, "the roof must notice that the front wall is gone")


func _print_strained(structure: Structure) -> void:
	structure.graph.solve(20.0)
	var found := structure.graph.overloaded
	var bonds := found.keys()
	bonds.sort_custom(func(a: int, b: int) -> bool: return found[a] > found[b])
	for bond: int in bonds.slice(0, 6):
		var a := structure.blueprint.bond_a[bond]
		var b := structure.blueprint.bond_b[bond]
		print(
			(
				"   %d%% %s-%s %.1v"
				% [
					found[bond] * 5.0,
					structure.material_of(a).title,
					structure.material_of(b).title,
					structure.bond_middle[bond]
				]
			)
		)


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
