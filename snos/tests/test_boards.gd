extends SceneTree
## What a saw blade in flight makes of boards, face on:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_boards.gd

const DISC := preload("res://tools_player/disc/flying_disc.tscn")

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
	await _test_a_picket_is_two()
	await _test_what_the_stump_hangs_on()
	await _test_cut_again()
	await _test_a_leg_of_a_table()
	for building: String in [
		"fence_board", "shed", "crate", "gate_wide", "wagon", "bale", "izba", "trellis", "poplar"
	]:
		await _test_no_disc_for_nothing(building)
	await _test_the_whole_blade_cuts("fence_picket", 0.62, 0.0)
	await _test_the_whole_blade_cuts("fence_picket", 0.3, 40.0)
	await _test_the_whole_blade_cuts("trellis", 1.0, 0.0)
	await _test_a_pipe_at_its_rim()
	await _test_in_the_rubble()
	print("boards: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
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


func _throw(from: Vector3, way: Vector3, up := Vector3.UP) -> FlyingDisc:
	var disc: FlyingDisc = DISC.instantiate()
	disc.up = up
	disc.gravity = 0.0  # it hits what it was aimed at
	disc.launch(_site, from, way * 46.0)
	return disc


## The pickets that are all of one piece, from left to right.
func _pickets(fence: Structure) -> Array[int]:
	var found: Array[int] = []
	for shard in fence.center.size():
		var board := _site._boards.find(fence, shard)
		if board and board.axis.y > 0.9 and board.own.y - board.own.x > 0.9:
			found.append(shard)
	found.sort_custom(func(a: int, b: int) -> bool: return fence.center[a].x < fence.center[b].x)
	return found


func _throw_at(structure: Structure, shard: int, height: float) -> void:
	var at := structure.center[shard]
	_throw(Vector3(at.x, height + 0.01, at.z + 5.0), Vector3.FORWARD)


## The ends that a disc has made, the one that hangs on first.
func _ends() -> Array[Debris]:
	var ends: Array[Debris] = []
	for debris: Debris in _site._debris.values():
		if debris.nails:
			ends.push_front(debris)
		else:
			ends.append(debris)
	return ends


func _test_a_picket_is_two() -> void:
	var fence := await _open("fence_picket")
	var pickets := _pickets(fence)
	_check(pickets.size() > 12, "most pickets are of one piece")
	_throw_at(fence, pickets[3], 0.6)
	await _wait(0.4)
	var ends := _ends()
	_check(ends.size() >= 2, "a disc makes two of a picket")
	if ends.size() < 2:
		return
	var stump := ends[0]
	var top := ends[-1]
	_check(stump.is_nailed() and stump.frozen, "the lower end hangs on by its nail")
	_check(absf(stump.structure.box.position.y) < 0.01, "ends are at home where the fence is")
	var mass := fence.graph.mass[pickets[3]]
	_check(absf(stump.mass + top.mass - mass) < mass * 0.1, "both together weigh as much as before")
	_check(fence.graph.standing[pickets[3]] == 0, "the picket itself is gone")
	await _wait(1.6)
	_check(_site.has(stump) and stump.now.origin.y > 0.2, "the stump stays up")
	_check(_site.has(top) and top.now.origin.y < 0.3, "the upper end lies on the ground")
	_check(fence.graph.standing.count(0) <= 2, "the fence stands")
	_throw_at(fence, pickets[4], 0.6)
	await _wait(1.0)
	_check(stump.frozen, "a stump does not mind when the next picket is cut")
	_site.restore()
	await _wait(0.2)
	_check(fence.ends == null and _site.debris_count() == 0, "restoring makes the pickets whole")
	_check(fence.graph.standing.count(0) == 0, "and they stand again")
	_throw_at(fence, pickets[3], 0.6)
	await _wait(0.4)
	_check(_ends().size() >= 2, "and can be cut again")


func _test_what_the_stump_hangs_on() -> void:
	var fence := await _open("fence_picket")
	var pickets := _pickets(fence)
	_throw_at(fence, pickets[3], 0.6)
	await _wait(1.0)
	var stump := _ends()[0]
	_site.explode(stump.now.origin + Vector3(0, 0, 5.0), 95000.0, 3.7, 9.0)
	await _wait(0.2)
	_check(stump.frozen, "a blast far away leaves the stump alone")
	for shard in stump.nails:
		fence.graph.standing[shard] = 0
	await _wait(0.3)
	_check(not stump.frozen, "without its rail the stump falls")
	fence = await _open("fence_picket")
	_throw_at(fence, pickets[3], 0.6)
	await _wait(1.0)
	stump = _ends()[0]
	_site.explode(stump.now.origin + Vector3(0, 0, 1.0), 95000.0, 3.7, 9.0)
	await _wait(0.1)
	_check(not stump.frozen, "a blast beside it tears the stump off")


func _test_cut_again() -> void:
	var fence := await _open("fence_picket")
	var pickets := _pickets(fence)
	_throw_at(fence, pickets[3], 0.75)
	await _wait(1.2)
	var ends := _ends()
	var stump := ends[0]
	var before := stump.volume
	_throw_at(fence, pickets[3], 0.5)
	await _wait(0.5)
	_check(not _site.has(stump), "a stump can be cut too")
	stump = _ends()[0]
	_check(stump.is_nailed() and stump.volume < before * 0.8, "a shorter one is left of it")
	var top := ends[-1]
	var along := top.now.basis * Vector3.UP
	var count := _site.debris_count()
	_throw(top.now.origin + Vector3.UP * 3.0, Vector3.DOWN, (along * Vector3(1, 0, 1)).normalized())
	await _wait(0.5)
	_check(not _site.has(top), "an end that lies on the ground is cut")
	_check(_site.debris_count() >= count, "and does not just vanish")


func _test_a_leg_of_a_table() -> void:
	var table := await _open("yard_table")
	_check(not table.blueprint.loose or table.graph.root_health.count(1.0) > 0, "a table stands")
	for shard in table.center.size():
		if table.graph.root_health[shard] > 0.0 and _site._boards.find(table, shard):
			var at := table.center[shard]
			_throw(Vector3(at.x, at.y + 0.02, at.z + 5.0), Vector3.FORWARD)
			await _wait(2.0)
			var nailed := _ends().filter(func(end: Debris) -> bool: return not end.nails.is_empty())
			_check(
				(
					not table.blueprint.loose
					or nailed.all(func(e: Debris) -> bool: return not e.nails.has(-1))
				),
				"the leg of a table does not grow out of the ground"
			)
			return


## Something comes off, or the disc stays in it, or steel beside it turned the disc away.
func _test_no_disc_for_nothing(building: String) -> void:
	var structure := await _open(building)
	var plan := structure.blueprint
	var tried := 0
	var idle := 0
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for attempt in 40:
		var shard := random.randi() % plan.shard_count
		var at := structure.center[shard]
		var way := Vector3.FORWARD if attempt % 2 else Vector3.RIGHT
		var from := at - way * 6.0
		var query := PhysicsRayQueryParameters3D.create(from, at + way, Structure.LAYER)
		var hit := root.world_3d.direct_space_state.intersect_ray(query)
		if at.y < 0.3 or hit.is_empty():
			continue
		if _site.material_at(hit).chip != &"splinter":
			continue
		var along := _site.grain_at(hit)
		along -= way * along.dot(way)
		var up := along.normalized() if along.length() > 0.35 else Vector3.UP
		var disc := _throw(from, way, up)
		await _wait(0.2)
		var has_jumped := is_instance_valid(disc) and disc._jumps > 0
		await _wait(0.5)
		tried += 1
		var fallen := structure.group.count(0) < structure.group.size()
		if not fallen and not has_jumped and get_nodes_in_group(FlyingDisc.STUCK).is_empty():
			print("for nothing: at %.2v of shard %d, way %.0v" % [hit.position, shard, way])
			idle += 1
		_site.restore()
		await _wait(0.1)
		if tried == 6:
			break
	print("%s: %d discs, %d for nothing" % [building, tried, idle])
	_check(tried > 2, "there is wood to hit in %s" % building)
	_check(idle == 0, "no disc flies through %s and leaves no trace" % building)


## A picket, or a lath, is thinner than the blade is wide: whatever part of it touches wood must
## leave a trace.
func _test_the_whole_blade_cuts(building: String, height: float, turn: float) -> void:
	var structure := await _open(building)
	var way := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(turn))
	var aside := way.cross(Vector3.UP)
	var touched := 0
	var idle := 0
	var x := structure.box.position.x
	while x < structure.box.end.x:
		var from := Vector3(x, height, structure.box.get_center().z) - way * 1.6
		x += 0.05
		if not _is_wood_ahead(from, way * 3.2, aside):
			continue
		touched += 1
		_throw(from, way)
		await _wait(0.1)
		if structure.group.count(0) == structure.group.size():
			if get_nodes_in_group(FlyingDisc.STUCK).is_empty():
				idle += 1
				print("for nothing: at x %.2f" % from.x)
		_site.restore()
		await _wait(0.05)
	print("%s at %.2f: %d discs touch it, %d for nothing" % [building, height, touched, idle])
	_check(touched > 15, "there is much of %s to hit" % building)
	_check(idle == 0, "every part of the blade cuts %s" % building)


func _is_wood_ahead(from: Vector3, way: Vector3, aside: Vector3) -> bool:
	for line in range(-12, 13):
		var start := from + aside * line * 0.01
		var query := PhysicsRayQueryParameters3D.create(start, start + way, Structure.LAYER)
		if root.world_3d.direct_space_state.intersect_ray(query):
			return true
	return false


## Thin steel beside its middle turns the disc away.
func _test_a_pipe_at_its_rim() -> void:
	var swing := await _open("swing")
	var pipe := -1
	for shard in swing.center.size():
		if swing.material_of(shard).chip == &"spark" and swing.graph.root_health[shard] > 0.0:
			pipe = shard
	_check(pipe >= 0, "a swing stands on pipes")
	var at := swing.center[pipe]
	var disc := _throw(Vector3(at.x + 0.09, at.y, at.z + 3.0), Vector3.FORWARD)
	await _wait(0.1)
	_check(is_instance_valid(disc) and disc.velocity.normalized().x > 0.2, "a pipe turns it aside")


## Small pieces that lie about hold on to nothing, a disc must cope with them too.
func _test_in_the_rubble() -> void:
	await _open("poplar")
	for height: float in [0.6, 2.0, 3.4]:
		_site.explode(Vector3(0, height, 0.9), 95000.0, 3.7, 9.0)
	await _wait(6.0)
	var tried := 0
	var lost := 0
	for debris: Debris in _site._debris.values():
		if debris.structure.blueprint.bits or not _site.has(debris):
			continue
		var above := debris.now.origin + Vector3.UP * 3.0
		var disc := _throw(above, Vector3.DOWN, Vector3.FORWARD)
		await _wait(0.4)
		tried += 1
		if is_instance_valid(disc) and disc.is_physics_processing():
			lost += 1
		if tried == 15:
			break
	print("rubble: %d discs, %d hang in the air" % [tried, lost])
	_check(tried == 15 and lost == 0, "a disc copes with small pieces")
