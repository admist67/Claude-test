extends SceneTree
## Saw blades in flight, barrels and the powder that leads to them:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_throwers.gd

const DISC := preload("res://tools_player/disc/flying_disc.tscn")
const KEG := preload("res://tools_player/barrel/keg.tscn")
const TRAIL := preload("res://tools_player/barrel/powder_trail.tscn")

var _failed := 0
var _site: Worksite


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	await _test_disc_fells_trees()
	await _test_disc_mows_a_fence()
	await _test_disc_jumps_and_sticks()
	await _test_disc_and_barrel()
	await _test_what_a_barrel_stands()
	await _test_fire_runs()
	await _test_fire_at_a_crossing()
	await _test_powder_falls_with_the_floor()
	print("throwers: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _open(buildings: Dictionary[Vector3, String]) -> Array[Structure]:
	if _site:
		_site.queue_free()
		await process_frame
	seed(3)
	_site = load("res://destruction/demolition.tscn").instantiate()
	_site.patient = true
	root.add_child(_site)
	var list: Array[Structure] = []
	for at in buildings:
		list.append(_site.add_building(buildings[at], Transform3D(Basis.IDENTITY, at)))
	_site.finish_map()
	await _wait(0.1)
	return list


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _throw(from: Vector3, to: Vector3, up := Vector3.UP) -> FlyingDisc:
	var disc: FlyingDisc = DISC.instantiate()
	disc.up = up
	disc.gravity = 2.4
	disc.launch(_site, from, (to - from).normalized() * 46.0)
	return disc


func _put(at: Vector3) -> Keg:
	var keg: Keg = KEG.instantiate()
	keg.stand(_site, Transform3D(Basis.IDENTITY, at))
	return keg


func _fallen(structure: Structure) -> float:
	var gone := 0
	for owner in structure.group:
		gone += int(owner != 0)
	return float(gone) / structure.group.size()


func _stuck() -> int:
	return get_nodes_in_group(FlyingDisc.STUCK).size()


func _test_disc_fells_trees() -> void:
	for tree: String in ["birch", "linden", "apple", "poplar", "pole"]:
		var trunk := (await _open({Vector3.ZERO: tree}))[0]
		var discs := 0
		while _fallen(trunk) < 0.5 and discs < 4:
			_throw(Vector3(0, 1.5, 12), Vector3(0, 0.9, 0))
			discs += 1
			await _wait(1.5)
		print("%s: down after %d discs" % [tree, discs])
		_check(discs <= 3, "three discs are enough for a %s" % tree)
		_check(_fallen(trunk) < 1.0, "a stump of the %s stays" % tree)


func _test_disc_mows_a_fence() -> void:
	var row := await _open(
		{
			Vector3.ZERO: "fence_picket",
			Vector3(4.8, 0, 0): "fence_picket",
			Vector3(9.6, 0, 0): "fence_picket"
		}
	)
	_throw(Vector3(-8, 0.8, 0.03), Vector3(8, 0.8, 0.03))
	await _wait(3.0)
	var parts := row.map(_fallen)
	print("fence along its row: fallen %.2f, %.2f, %.2f" % parts)
	_check(parts[0] > 0.2 and parts[1] > 0.1, "one disc goes through more than one fence")
	var stumps := 0
	for debris: Debris in _site._debris.values():
		stumps += int(debris.is_nailed())
	print("%d stumps stand" % stumps)
	_check(stumps > 15, "what is under the cut stays")


func _test_disc_jumps_and_sticks() -> void:
	await _open({Vector3.ZERO: "test_metal"})
	var disc := _throw(Vector3(0, 1.5, 9), Vector3(0, 1.1, 0))
	await _wait(0.35)
	_check(is_instance_valid(disc) and disc.velocity.z > 5.0, "a disc jumps back off metal")
	await _open({Vector3.ZERO: "test_brick_wall"})
	disc = _throw(Vector3(0, 1.5, 9), Vector3(0, 1.1, 0))
	await _wait(0.5)
	_check(_stuck() == 1 and disc.global_position.y > 0.9, "a disc stays in a brick wall")
	_throw(Vector3(1.5, 1.5, 9), Vector3(1.5, 0.0, 5))
	await _wait(0.5)
	_check(_stuck() == 2, "and in the ground")
	for i in FlyingDisc.MOST + 4:
		_throw(Vector3(-1.4 + i * 0.12, 1.5, 9), Vector3(-1.4 + i * 0.12, 1.4, 0))
	await _wait(0.6)
	_check(_stuck() <= FlyingDisc.MOST, "the oldest of too many are taken away")
	_site.explode(Vector3(0, 0.6, 0.3), 95000.0, 3.7, 9.0)
	await _wait(2.0)
	_check(_site.destroyed() > 0.1, "the wall is gone")
	_site.restore()
	await _wait(0.1)
	_check(_stuck() == 0, "restoring takes the discs away")


func _test_disc_and_barrel() -> void:
	await _open({Vector3(20, 0, 0): "birch"})
	var keg := _put(Vector3.ZERO)
	await _wait(0.5)
	_check(not keg.burning(), "a barrel just stands")
	_throw(Vector3(0, 0.4, 6), Vector3(0, 0.3, 0))
	await _wait(0.4)
	_check(is_instance_valid(keg) and not keg.burning(), "a barrel stands one disc")
	_throw(Vector3(0, 0.4, 6), Vector3(0, 0.3, 0))
	await _wait(0.4)
	_check(is_instance_valid(keg) and keg.burning(), "the second one lets it leak and burn")
	await _wait(Keg.LEAKS.y + 0.2)
	_check(not is_instance_valid(keg), "and it goes off")


func _test_what_a_barrel_stands() -> void:
	await _open({Vector3(20, 0, 0): "birch"})
	var low := _put(Vector3(0, 0.8, 0))
	var high := _put(Vector3(12, 5.0, 0))
	await _wait(1.3)
	_check(not low.burning(), "a barrel stands a fall off a table")
	_check(high.burning(), "but not one off a roof")
	await _wait(Keg.LEAKS.y + 0.3)
	_check(is_instance_valid(low) and not is_instance_valid(high), "far away the blast is harmless")
	var next := _put(Vector3(3.0, 0, 0))
	await _wait(0.2)
	low.light(0.1)
	await _wait(Keg.CATCHES.y + 0.4)
	_check(not is_instance_valid(next), "a barrel sets off the one beside it")


## Powder from the first place to the last one, all joined.
func _pour(trail: PowderTrail, from: Vector3, to: Vector3) -> int:
	var point := -1
	var steps := int(from.distance_to(to) / PowderTrail.STEP)
	for i in steps + 1:
		point = trail.pour(from.lerp(to, float(i) / steps), point)
	return point


func _trail() -> PowderTrail:
	var trail: PowderTrail = TRAIL.instantiate()
	trail.start(_site)
	return trail


func _test_fire_runs() -> void:
	await _open({Vector3(20, 0, 0): "birch"})
	var trail := _trail()
	var end := _pour(trail, Vector3.ZERO, Vector3(10, 0, 0))
	var reached: Array[Vector3] = []
	trail.reached.connect(func(at: Vector3) -> void: reached.append(at))
	trail.light(end)
	await _wait(1.0)
	_check(trail.burning(), "ten metres of powder burn longer than a second")
	_check(reached[-1].x < 7.0 and reached[-1].x > 3.0, "the fire runs at a steady pace")
	await _wait(1.5)
	_check(not trail.burning() and reached[-1].x < 0.1, "it gets to the other end and goes out")
	_check(trail.near(Vector3(5, 0, 0), 3.0) < 0, "nothing is left to burn")
	_pour(trail, Vector3(0, 0, 4), Vector3(4, 0, 4))
	_site.explode(Vector3(4, 0.3, 4), 20000.0, 1.0, 3.0)
	await _wait(0.1)
	_check(trail.burning(), "a blast lights powder")
	trail.clear()
	await _wait(0.1)
	_check(not trail.burning(), "a restored map has no powder")


func _test_fire_at_a_crossing() -> void:
	await _open({Vector3(20, 0, 0): "birch"})
	var trail := _trail()
	_pour(trail, Vector3(-3, 0, 0), Vector3(3, 0, 0))
	var end := _pour(trail, Vector3(0, 0, 3), Vector3(0, 0, -3))
	var seen := {}
	trail.reached.connect(func(at: Vector3) -> void: seen[Vector2i(at.round().x, at.round().z)] = 1)
	trail.light(end)
	await _wait(2.0)
	for tip: Vector2i in [Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, 3)]:
		_check(seen.has(tip), "from a crossing the fire runs to %s" % tip)


func _test_powder_falls_with_the_floor() -> void:
	var table := (await _open({Vector3.ZERO: "yard_table"}))[0]
	var middle := table.box.get_center()
	var top := Vector3(middle.x, table.box.end.y, middle.z)
	var trail := _trail()
	_pour(trail, top + Vector3(-0.6, 0.1, 0), top + Vector3(0.6, 0.1, 0))
	top = trail.place_of(3)
	_check(top.y > 0.5, "powder lies on a table")
	var from := top + Vector3(0.1, 1.0, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.0, Structure.LAYER)
	_site.strike(
		root.world_3d.direct_space_state.intersect_ray(ray), Vector3.DOWN, 20000.0, 1.2, 4.0
	)
	await _wait(1.5)
	_check(_fallen(table) > 0.5, "the table is broken")
	_check(trail.near(top, 0.3) < 0, "powder falls with what it lay on")
	_check(not trail.burning(), "a blow does not light it")
	_site.queue_free()
	await process_frame
