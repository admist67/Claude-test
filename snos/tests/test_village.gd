extends SceneTree
## The whole village: stands untouched, breaks where it is hit and nowhere else.
## godot --headless --fixed-fps 60 --path . -s res://tests/test_village.gd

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
	_scene = load("res://scenes/village.tscn").instantiate()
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
			"village: %d buildings, %d shards, built in %d ms"
			% [_site.structures.size(), shards, Time.get_ticks_msec() - from]
		)
	)
	await _test_stands()
	await _test_loose_things()
	await _test_tower()
	await _test_houses()
	_test_restore()
	await _test_hammer_on_everything()
	print("village: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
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


func _test_stands() -> void:
	for structure in _site.structures:
		structure.needs_solve = true
	await _wait(6.0)
	_report("untouched")
	_check(_site.destroyed() == 0.0, "nothing falls by itself")
	for structure in _site.structures:
		_check(structure.failing.is_empty(), "nothing is overloaded")


func _test_loose_things() -> void:
	var barrel := _find("barrel")[0]
	var way := Vector3(1, 0, 0)
	var at := barrel.middle - way * 0.28
	var hit := {"rid": barrel.bodies[0], "position": at, "normal": -way, "shape": 0}
	_site.strike(hit, way, 900.0, 0.5, 4.0)
	await _wait(1.5)
	_check(_fallen(barrel) == 1.0, "a blow knocks the barrel off its place")
	for kind: String in ["tractor", "haystack", "woodpile", "beehive"]:
		var thing := _find(kind)[0]
		_site.explode(thing.middle + Vector3(1.4, -0.3, 0), 30000.0, 3.4, 10.0)
		await _wait(1.0)
		_check(_fallen(thing) > 0.9, "a blast throws the %s" % kind)
	_report("loose things")


func _test_tower() -> void:
	var tower := _find("tower")[0]
	var top := tower.box.end.y
	for side in 3:  # on the side of the road, close to the foot
		var angle := -PI * 0.5 + (side - 1) * 0.9
		var foot := tower.middle * Vector3(1, 0, 1) + Vector3(sin(angle), 0, cos(angle)) * 1.0
		_site.explode(foot + Vector3.UP * 1.2, 90000.0, 3.0, 9.0)
	await _wait(6.0)
	_report("tower")
	_check(_fallen(tower) > 0.6, "the tower comes down (%.2f)" % _fallen(tower))
	for id in _site._debris:
		var piece: Debris = _site._debris[id]
		if piece.structure == tower:
			_check(
				piece.now.origin.y < top * 0.35 or piece.volume < 0.02,
				"the tower lies on the ground, not at %.1v" % piece.now.origin
			)


func _test_houses() -> void:
	for kind: String in ["izba", "cottage", "two_storey", "barn"]:
		var house := _find(kind)[0]
		for i in 4:
			var angle := i * PI * 0.5 + PI * 0.25
			var reach := house.box.size * 0.36
			var spot := house.box.get_center() + Vector3(sin(angle), 0, cos(angle)) * reach
			spot.y = 0.9
			_site.explode(spot, 60000.0, 3.4, 9.0)
		await _wait(5.0)
		_report("%s, four charges, %.0f%% fallen" % [kind, _fallen(house) * 100.0])
		_check(_fallen(house) > 0.25, "%s breaks" % kind)
	var ghosts := 0
	for structure in _site.structures:
		var plan := structure.blueprint
		for shard in structure.group.size():
			if structure.group[shard] != 0 and structure.element_whole[plan.element[shard]]:
				ghosts += 1
	_check(ghosts == 0, "nothing that fell is still drawn at its place (%d)" % ghosts)


## Whatever a man can reach with a hammer gives way, even where it stands in the ground.
func _test_hammer_on_everything() -> void:
	var tried: Dictionary[Blueprint, bool] = {}
	for structure in _site.structures:
		if tried.has(structure.blueprint) or structure.total_mass > 20000.0:
			continue
		tried[structure.blueprint] = true
		var toughest := 0
		for shard in structure.group.size():
			if (
				structure.root_toughness(shard) * structure.graph.root_health[shard]
				> (structure.root_toughness(toughest) * structure.graph.root_health[toughest])
			):
				toughest = shard
		var hit := {"rid": structure.bodies[toughest], "normal": Vector3.BACK, "shape": 0}
		hit.position = structure.center[toughest]
		var blows := 0
		while structure.group[toughest] == 0 and blows < 12:
			_site.strike(hit, Vector3.FORWARD, 1000.0, 0.42, 3.4)
			blows += 1
			await _wait(0.1)
		_check(structure.group[toughest] != 0, "%s gives way" % structure.blueprint.name)


func _test_restore() -> void:
	_scene.restore()
	_check(_site.destroyed() == 0.0 and _site.debris_count() == 0, "restore brings all back")
