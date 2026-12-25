extends SceneTree
## Big pieces break into smaller ones:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_splinters.gd

const CHARGE := [42000.0, 2.5, 11.0]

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
	await _test_felled_tree_snaps()
	await _test_slabs_break_and_come_back()
	await _test_hammer_and_saw_split_a_log()
	print("splinters: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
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
	await _wait(0.1)
	return structure


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _debris() -> Array[Debris]:
	return _site._debris.values()


## Metres from the middle to the end of the longest piece.
func _longest() -> float:
	var reach := 0.0
	for debris in _debris():
		reach = maxf(reach, debris.reach)
	return reach


func _mass() -> float:
	var sum := 0.0
	for debris in _debris():
		sum += debris.mass
	return sum


func _test_felled_tree_snaps() -> void:
	var tree := await _open("poplar")
	var hit := {}
	for i in 80:
		await _wait(0.05)
		var from := Vector3(0, 1.6, 1.2)
		var query := PhysicsRayQueryParameters3D.create(from, Vector3(0, 0.4, -0.6), 15)
		hit = root.world_3d.direct_space_state.intersect_ray(query)
		if hit and hit.collider == null:
			hit.way = (Vector3(0, 0.4, -0.6) - from).normalized()
			_site.saw(hit, Vector3.UP, 1050.0 * 0.05)
		if _site.debris_count() > 0:
			break
	_check(_site.debris_count() == 1, "a sawn tree starts to fall as one piece")
	await _wait(6.0)
	var tall := tree.box.size.y
	print(
		(
			"a poplar of %.1f m: %d pieces, half the longest %.1f m"
			% [tall, _debris().size(), _longest()]
		)
	)
	_check(_longest() < tall * 0.3, "the trunk snaps when it slaps down")


func _test_slabs_break_and_come_back() -> void:
	var stack := await _open("slab_stack")
	var riders: Array[Dictionary] = []
	for shard in stack.center.size():
		riders.append({"structure": stack, "shard": shard, "point": stack.center[shard]})
	_site.explode(Vector3(0, 0.4, 0.9), CHARGE[0], CHARGE[1], CHARGE[2])
	await _wait(5.0)
	print("slabs: %d shards made %d pieces" % [stack.center.size(), _debris().size()])
	_check(_debris().size() > stack.center.size() * 2, "slabs break into smaller pieces")
	_check(_mass() > stack.total_mass * 0.9, "nothing of them vanishes")
	_check(_mass() < stack.total_mass * 1.1, "and nothing is added")
	var gone_on := 0
	for rider in riders:
		var frame: Variant = _site.ride_transform(rider)
		if frame != null and rider.structure != stack:
			gone_on += 1
			var at: Vector3 = (frame as Transform3D) * rider.point
			var debris: Debris = _site._debris[rider.structure.group[rider.shard]]
			var off := at.distance_to(debris.now.origin)
			_check(off < debris.reach + 0.6, "a rider stays with its piece, not %.1f m away" % off)
	_check(gone_on > 3, "what rides on a slab goes on with one of its pieces")
	_site.restore()
	await _wait(0.5)
	_check(_site.debris_count() == 0 and _site.destroyed() == 0.0, "all of it comes back")
	_check(stack.bits == null, "without the pieces of the last time")


func _test_hammer_and_saw_split_a_log() -> void:
	for tool: String in ["hammer", "saw"]:
		await _open("linden")
		_site.explode(Vector3(0.5, 0.3, 0), 30000.0, 1.0, 1.0)
		await _wait(6.0)
		var log: Debris = null
		for debris in _debris():
			var first := debris.structure.blueprint.parts_first
			if debris.shards.size() > 1 or first.is_empty():
				continue
			if first[debris.shards[0] + 1] > first[debris.shards[0]]:
				if log == null or debris.volume > log.volume:
					log = debris
		_check(log != null, "a length of the trunk lies there")
		if log == null:
			continue
		var before := _site.debris_count()
		var blows := 0
		while _site.has(log) and blows < 40:
			var at := log.now.origin
			var hit := {
				"rid": log.body,
				"shape": 0,
				"position": at,
				"normal": Vector3.UP,
				"way": Vector3.DOWN
			}
			if tool == "hammer":
				_site.strike(hit, Vector3.DOWN, 1000.0, 0.42, 3.4)
			else:
				_site.saw(hit, log.now.basis.y, 1050.0 * 0.05)
			blows += 1
			await _wait(0.3 if tool == "hammer" else 0.05)
		print("a length of %.0f kg gives way to the %s after %d blows" % [log.mass, tool, blows])
		_check(_site.debris_count() > before, "the %s splits it" % tool)
