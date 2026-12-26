extends SceneTree
## Modifications of what blows up: charges, rockets, bombs and barrels, used by a player:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_mods_b.gd

const TOOLS := {
	&"charge": preload("res://tools_player/charge/charge.tscn"),
	&"rocket": preload("res://tools_player/rocket/rocket.tscn"),
	&"beacon": preload("res://tools_player/beacon/beacon.tscn"),
	&"barrel": preload("res://tools_player/barrel/barrel.tscn"),
}

var _failed := 0
var _site: Worksite
var _player: Player
## Where and when something blew up since the building was opened, seconds and metres.
var _blasts: Array[Vector3] = []
var _times: Array[float] = []


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	await _test_sticky()
	await _test_shaped()
	await _test_charge_on_a_keg()
	await _test_salvo()
	await _test_tandem()
	await _test_row()
	await _test_iron()
	await _test_rolling()
	await _test_gravel()
	print("mods_b: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


## Buildings, and a player with this tool in hand who looks at `at`.
func _open(
	names: Dictionary[Vector3, String],
	tool: StringName,
	mod: StringName,
	from: Vector3,
	at: Vector3
) -> Array[Structure]:
	if _site:
		_player.queue_free()
		_site.queue_free()
		await process_frame
	seed(3)
	_site = load("res://destruction/demolition.tscn").instantiate()
	_site.patient = true
	root.add_child(_site)
	var list: Array[Structure] = []
	for place in names:
		list.append(_site.add_building(names[place], Transform3D(Basis.IDENTITY, place)))
	_site.finish_map()
	_blasts.clear()
	_times.clear()
	_site.blasted.connect(
		func(point: Vector3, _radius: float) -> void:
			_blasts.append(point)
			_times.append(_site.clock())
	)
	_player = load("res://player/player.tscn").instantiate()
	root.add_child(_player)
	var scenes: Array[PackedScene] = [TOOLS[tool]]
	_player.equip(_site, scenes)
	_player.tool().fit(mod)
	_look(from, at)
	await _wait(0.4)
	return list


func _look(from: Vector3, at: Vector3) -> void:
	var way := (at - from - Vector3.UP * Player.EYES).normalized()
	_player.stand_at(Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), from))
	_player._pitch = asin(way.y)


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _use() -> void:
	_player.tool().press()
	await _wait(0.05)
	_player.tool().release()


func _fallen(structure: Structure) -> float:
	var gone := 0
	for owner in structure.group:
		gone += int(owner != 0)
	return float(gone) / structure.group.size()


## Pieces of one stuff that are gone, and how many there were.
func _lost(structure: Structure, title: String) -> Vector2i:
	var found := Vector2i.ZERO
	for shard in structure.group.size():
		if structure.material_of(shard).title == title:
			found += Vector2i(int(structure.group[shard] != 0), 1)
	return found


func _test_sticky() -> void:
	var house: Structure = (await _open(
		{Vector3.ZERO: "test_house"},
		&"charge",
		&"sticky",
		Vector3(0, 0, 15),
		Vector3(0.9, 2.2, 2.1)
	))[0]
	await _use()
	await _wait(2.0)
	var charges: Array[Charge] = _player.tool()._placed
	_check(charges.size() == 1, "a sticky charge is thrown where a plain one is only put")
	if charges.is_empty():
		return
	print("sticky: sits at %.1v, foot to %.1v" % [charges[0].global_position, charges[0].basis.y])
	_check(
		charges[0].global_position.distance_to(Vector3(0.9, 2.2, 2.1)) < 0.5,
		"it hits what the player looks at"
	)
	_check(charges[0].basis.y.z > 0.9, "and sits with its foot on the wall")
	_look(Vector3(0, 0, 4.6), Vector3(-0.8, 1.2, 3))
	await _wait(0.4)
	await _use()
	await _wait(0.3)
	_check(charges.size() == 2, "near a wall it is put by hand")
	(_player.tool() as Node).call(&"detonate")
	await _wait(1.5)
	_check(_blasts.size() == 2 and _fallen(house) > 0.02, "the remote sets off both")


## How many walls stand in the way of a straight look.
func _walls(from: Vector3, to: Vector3) -> int:
	var met := 0
	var last := Vector3.INF
	var passed: Array[RID] = []
	for i in 24:
		var query := PhysicsRayQueryParameters3D.create(from, to, Structure.LAYER, passed)
		var hit := root.world_3d.direct_space_state.intersect_ray(query)
		if hit.is_empty():
			break
		met += int(last.distance_to(hit.position) > 0.7)
		last = hit.position
		passed.append(hit.rid)
	return met


func _test_shaped() -> void:
	var fallen := {}
	for mod: StringName in [&"", &"shaped"]:
		var from := Vector3(0.4, 0, 6.5)
		var house: Structure = (await _open(
			{Vector3.ZERO: "izba"}, &"charge", mod, from, Vector3(0.4, 1.5, 4)
		))[0]
		var eyes := Vector3(0.4, 1.48, 6.5)
		var before := _walls(eyes, eyes + Vector3.FORWARD * 12.0)
		await _use()
		await _wait(0.4)
		_player.tool().call(&"detonate")
		await _wait(2.5)
		fallen[mod] = _fallen(house)
		var after := _walls(eyes, eyes + Vector3.FORWARD * 12.0)
		print("charge '%s': %d walls of %d, fallen %.3f" % [mod, after, before, fallen[mod]])
		if mod:
			_check(before >= 3 and after == 0, "the stream goes through every wall of a house")
			_check(_blasts.is_empty(), "and is no blast")
	_check(fallen[&"shaped"] < fallen[&""] * 0.5, "beside its way little falls")


## What a charge sat on is gone: it stays there, or falls, but never goes elsewhere.
func _test_charge_on_a_keg() -> void:
	for kind: String in ["plain", "sticky", "shaped"]:
		await _open(
			{Vector3(0, 0, -9): "stump"}, &"charge", &"", Vector3(0, 0, 5), Vector3(0, 1, 0)
		)
		var keg := RigidBody3D.new()
		keg.freeze = true
		_site.add_child(keg)
		keg.global_position = Vector3(8, 0.5, 8)
		var charge: Node3D = load("res://tools_player/charge/%s.tscn" % kind).instantiate()
		_site.add_child(charge)
		charge.demolition = _site
		var top := Vector3(8, 1, 8)
		var hit := {"collider": keg, "rid": keg.get_rid(), "position": top, "normal": Vector3.UP}
		charge._sit(hit, Vector3.FORWARD)
		await _wait(0.2)
		keg.free()
		await _wait(0.8)
		var aside := (charge.global_position - top) * Vector3(1, 0, 1)
		_check(aside.length() < 0.5, "%s stays where the keg was, %.1v" % [kind, aside])


func _test_salvo() -> void:
	var house: Structure = (await _open(
		{Vector3.ZERO: "two_storey"}, &"rocket", &"salvo", Vector3(0, 0, 30), Vector3(0, 2.6, 4)
	))[0]
	await _use()
	await _wait(3.5)
	print("salvo: %s at %s, fallen %.3f" % [_blasts, _times, _fallen(house)])
	_check(_blasts.size() == 4, "a salvo is four blasts")
	if _blasts.size() < 4:
		return
	var places := _blasts.map(func(at: Vector3) -> float: return at.x)
	places.sort()
	_check(places[3] - places[0] > 5.0, "they spread over the whole front")
	_check(_times[3] - _times[0] > 0.2, "one after the other")
	_check(_fallen(house) > 0.02 and _fallen(house) < 0.35, "the house keeps standing with holes")
	_player.tool().fit(&"")
	await _wait(2.5)
	await _use()
	_player.tool().fit(&"salvo")
	_player.tool().fit(&"")
	_check(_player.tool().waiting() > 0.5, "changing the tubes does not load them")
	await _wait(1.0)


func _test_tandem() -> void:
	for house: String in ["izba", "two_storey"]:
		# The second one it enters through the door.
		var building: Structure = (await _open(
			{Vector3.ZERO: house}, &"rocket", &"tandem", Vector3(0.4, 0, 14), Vector3(0.4, 1.5, 4)
		))[0]
		await _use()
		await _wait(2.5)
		print("tandem in %s: %s, fallen %.3f" % [house, _blasts, _fallen(building)])
		_check(_blasts.size() == 1, "one rocket is one blast")
		if _blasts:
			var inside := building.box.grow(-1.0).has_point(_blasts[0])
			_check(inside, "it blows up inside the %s" % house)
		_check(_fallen(building) > 0.01, "and pushes its walls out")
	await _open({}, &"rocket", &"tandem", Vector3.ZERO, Vector3(0, 0, -6))
	await _use()
	await _wait(1.0)
	_check(_blasts.size() == 1, "in the ground it blows up, too")


func _test_row() -> void:
	await _open({}, &"beacon", &"row", Vector3.ZERO, Vector3(0, 3.0, -9))
	await _use()
	await _wait(6.5)
	print("row: %s at %s" % [_blasts, _times])
	_check(_blasts.size() == 3, "a row is three bombs")
	for i in range(1, _blasts.size()):
		var step := _blasts[i - 1] - _blasts[i]
		_check(
			step.z > 6.0 and step.z < 9.0 and absf(step.x) < 1.0, "each goes on as it was thrown"
		)
		_check(_times[i] - _times[i - 1] > 0.2, "and falls a moment later")


func _test_iron() -> void:
	var house: Structure = (await _open(
		{Vector3.ZERO: "two_storey"}, &"beacon", &"iron", Vector3(0, 0, 16), Vector3(0, 9, 0)
	))[0]
	for x: float in [3.0, 1.0, -1.0]:
		var flare: Flare = _player.tool().FLARES[&"iron"].instantiate()
		flare.throw(_site, Vector3(x, house.box.end.y, -1.5), Vector3.ZERO)
		await _wait(6.5)
	var irons := get_nodes_in_group(Iron.LYING)
	var low := irons.all(func(one: Node3D) -> bool: return one.global_position.y < 1.6)
	print("iron: %d lie, fallen %.3f" % [irons.size(), _fallen(house)])
	_check(_blasts.is_empty(), "iron does not blow up")
	_check(irons.size() == Iron.MOST, "only the last of them stay")
	_check(low, "they went through the roof and both floors")
	_player.tool().clear()
	await _wait(0.1)
	_check(get_nodes_in_group(Iron.LYING).is_empty(), "and are taken back")


func _test_rolling() -> void:
	var things := await _open(
		{Vector3(0, 0, -6): "fence_picket", Vector3(1.3, 0, -12): "test_brick_wall"},
		&"barrel",
		&"rolling",
		Vector3(1.3, 0, 0),
		Vector3(1.3, 1, -12)
	)
	await _use()
	await _wait(3.5)
	print("rolling: %s, fence %.2f" % [_blasts, _fallen(things[0])])
	_check(_fallen(things[0]) > 0.02 and _fallen(things[0]) < 0.6, "it goes through a fence")
	_check(_blasts.size() == 1 and _blasts[0].z < -11.0, "and blows up at the wall")
	var keg: RollingKeg = load("res://tools_player/barrel/rolling_keg.tscn").instantiate()
	keg.roll(_site, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.3, 6)), Vector3.BACK)
	keg.linear_velocity = Vector3.ZERO
	keg.angular_velocity = Vector3.ZERO
	await _wait(1.0)
	_check(_blasts.size() == 1, "where it stops it still burns")
	await _wait(1.5)
	_check(_blasts.size() == 2, "and then blows up")


func _test_gravel() -> void:
	# Stones fly evenly to all sides, but each barrel stands a little differently.
	var house := 0.0
	var greenhouse := 0.0
	var fence := 0.0
	for turn in 4:
		var mod := &"gravel" if turn else &""
		var things := await _open(
			{
				Vector3.ZERO: "test_house",
				Vector3(-3, 0, 13): "fence_picket",
				Vector3(-6, 0, 9): "test_brick_wall",
				Vector3(5, 0, 11): "greenhouse"
			},
			&"barrel",
			mod,
			Vector3(0, 0, 9),
			Vector3(0, 0, 7.4)
		)
		seed(turn)
		await _use()
		await _wait(0.4)
		_player.tool().call(&"detonate")
		await _wait(3.0)
		var glass := _lost(things[0], "Стекло")
		print("barrel '%s': fallen %s, panes %s" % [mod, things.map(_fallen), glass])
		_check(_blasts.size() == 1, "one barrel is one blast")
		if mod.is_empty():
			_check(glass.x == 0 and _fallen(things[1]) == 0.0, "a plain one does not reach so far")
			continue
		house += _fallen(things[0])
		fence += _fallen(things[1])
		greenhouse += _fallen(things[3])
		_check(_fallen(things[2]) == 0.0, "but no brick wall")
	_check(house > 0.01 and greenhouse > 0.0, "stones break light things far away")
	_check(fence > 0.0, "and boards of a fence")
