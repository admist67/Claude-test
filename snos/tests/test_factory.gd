extends SceneTree
## The whole brickworks: everything has room, stands untouched, breaks where it is hit.
## godot --headless --fixed-fps 60 --path . -s res://tests/test_factory.gd

## Metres two buildings may reach into each other: a hand's breadth.
const TOUCH := 0.12
const SHOULDERS := 0.36
const TALL := 1.75
## A man steps over what is lower.
const STEP := 0.42
## What the charge in the player's hands does.
const CHARGE := 42000.0
const REACH := 2.5
const PUSH := 9.0
## And what the plane drops on the beacon.
const BOMB := 95000.0
const BOMB_REACH := 3.7

var _failed := 0
var _scene: Game
var _site: Demolition
var _worst := 0.0
var _spent := 0.0
var _steps := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	seed(4)
	_scene = load("res://scenes/factory.tscn").instantiate()
	root.add_child(_scene)
	_site = _scene.demolition
	_site.patient = true
	var from := Time.get_ticks_msec()
	while not _scene.ready_to_play:
		await process_frame
	var shards := 0
	for structure in _site.structures:
		shards += structure.center.size()
	print(
		(
			"factory: %d buildings, %d shards, built in %d ms"
			% [_site.structures.size(), shards, Time.get_ticks_msec() - from]
		)
	)
	_check(shards <= 26000, "not more shards than a phone can take")
	_test_room()
	await _test_ways()
	_test_heaps()
	await _test_stands()
	await _test_loose_things()
	await _test_silo()
	await _test_stack()
	await _test_hall()
	_test_restore()
	await _test_hammer_on_everything()
	print("factory: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		var from := Time.get_ticks_usec()
		await physics_frame
		var step := (Time.get_ticks_usec() - from) / 1000.0
		_worst = maxf(_worst, step)
		_spent += step
		_steps += 1


func _report(what: String) -> void:
	print(
		(
			"%s: destroyed %.1f%%, debris %d, moving %d, step %.1f ms, worst %.1f ms"
			% [
				what,
				_site.destroyed() * 100.0,
				_site.debris_count(),
				_site.moving_count(),
				_spent / maxi(_steps, 1),
				_worst
			]
		)
	)
	_worst = 0.0
	_spent = 0.0
	_steps = 0


func _find(building: String) -> Array[Structure]:
	var found: Array[Structure] = []
	for structure in _site.structures:
		if structure.blueprint == Blueprint.read(building):
			found.append(structure)
	return found


func _fallen(structure: Structure) -> float:
	var left := 0
	for shard in structure.group.size():
		left += int(structure.group[shard] == 0)
	return 1.0 - left / float(structure.group.size())


## No two buildings stand in each other. Boxes round a whole building tell which pairs to look at,
## then its pieces decide: a truck may well stand under a crane.
func _test_room() -> void:
	var boxes: Array[AABB] = []
	for structure in _site.structures:
		var box := structure.place * FactoryMap.outline(structure.blueprint)
		boxes.append(box)
		var foot := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		var inside := _scene.map.borders.encloses(foot)
		_check(inside, "%s can be reached at %.1v" % [structure.blueprint.name, box.get_center()])
	var pieces: Dictionary[int, Array] = {}
	for a in boxes.size():
		for b in range(a + 1, boxes.size()):
			if _is_fence(a) and _is_fence(b):
				continue  # the foot of one panel holds the next one too
			if not boxes[a].grow(-TOUCH * 0.5).intersects(boxes[b].grow(-TOUCH * 0.5)):
				continue
			for i: int in [a, b]:
				if not pieces.has(i):
					pieces[i] = _pieces(_site.structures[i])
			var both := boxes[a].intersection(boxes[b])
			var deepest := _deepest(pieces[a], pieces[b], both)
			_check(
				deepest <= TOUCH,
				(
					"%s and %s have room at %.1v (%.2f m)"
					% [
						_site.structures[a].blueprint.name,
						_site.structures[b].blueprint.name,
						both.get_center(),
						deepest
					]
				)
			)


func _is_fence(index: int) -> bool:
	return _site.structures[index].blueprint.name in ["fence_panel", "fence_broken", "gate_steel"]


## A box round every element, turned like the building.
func _pieces(structure: Structure) -> Array[AABB]:
	var plan := structure.blueprint
	var list: Array[AABB] = []
	for element in plan.element_count:
		var box := AABB()
		for shard in range(plan.element_first[element], plan.element_first[element + 1]):
			for corner in range(plan.hull_first[shard], plan.hull_first[shard + 1]):
				var at := structure.place * (plan.center[shard] + plan.hull[corner])
				box = AABB(at, Vector3.ONE * 1e-4) if box.size == Vector3.ZERO else box.expand(at)
		list.append(box)
	return list


func _deepest(first: Array, second: Array, both: AABB) -> float:
	var deepest := 0.0
	var near := second.filter(func(box: AABB) -> bool: return box.intersects(both))
	for a: AABB in first:
		if not a.intersects(both):
			continue
		for b: AABB in near:
			if a.intersects(b):
				var size := a.intersection(b).size
				deepest = maxf(deepest, size[size.min_axis_index()])
	return deepest


## A man can walk all streets of the yard, and up to every door.
func _test_ways() -> void:
	await physics_frame
	var man := CapsuleShape3D.new()
	man.radius = SHOULDERS
	man.height = TALL - STEP
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = man
	query.collision_mask = Structure.LAYER
	for way: Array in FactoryLayout.WAYS:
		for i in way.size() - 1:
			var hit := _walk(way[i], way[i + 1], query)
			var blocker := ""
			if hit:
				blocker = _site.ride(hit).structure.blueprint.name
			_check(
				hit.is_empty(), "%s blocks the way at %.1v" % [blocker, hit.get("position", way[i])]
			)


## One stands on the heaps instead of falling into them.
func _test_heaps() -> void:
	var space := _scene.get_world_3d().direct_space_state
	for heap: Array in FactoryLayout.HEAPS:
		var top := Vector3(heap[0], heap[3] + 2.0, heap[1])
		var query := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 20.0)
		var hit := space.intersect_ray(query)
		_check(hit and hit.position.y > heap[3] * 0.6, "the %s carries a man" % heap[4])


## The first thing in the way, or nothing.
func _walk(from: Vector2, to: Vector2, query: PhysicsShapeQueryParameters3D) -> Dictionary:
	var space := _scene.get_world_3d().direct_space_state
	var steps := ceili(from.distance_to(to) / 0.4)
	for step in steps + 1:
		var at := from.lerp(to, step / float(steps))
		query.transform.origin = Vector3(at.x, STEP + (TALL - STEP) * 0.5, at.y)
		var hits := space.intersect_shape(query, 1)
		if hits:
			return {"rid": hits[0].rid, "position": query.transform.origin}
	return {}


func _test_stands() -> void:
	for structure in _site.structures:
		structure.needs_solve = true
	await _wait(6.0)
	_report("untouched")
	_check(_site.destroyed() == 0.0, "nothing falls by itself")
	for structure in _site.structures:
		_check(structure.failing.is_empty(), "%s is not overloaded" % structure.blueprint.name)


func _test_loose_things() -> void:
	for kind: String in ["brick_stack", "cable_drum", "dumpster", "forklift"]:
		var thing := _find(kind)[0]
		_site.explode(thing.middle + Vector3(1.4, -0.3, 0), 40000.0, 3.4, 10.0)
		await _wait(1.0)
		_check(_fallen(thing) > 0.8, "a blast throws the %s" % kind)
	_report("loose things")


## One bomb at one leg.
func _test_silo() -> void:
	var silo := _find("silo")[0]
	_site.explode(silo.place * Vector3(1.5, 0.8, 1.5), BOMB, BOMB_REACH, PUSH)
	await _wait(5.0)
	_report("silo, one leg, %.0f%% fallen" % (_fallen(silo) * 100.0))
	_check(_fallen(silo) > 0.8, "a silo with a leg gone goes over")


## Cut on the side of the road, so that it goes over the road.
func _test_stack() -> void:
	var stack := _find("stack")[0]
	for side: float in [-0.3, 0.3]:
		var angle := -PI * 0.5 + side
		var foot := stack.place * (Vector3(sin(angle), 0, cos(angle)) * 2.1 + Vector3.UP * 1.3)
		_site.explode(foot, BOMB, BOMB_REACH, PUSH)
	await _wait(9.0)
	var left := _highest(stack)
	_report("stack, %.0f%% fallen, %.0f m left" % [_fallen(stack) * 100.0, left])
	_check(left < stack.box.size.y * 0.7, "the stack comes down")


## How high what still stands of a building reaches, or what lies of it.
func _highest(structure: Structure) -> float:
	var top := 0.0
	for shard in structure.group.size():
		if structure.group[shard] == 0:
			top = maxf(top, structure.center[shard].y)
	for id in _site._debris:
		var piece: Debris = _site._debris[id]
		if piece.structure == structure:
			top = maxf(top, piece.now.origin.y)
	return top


func _test_hall() -> void:
	var hall := _find("kiln_hall")[0]
	for spot: Vector3 in [
		Vector3(-9, 1, 6), Vector3(9, 1, 6), Vector3(-9, 1, -6), Vector3(9, 1, -6)
	]:
		_site.explode(hall.place * spot, CHARGE, REACH, PUSH)
	await _wait(5.0)
	_report("kiln hall, four charges, %.0f%% fallen" % (_fallen(hall) * 100.0))
	_check(_fallen(hall) > 0.03, "the hall breaks")


func _test_restore() -> void:
	_scene.restore()
	_check(_site.destroyed() == 0.0 and _site.debris_count() == 0, "restore brings all back")


## One blow at breast height on every kind of building.
func _test_hammer_on_everything() -> void:
	var tried: Dictionary[Blueprint, bool] = {}
	for structure in _site.structures:
		if tried.has(structure.blueprint):
			continue
		tried[structure.blueprint] = true
		var near := 0
		for shard in structure.group.size():
			var height := absf(structure.center[shard].y - 1.2)
			if height < absf(structure.center[near].y - 1.2):
				near = shard
		var hit := {"rid": structure.bodies[near], "normal": Vector3.BACK, "shape": 0}
		hit.position = structure.center[near]
		_site.strike(hit, Vector3.FORWARD, 1000.0, 0.42, 3.4)
		await _wait(0.1)
	_report("a blow on each of %d kinds" % tried.size())
	_test_restore()
