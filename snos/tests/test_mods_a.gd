extends SceneTree
## Modified hammer, saw and breaker: godot --headless --fixed-fps 60 --path . -s res://tests/test_mods_a.gd

var _failed := 0
var _ground: StaticBody3D
var _site: Worksite
var _player: Player


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_ground = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	_ground.add_child(shape)
	root.add_child(_ground)
	_player = load("res://player/player.tscn").instantiate()
	root.add_child(_player)
	await _test_heavy()
	await _test_maul()
	await _test_diamond()
	await _test_pole()
	await _test_wedge()
	await _test_vibro()
	await _test_together()
	await _test_steel()
	await _test_looking_away()
	print("mods a: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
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


func _aim(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + (to - from) * 1.5, 15)
	var hit := root.world_3d.direct_space_state.intersect_ray(query)
	if hit:
		hit.way = (to - from).normalized()
	return hit


## Kilograms and width of what does not stand any more.
func _hole(structure: Structure) -> Vector2:
	var box := AABB()
	var mass := 0.0
	for shard in structure.center.size():
		if structure.graph.standing[shard]:
			continue
		mass += structure.graph.mass[shard]
		var at := structure.center[shard]
		box = box.expand(at) if box.has_surface() else AABB(at, Vector3.ONE * 0.001)
	return Vector2(mass, maxf(box.size.x, box.size.y))


## The first thing of a building that a look from the front meets at this height.
func _meet(height: float, chip := &"") -> Dictionary:
	for step in 40:
		for side: float in [1.0, -1.0]:
			var x := step * 0.07 * side
			var hit := _aim(Vector3(x, 1.5, 9.0), Vector3(x, height, 0))
			if hit and hit.collider == null:
				if chip == &"" or _site.material_at(hit).chip == chip:
					return hit
	return {}


func _tool(which: String, mod: StringName) -> PlayerTool:
	var tool: PlayerTool = load("res://tools_player/%s/%s.tscn" % [which, which]).instantiate()
	tool.player = _player
	tool.demolition = _site
	_player.add_child(tool)
	tool.take_out()
	tool.fit(mod)
	return tool


## The player stands so far in front of the building and looks at this height.
func _stand(away: float, height: float, x := 0.0) -> void:
	await _look_at(Vector3(x, height, 0), away)


func _look_at(point: Vector3, away: float) -> void:
	_player.stand_at(Transform3D(Basis.IDENTITY, Vector3(point.x, 0.02, away)))
	await _wait(0.2)
	var way := point - _player.eyes().origin
	_player._pitch = atan2(way.y, -way.z)
	await _wait(0.1)


func _test_heavy() -> void:
	var made := {}
	for held: float in [0.05, 1.3]:
		var wall: Structure = await _open("test_brick_wall")
		var hammer := _tool("hammer", &"heavy")
		await _stand(1.4, 1.3)
		hammer.press()
		await _wait(held)
		if held > 1.0:
			_check(wall.lost_mass == 0.0, "nothing is struck while the hammer is held back")
			_check(hammer.waiting() == 1.0, "the ring shows that it is drawn back all the way")
		hammer.release()
		await _wait(2.5)
		made[held] = _hole(wall)
		hammer.free()
	print("a touch and a full swing take out: %s" % made)
	_check(made[0.05].x < 60.0, "a touch strikes like the plain hammer")
	_check(made[1.3].y > 0.8 and made[1.3].y < 1.9, "a full swing makes a hole of a metre or so")


func _test_maul() -> void:
	for thing in [["fence_board", 1.0], ["test_log_wall", 1.2], ["pole", 1.2]]:
		var structure: Structure = await _open(thing[0])
		var hit := _meet(thing[1], &"splinter")
		var spot := _site.ride(hit)
		var long: float = Cleft.grain_of(structure, Cleft.run_of(structure, spot.shard)).length()
		_check(_site.wrecking.cleave(hit, Vector3.RIGHT), "a maul splits what is in a " + thing[0])
		var halves := 0
		for debris: Debris in _site._debris.values():
			halves += int(debris.reach * 2.0 > long * 0.7)
		print("%s: %.1f m long, %d long parts" % [thing[0], long, halves])
		_check(halves >= 2, "the parts are as long as it was")
		if Cleft.has_pieces(structure, Cleft.run_of(structure, spot.shard)):
			var plan := structure.blueprint
			var part: Node3D = _site.canvas._shard_meshes[structure.index][
				-1 - plan.element_cluster[plan.element[spot.shard]]
			]
			_check(part.visible, "both of them are seen, %s" % thing[0])
	var wall: Structure = await _open("test_brick_wall")
	var maul := _tool("hammer", &"maul")
	await _stand(1.4, 1.3)
	maul.press()
	await _wait(0.6)
	maul.release()
	await _wait(1.0)
	_check(wall.lost_mass == 0.0, "a maul jumps off a brick wall")
	maul.free()
	await _open("birch")
	var blows := 0
	while _site.debris_count() == 0 and blows < 9:
		_site.wrecking.chop(_aim(Vector3(0.1, 1.6, 1.5), Vector3(0, 0.9, 0)), 0.52)
		blows += 1
		await _wait(0.8)
	_check(blows == 2, "a birch falls after two blows, not %d" % blows)


## Seconds that the saw with this chain needs for the same cut.
func _saw(building: String, mod: StringName, height: float, longest: float) -> float:
	var structure: Structure = await _open(building)
	var saw := _tool("saw", mod)
	await _stand(1.5, height)
	saw.press()
	var spent := 0.0
	while structure.lost_mass == 0.0 and spent < longest:
		await _wait(0.1)
		spent += 0.1
		var broken := 0
		for health in structure.graph.bond_health:
			broken += int(health <= 0.0)
		if broken >= 2:
			break
	saw.free()
	return spent


func _test_diamond() -> void:
	var stone := {}
	var wood := {}
	for mod: StringName in [&"", &"diamond"]:
		stone[mod] = await _saw("test_brick_wall", mod, 1.3, 6.0)
		wood[mod] = await _saw("birch", mod, 0.9, 9.0)
	print("sawn through in s: brick %s, birch %s" % [stone, wood])
	_check(stone[&"diamond"] < 2.5 and stone[&""] >= 6.0, "only diamonds go through brick")
	_check(wood[&"diamond"] > wood[&""] * 1.6, "they are slow in wood")


func _test_pole() -> void:
	var tree: Structure = await _open("birch")
	var saw := _tool("saw", &"pole")
	var high := 0
	for shard in tree.center.size():
		if absf(tree.center[shard].y - 4.4) < absf(tree.center[high].y - 4.4):
			high = shard
	await _look_at(tree.center[high], 2.4)
	saw.press()
	for i in 60:
		await _wait(0.1)
		if tree.lost_mass > 0.0:
			break
	_check(tree.lost_mass > 0.0, "the pole saw reaches what is 4.4 m high")
	_check(tree.graph.standing[0] == 1, "and the trunk below stays")
	var wires := Wires.new(_site)
	_site.add_child(wires)
	var hook := {"structure": tree, "shard": 0}
	wires.hang(
		hook.merged({"point": Vector3(-6, 5, 0)}), hook.merged({"point": Vector3(6, 5, 0)}), 0.3
	)
	var from := Vector3(1, 1.6, 2)
	var found := wires.look_at_wire(from, (Vector3(1, 4.7, 0) - from).normalized(), 5.6)
	_check(found.get("end", -1) == 1, "a wire is seen")
	wires.cut(found)
	_check(
		wires.look_at_wire(from, (Vector3(1, 4.7, 0) - from).normalized(), 5.6).is_empty(),
		"a cut one is not"
	)
	saw.free()


func _test_wedge() -> void:
	for thing in [
		["test_brick_wall", 1.2, 0.0], ["test_concrete", 1.2, -1.4], ["site_frame", 1.4, 0.0]
	]:
		var structure: Structure = await _open(thing[0])
		var hit := _meet(thing[1])
		var element := structure.blueprint.element[_site.ride(hit).shard]
		var breaker := _tool("breaker", &"wedge")
		await _stand((hit.position as Vector3).z + 1.2, thing[1], (hit.position as Vector3).x)
		breaker.press()
		await _wait(0.9)
		_check(structure.lost_mass == 0.0, "nothing happens at first")
		var spent := 0.9
		while structure.lost_mass == 0.0 and spent < 4.0:
			await _wait(0.1)
			spent += 0.1
		breaker.release()
		await _wait(0.5)
		_again()
		var left := 0
		for shard in structure.center.size():
			left += int(
				(
					structure.blueprint.element[shard] == element
					and structure.graph.standing[shard] == 1
				)
			)
		var hole := _hole(structure)
		print(
			(
				"%s: cracked in %.1f s, %.0f kg, %.1f m, %d of its shards stand"
				% [thing[0], spent, hole.x, hole.y, left]
			)
		)
		_check(spent < 2.6, "a wedge cracks a " + thing[0])
		if thing[0] != "test_brick_wall":
			_check(left == 0, "all of the column is gone")
		breaker.free()


## What lies broken can be split and burst again.
func _again() -> void:
	for debris: Debris in _site._debris.values().slice(0, 12):
		var from := debris.now.origin + Vector3(0, 0.1, 3)
		var hit := _aim(from, debris.now.origin)
		if hit.is_empty() or _site.ride(hit).is_empty():
			continue
		_site.wrecking.cleave(hit, Vector3.RIGHT)
		hit = _aim(from, from + Vector3(0, 0, -3))
		if hit and not _site.ride(hit).is_empty():
			_site.wrecking.burst(hit, _site.wrecking.round_wedge(hit))


func _test_vibro() -> void:
	var wall: Structure = await _open("test_brick_wall")
	var breaker := _tool("breaker", &"vibro")
	await _stand(1.4, 1.2)
	breaker.press()
	await _wait(1.0)
	_check(wall.lost_mass == 0.0, "at first the wall only shakes")
	await _wait(3.5)
	breaker.release()
	await _wait(1.0)
	var biggest := 0
	for debris: Debris in _site._debris.values():
		biggest = maxi(biggest, debris.shards.size())
	print("shaken for 4.5 s: %s, the biggest lump has %d shards" % [_hole(wall), biggest])
	_check(_hole(wall).y > 1.2, "then it comes down two metres wide")
	_check(biggest > 3, "in lumps")
	breaker.free()
	await _open("izba")
	var slowest := 0.0
	var hit := _meet(1.2)
	for i in 40:
		await _wait(1.0 / 13.0)
		var before := Time.get_ticks_usec()
		_site.tremor.shake(hit, 1.0, 1.0 / 13.0)
		slowest = maxf(slowest, (Time.get_ticks_usec() - before) / 1000.0)
	print("the slowest portion of shaking took %.1f ms" % slowest)
	_check(slowest < 25.0, "shaking is no heavy work")


## Something else tears at the wall while the wedge is still at work, and joints of two buildings
## give way in the same moment.
func _test_together() -> void:
	var wall: Structure = await _open("test_brick_wall")
	var hit := _meet(1.2)
	var near: PackedInt32Array = []
	for shard in wall.center.size():
		if wall.center[shard].distance_to(hit.position) < 0.8:
			near.append(shard)
	_site.explode(hit.position + Vector3(0.5, 0, 0.3), 30000.0, 1.6, 3.0)
	await _wait(0.2)
	hit = _meet(1.2)
	_site.wrecking.burst(hit, near)
	await _wait(2.0)
	var gone := 0.0
	for shard in wall.center.size():
		gone += 0.0 if wall.graph.standing[shard] else wall.graph.mass[shard]
	print("a blast and a wedge: %.0f kg gone, %.0f counted" % [gone, wall.lost_mass])
	_check(gone > 0.0 and absf(gone - wall.lost_mass) < 1.0, "nothing is counted twice")
	await _open("izba")
	var fence := _site.add_building("fence_board", Transform3D(Basis.IDENTITY, Vector3(0, 0, 6)))
	_site.finish_map()
	await _wait(0.1)
	var house: Structure = _site.structures[0]
	var ripe: Array[Array] = [[house, house.graph.bond_a.size() - 1], [fence, 0]]
	hit = _meet(1.2)
	_site.tremor._at = hit.position
	_site.tremor._let_go(ripe, hit)
	_check(house.needs_solve and fence.needs_solve, "both are looked at")


func _test_steel() -> void:
	for thing in [["saw", &"diamond"], ["breaker", &"wedge"]]:
		var rack: Structure = await _open("pipe_rack")
		var hit := _meet(1.2)
		_check(_site.material_at(hit).hit_sound == &"metal_hit", "a pipe rack is made of steel")
		var tool := _tool(thing[0], thing[1])
		await _look_at(hit.position, (hit.position as Vector3).z + 1.2)
		tool.press()
		await _wait(3.5)
		tool.release()
		_check(rack.lost_mass == 0.0, "steel is too much for %s" % thing[1])
		tool.free()


func _test_looking_away() -> void:
	var wall: Structure = await _open("test_brick_wall")
	var breaker := _tool("breaker", &"wedge")
	breaker.press()
	for x: float in [-0.9, 0.9, -0.9]:
		await _look_at(Vector3(x, 1.2, 0), 1.4)
		await _wait(0.8)
	_check(wall.lost_mass == 0.0, "a wedge set in another place begins from nothing")
	await _wait(1.2)
	_check(wall.lost_mass > 0.0, "and cracks it when it is left there")
	breaker.free()
