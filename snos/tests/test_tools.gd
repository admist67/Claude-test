extends SceneTree
## What the machines do to single things: godot --headless --fixed-fps 60 --path . -s res://tests/test_tools.gd

var _failed := 0
var _ground: StaticBody3D
var _site: Worksite


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_ground = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	_ground.add_child(shape)
	root.add_child(_ground)
	await _test_as_made()
	await _test_saw_fells_a_tree()
	await _test_every_tree_falls()
	await _test_saw_and_stone()
	await _test_saw_cuts_what_lies()
	await _test_breaker()
	await _test_winch_opens_a_wall()
	await _test_winch_pulls_over()
	await _test_winch_lets_go()
	print("tools: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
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


## Saws at one spot until something comes off. Returns the seconds it took, or -1.
func _saw(from: Vector3, to: Vector3, across: Vector3, longest: float) -> float:
	for i in int(longest * 20.0):
		await _wait(0.05)
		var hit := _aim(from, to)
		if hit and hit.collider == null:
			_site.saw(hit, across, 1050.0 * 0.05)
		if _site.debris_count() > 0:
			return i * 0.05
	return -1.0


## Out of the box a tool shows nothing of its modifications.
func _test_as_made() -> void:
	await _open("stump")
	var player: Player = load("res://player/player.tscn").instantiate()
	root.add_child(player)
	var scenes: Array[PackedScene] = []
	for path in ToolCards.scenes(ToolCards.ids()):
		scenes.append(load(path))
	player.equip(_site, scenes)
	for tool in player.tools:
		var extras := tool.get_node(^"Model/Mods").get_children()
		_check(extras.size() == 2, "%s has parts for two modifications" % tool.title)
		for part: Node3D in extras:
			_check(not part.visible, "%s does not wear its %s" % [tool.title, part.name])
		for whose in tool.hides:
			for part in tool.hides[whose]:
				var own: Node3D = tool.get_node(^"Model").get_node(part)
				_check(own.visible, "%s has its own %s" % [tool.title, part])
	player.queue_free()


func _test_saw_fells_a_tree() -> void:
	var tree: Structure = await _open("birch")
	var spent: float = await _saw(Vector3(0, 1.6, 1.2), Vector3(0, 0.8, 0), Vector3.UP, 6.0)
	print("a birch is felled in %.1f s" % spent)
	_check(spent > 0.2 and spent < 3.0, "a birch is sawn through in a second or two")
	_check(_site.debris_count() == 1, "the tree comes off in one piece")
	_check(tree.graph.standing[0] == 1, "the stump stays")
	var trunk := tree.group[4]
	_check(trunk > 0 and trunk == tree.group[2], "the crown falls together with the trunk")
	await _wait(4.0)
	var frame: Transform3D = _site.ride_transform({"structure": tree, "shard": 4})
	var top := frame * tree.center[4]
	_check(top.y < 1.5, "the tree lies on the ground, its middle is at %.1f m" % top.y)
	_check(top.z < 0.0, "it falls away from the one who saws")


func _test_every_tree_falls() -> void:
	for kind: String in ["linden", "poplar", "pole"]:
		var tree: Structure = await _open(kind)
		# The pole is tied to a concrete post up to this height.
		var height := 1.7 if kind == "pole" else 0.9
		var from := Vector3(-1.2, 1.6, -0.5)
		var spent: float = await _saw(from, Vector3(0, height, 0), Vector3.UP, 8.0)
		_check(spent > 0.2, "a %s can be sawn" % kind)
		await _wait(4.0)
		var top := 0
		var high := tree.box.end.y
		for shard in tree.center.size():
			if tree.center[shard].y > tree.center[top].y and tree.group[shard] > 0:
				top = shard
		var at: Vector3 = (
			(_site.ride_transform({"structure": tree, "shard": top}) as Transform3D)
			* tree.center[top]
		)
		print("a %s is felled in %.1f s, its top lies at %.1v" % [kind, spent, at])
		# Lying in pieces it may still stick a branch up.
		_check(at.y < high * 0.4, "a %s does not stay on its stump" % kind)
		_check(at.dot(from * Vector3(1, 0, 1)) < 0.0, "a %s falls away" % kind)


func _test_saw_and_stone() -> void:
	await _open("test_brick_wall")
	var spent: float = await _saw(Vector3(0, 1.6, 1.4), Vector3(0, 1.2, 0), Vector3.RIGHT, 0.3)
	_check(spent < 0.0, "a wall does not fall at the first touch")
	var hit := _aim(Vector3(0, 1.6, 1.4), Vector3(0, 1.2, 0))
	_check(_site.material_at(hit).chip == &"crumb", "the saw knows brick from wood")
	hit = _aim(Vector3(0, 1.6, 3), Vector3(0.5, 0, 2.5))
	_check(_site.material_at(hit) == null, "the ground is nothing to break")
	await _open("test_log_wall")
	hit = _aim(Vector3(0, 1.6, 1.4), Vector3(0, 1.2, 0))
	_check(absf(_site.grain_at(hit).x) > 0.9, "the logs of the wall run along it")


func _test_saw_cuts_what_lies() -> void:
	var tree: Structure = await _open("poplar")
	await _saw(Vector3(0, 1.6, 1.2), Vector3(0, 0.8, 0), Vector3.UP, 6.0)
	await _wait(5.0)
	var before := _site.debris_count()
	var rider := {"structure": tree, "shard": 2}
	var middle: Vector3 = (_site.ride_transform(rider) as Transform3D) * tree.center[2]
	var along: Vector3 = (_site.ride_transform(rider) as Transform3D).basis * Vector3.UP
	for i in 100:
		await _wait(0.05)
		var hit := _aim(middle + Vector3(0, 1.4, 0), middle)
		if hit and hit.collider == null:
			_site.saw(hit, along, 1050.0 * 0.05)
	_check(_site.debris_count() > before, "a trunk that lies is sawn into pieces")


func _test_breaker() -> void:
	for wall: String in ["test_brick_wall", "test_concrete"]:
		await _open(wall)
		var concrete := wall == "test_concrete"
		var from := Vector3(-1.5, 1.2, 3.0) if concrete else Vector3(0, 1.6, 1.4)
		var to := Vector3(-1.5, 1.2, 0.0) if concrete else Vector3(0, 1.3, 0)
		_check(not _aim(from, to).is_empty(), wall + " is where it should be")
		var blows := 0
		while _site.destroyed() == 0.0 and blows < 60:
			await _wait(1.0 / 13.0)
			blows += 1
			var hit := _aim(from, to)
			if hit and hit.collider == null:
				_site.strike(hit, hit.way, 660.0 if concrete else 330.0, 0.3, 1.3, true)
		print("%s: the first piece after %d blows of the breaker" % [wall, blows])
		_check(blows < 40, "the breaker opens %s within three seconds" % wall)


## Pulls for so long, or until the piece is at hand, as the winch does.
func _haul(rider: Dictionary, to: Vector3, seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame
		if _site.haul(rider, to, 4200.0, 1.0 / 60.0) == Worksite.SLACK:
			return
		var frame: Variant = _site.ride_transform(rider)
		if frame != null and ((frame as Transform3D) * rider.point).distance_to(to) < 2.3:
			return


func _test_winch_opens_a_wall() -> void:
	var wall: Structure = await _open("test_brick_wall")
	var hand := Vector3(0, 1.4, 8)
	var hit := _aim(hand, Vector3(0, 1.3, 0))
	var rider := _site.ride(hit)
	_check(wall.group[rider.shard] == 0, "the hook bites into the wall")
	await _haul(rider, hand, 0.2)
	_check(_site.debris_count() == 0, "the wall holds at first")
	await _haul(rider, hand, 3.0)
	_check(_site.debris_count() > 0, "the winch tears a piece out of the wall")
	var frame: Variant = _site.ride_transform(rider)
	if frame != null:
		var at: Vector3 = (frame as Transform3D) * rider.point
		print("the piece came to %.1f m from the hand" % at.distance_to(hand))
		_check(at.distance_to(hand) < 5.0, "and pulls it closer")


func _test_winch_pulls_over() -> void:
	var tree: Structure = await _open("birch")
	var hand := Vector3(0, 1.4, 9)
	var rider := {"structure": tree, "shard": 4, "point": tree.center[4]}
	await _haul(rider, hand, 2.5)
	_check(tree.graph.standing[0] == 0, "a tree comes out with its roots")
	await _wait(2.0)
	var frame: Variant = _site.ride_transform(rider)
	_check(frame != null, "the hooked piece is still there")
	if frame != null:
		var top: Vector3 = (frame as Transform3D) * tree.center[4]
		_check(top.y < 2.0 and top.z > 1.0, "it falls towards the winch, lies at %.1v" % top)
	var barrel: Structure = await _open("barrel")
	rider = barrel.ride_nearest(Vector3(0, 0.6, 1))
	await _haul(rider, hand, 1.5)
	var place: Transform3D = _site.ride_transform(rider)
	_check(place.origin.distance_to(Vector3.ZERO) > 2.0, "a barrel rolls up to the winch")


func _test_winch_lets_go() -> void:
	var wall: Structure = await _open("test_brick_wall")
	var hand := Vector3(0, 1.4, 8)
	var rider := _site.ride(_aim(hand, Vector3(0, 1.3, 0)))
	await _haul(rider, hand, 0.3)
	_site.explode(rider.point, 60000.0, 2.6, 9.0)
	await _haul(rider, hand, 1.0)
	_site.restore()
	await _wait(0.2)
	_check(_site.debris_count() == 0 and wall.group[rider.shard] == 0, "the wall is whole again")
	_check(_site.haul(rider, hand, 0.0, 0.016) >= 0.0, "an old hook does no harm")
