extends SceneTree
## What modifications make of the cannon, the disc launcher and the winch, in the hands of a player:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_mods_c.gd

const TOOLS: Dictionary[String, String] = {
	"cannon": "res://tools_player/cannon/cannon.tscn",
	"disc": "res://tools_player/disc/disc_launcher.tscn",
	"winch": "res://tools_player/winch/winch.tscn",
}

var _failed := 0
var _site: Worksite
var _player: Player


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	await _test_parts_show()
	await _test_grape_spreads()
	await _test_grape_and_stone()
	await _test_chainshot_mows()
	await _test_chainshot_cuts_wires()
	await _test_chainshot_and_brick()
	await _test_guided_turns()
	await _test_guided_is_let_go()
	await _test_blasting()
	await _test_twin_pulls_together()
	await _test_twin_waits()
	await _test_climb_on_a_roof()
	await _test_climb_hangs()
	print("mods c: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


## A new yard, and a player who stands there with this tool.
func _open(buildings: Array, tool: String, mod: StringName, stand: Vector3) -> Array[Structure]:
	if _site:
		_player.queue_free()
		_site.queue_free()
		await process_frame
	seed(3)
	_site = load("res://destruction/demolition.tscn").instantiate()
	_site.patient = true
	root.add_child(_site)
	var list: Array[Structure] = []
	for one: Array in buildings:
		var place := Transform3D(Basis(Vector3.UP, one[2] if one.size() > 2 else 0.0), one[1])
		list.append(_site.add_building(one[0], place))
	_site.finish_map()
	_player = load("res://player/player.tscn").instantiate()
	root.add_child(_player)
	_player.stand_at(Transform3D(Basis.IDENTITY, stand))
	_player.equip(_site, [load(TOOLS[tool])] as Array[PackedScene])
	_player.tool().fit(mod)
	await _wait(0.6)
	return list


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _face(point: Vector3) -> void:
	var way := (point - _player.eyes().origin).normalized()
	_player.set("_yaw", atan2(-way.x, -way.z))
	_player.set("_pitch", asin(way.y))


## Aims, shoots, and holds the button for so long.
func _shoot(at: Vector3, held := 0.05) -> void:
	_face(at)
	_player.tool().press()
	await _wait(held)
	_player.tool().release()


func _fallen(structure: Structure) -> float:
	var gone := 0
	for owner in structure.group:
		gone += int(owner != 0)
	return float(gone) / structure.group.size()


func _torn(structure: Structure) -> int:
	var torn := 0
	for health in structure.graph.bond_health:
		torn += int(health <= 0.0)
	return torn


func _flying(kind: Variant) -> Node:
	for child in _site.get_children():
		if is_instance_of(child, kind):
			return child
	return null


func _where(structure: Structure, shard: int) -> Vector3:
	var frame: Variant = _site.ride_transform({"structure": structure, "shard": shard})
	return (frame as Transform3D) * structure.center[shard] if frame != null else Vector3.INF


func _test_parts_show() -> void:
	for tool in TOOLS:
		await _open([["stump", Vector3(0, 0, -9)]], tool, &"", Vector3.ZERO)
		var parts := _player.tool().get_node(^"Model/Mods").get_children()
		_check(parts.size() == 2, "the %s has parts for both modifications" % tool)
		for part: Node3D in parts:
			_check(not part.visible, "%s hides without its modification" % part.name)
			_check(not Mods.of(part.name).is_empty(), "%s is a modification" % part.name)
			_player.tool().fit(part.name)
			_check(part.visible, "%s shows with its modification" % part.name)


func _test_grape_spreads() -> void:
	for far: float in [4.0, 12.0]:
		var row: Array = []
		for i in 3:
			row.append(["fence_picket", Vector3(-7.2 + 4.8 * i, 0, -far)])
		var fences := await _open(row, "cannon", &"grape", Vector3.ZERO)
		await _shoot(Vector3(0, 0.75, -far))
		await _wait(1.5)
		var wide := AABB(Vector3(0, 0, -far), Vector3.ZERO)
		var gone := 0
		for fence in fences:
			for shard in fence.group.size():
				if fence.group[shard] != 0:
					gone += 1
					wide = wide.expand(fence.center[shard])
		print("grape at %.0f m: %d pieces off, %.1f m wide" % [far, gone, wide.size.x])
		_check(gone > 6, "a load of shot goes through a fence at %.0f m" % far)
		_check(wide.size.x > 1.5, "a whole gap opens in it, %.1f m" % wide.size.x)


func _test_grape_and_stone() -> void:
	var walls := await _open(
		[["test_brick_wall", Vector3(0, 0, -4)]], "cannon", &"grape", Vector3.ZERO
	)
	await _shoot(Vector3(0, 1.3, -4))
	await _wait(1.5)
	print("grape at bricks: %d joints torn, %.3f fallen" % [_torn(walls[0]), _fallen(walls[0])])
	_check(_fallen(walls[0]) < 0.12, "shot only chips a brick wall")
	_check(_torn(walls[0]) > 0, "but it chips it")


func _test_chainshot_mows() -> void:
	var row: Array = []
	for i in 5:
		row.append(["pole", Vector3(0.2, 0, -8 - i * 4.0)])
	var poles := await _open(row, "cannon", &"chainshot", Vector3.ZERO)
	await _shoot(Vector3(0.2, 2.3, -8))
	await _wait(3.0)
	var down := poles.filter(func(one: Structure) -> bool: return _fallen(one) > 0.3).size()
	print("a chain shot cuts %d of 5 poles" % down)
	_check(down >= 2 and down <= 4, "a chain shot cuts two or three posts, then it falls")
	_check(_flying(LimpChain) != null, "the balls lie there with their chain")
	var fence := await _open(
		[["fence_picket", Vector3(-2.4, 0, -6)]], "cannon", &"chainshot", Vector3.ZERO
	)
	await _shoot(Vector3(0, 0.8, -6))
	await _wait(1.5)
	print("a chain shot at a fence: %.2f fallen" % _fallen(fence[0]))
	_check(_fallen(fence[0]) > 0.05, "a chain shot opens a fence as wide as the chain")


func _test_chainshot_cuts_wires() -> void:
	var poles := await _open(
		[["pole", Vector3(-6, 0, -9)], ["pole", Vector3(6, 0, -9)]],
		"cannon",
		&"chainshot",
		Vector3.ZERO
	)
	var wires := Wires.new(_site)
	_site.add_child(wires)
	var ends: Array[Dictionary] = []
	for pole in poles:
		var top := 0
		for shard in pole.center.size():
			top = shard if pole.center[shard].y > pole.center[top].y else top
		ends.append({"structure": pole, "shard": top, "point": pole.center[top]})
	wires.hang(ends[0], ends[1], 0.6)
	await _shoot(ends[0].point.lerp(ends[1].point, 0.4) + Vector3.DOWN * 0.5)
	await _wait(1.0)
	_check(not ends[0].held and ends[1].held, "a chain shot tears a wire off its nearer end")


func _test_chainshot_and_brick() -> void:
	var walls := await _open(
		[["test_brick_wall", Vector3(0, 0, -7)]], "cannon", &"chainshot", Vector3.ZERO
	)
	await _shoot(Vector3(0, 1.3, -7))
	await _wait(2.0)
	print("a chain shot at bricks: %.3f fallen" % _fallen(walls[0]))
	_check(_fallen(walls[0]) > 0.0 and _fallen(walls[0]) < 0.4, "two small balls strike a wall")
	var chain := _flying(LimpChain) as LimpChain
	_check(chain != null, "the chain falls down at the wall")
	if chain:
		var long: float = chain.get_node("Left").position.distance_to(
			chain.get_node("Right").position
		)
		_check(long < 1.6, "the chain holds the balls together, %.2f m" % long)


func _test_guided_turns() -> void:
	# The wall is between the player and what is behind it: straight on there is no way.
	var walls := await _open(
		[["test_brick_wall", Vector3(0, 0, -7)]], "disc", &"guided", Vector3.ZERO
	)
	_face(Vector3(7, 2.2, -8))
	var tool := _player.tool()
	tool.press()
	await _wait(0.1)
	var disc := _flying(GuidedDisc) as GuidedDisc
	_check(disc != null, "a blade flies on the lead")
	if disc == null:
		return
	_check(tool.waiting() > 0.9, "the ring shows the lead")
	var behind := INF
	for i in 120:
		if not is_instance_valid(disc) or not disc.is_physics_processing():
			break
		# As a player would: past the wall first, then behind it.
		_face(Vector3(6.5, 1.8, -8) if disc.position.z > -6.5 else Vector3(0, 1.8, -15))
		await _wait(0.02)
		if is_instance_valid(disc) and disc.position.x < 0.5 and disc.position.z < -7.5:
			behind = minf(behind, -disc.position.z)
	tool.release()
	print("round the corner: it passes %.1f m behind the wall" % (behind - 7.0))
	_check(behind < 20.0, "a led blade gets behind a wall")
	_check(_fallen(walls[0]) < 0.02, "the wall in front of it stays")


func _test_guided_is_let_go() -> void:
	await _open([["stump", Vector3(0, 0, 9)]], "disc", &"guided", Vector3.ZERO)
	var tool := _player.tool()
	await _shoot(Vector3(0, 6, -20), 0.3)
	_face(Vector3(20, 6, 0))
	await _wait(0.5)
	var disc := _flying(GuidedDisc) as GuidedDisc
	_check(disc != null and absf(disc.velocity.x) < 3.0, "let go, it flies straight")
	await _wait(0.6)
	_face(Vector3(0, 8, -20))
	tool.press()
	var count := 0
	for i in 60:
		await _wait(0.1)
		count = 0
		for child in _site.get_children():
			count = count + 1 if child is GuidedDisc and child.leash > 0.0 else count
		if count > 1:
			break
	_check(count < 2, "one on the lead at a time")
	tool.release()


func _test_blasting() -> void:
	var walls := await _open(
		[["test_brick_wall", Vector3(0, 0, -7)]], "disc", &"blasting", Vector3.ZERO
	)
	await _shoot(Vector3(0, 1.2, -7))
	await _wait(0.6)
	_check(_fallen(walls[0]) < 0.03, "stuck in the wall it waits")
	await _wait(1.2)
	print("a blasting disc in bricks: %.2f fallen" % _fallen(walls[0]))
	_check(_fallen(walls[0]) > 0.04, "then it goes off")
	_check(_flying(BlastingDisc) == null, "and is gone")
	await _open([["stump", Vector3(0, 0, 9)]], "disc", &"blasting", Vector3.ZERO)
	await _shoot(Vector3(0, 0.0, -8))
	await _wait(3.5)
	_check(_flying(BlastingDisc) == null and _flying(RigidBody3D) == null, "in a field, too")


func _test_twin_pulls_together() -> void:
	var things := await _open(
		[["fence_picket", Vector3(-6.4, 0, -7)], ["pole", Vector3(3.5, 0, -7)]],
		"winch",
		&"twin",
		Vector3.ZERO
	)
	var tool := _player.tool()
	await _shoot(Vector3(3.5, 1.5, -7))
	await _wait(1.0)
	_check(tool.waiting() > 0.4, "the ring waits for the second hook")
	await _shoot(Vector3(-4.0, 0.5, -7))
	await _wait(1.0)
	_check(_flying(TiedPair) != null, "the two are tied")
	_check(tool.waiting() == 0.0, "nothing is waited for any more")
	_player.stand_at(Transform3D(Basis.IDENTITY, Vector3(0, 0, 4)))
	await _wait(5.0)
	var nearest := INF
	for shard in things[0].group.size():
		if things[0].group[shard] > 0:
			nearest = minf(nearest, _where(things[0], shard).distance_to(Vector3(3.5, 1.5, -7)))
	print("two hooks: the fence came within %.1f m of the pole" % nearest)
	_check(nearest < 3.0, "the weaker one flies to the stronger one")
	_check(_fallen(things[1]) < 0.9, "the pole keeps its foot")
	tool.press()
	tool.release()
	await _wait(0.2)
	_check(_flying(TiedPair) == null and _flying(GrapplingHook) == null, "a touch lets both go")


func _test_twin_waits() -> void:
	await _open([["pole", Vector3(0, 0, -7)]], "winch", &"twin", Vector3.ZERO)
	var tool := _player.tool()
	await _shoot(Vector3(0, 1.5, -7))
	await _wait(1.0)
	await _shoot(Vector3(6, 14, -7))
	await _wait(1.5)
	_check(_flying(GrapplingHook) != null, "a miss with the second one keeps the first")
	_check(tool.waiting() > 0.4, "and it goes on waiting")
	tool.put_away()
	await _wait(0.1)
	_check(_flying(GrapplingHook) == null, "put away, the winch winds the first one up")


func _test_climb_on_a_roof() -> void:
	for one: Array in [
		["izba", Vector3(2.4, 2.2, 0), Vector3(9, 0, 0), 3.0],
		["izba", Vector3(0, 3.2, 3), Vector3(0, 0, 9), 4.5],
		["tower", Vector3(0, 14, 0), Vector3(0, 0, 14), 14.0],
		["site_frame", Vector3(0, 10, 0), Vector3(0, 0, 22), 9.0],
		["tower_crane", Vector3(14, 42.5, 0), Vector3(10, 0, 14), 34.0],
	]:
		await _open([[one[0], Vector3.ZERO]], "winch", &"climb", one[2])
		await _shoot(one[1])
		var spent := 0.0
		while spent < 9.0:
			await _wait(0.1)
			spent += 0.1
			if spent > 1.0 and _player.rope == null:
				break
		await _wait(1.0)
		print("%s: up in %.1f s, stands at %.1v" % [one[0], spent, _player.global_position])
		_check(_player.global_position.y > one[3], "the rope takes the player up a %s" % one[0])
		_check(_player.is_on_floor(), "and there are feet on something")


func _test_climb_hangs() -> void:
	await _open([["pole", Vector3(0, 0, -7)]], "winch", &"climb", Vector3.ZERO)
	await _shoot(Vector3(0, 5.5, -7))
	await _wait(4.0)
	_check(
		_player.global_position.y > 2.0, "on a pole one hangs at %.1f m" % _player.global_position.y
	)
	_player.jump()
	await _wait(0.2)
	_check(_player.rope == null and _flying(GrapplingHook) == null, "a jump lets go")
	await _wait(1.5)
	_check(_player.is_on_floor(), "and the fall is one like any other")
