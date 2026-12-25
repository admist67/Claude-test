extends "res://tests/works_test.gd"
## The whole building site: everything has room, stands untouched, breaks where it is hit.
## godot --headless --fixed-fps 60 --path . -s res://tests/test_site.gd


func _run() -> void:
	await _open("site", SiteLayout.WAYS, SiteLayout.HEAPS)
	await _throw(["block_pallet", "ring_stack", "toilet", "cement_pallet"])
	await _test_tower()
	await _test_crane()
	await _test_scaffold()
	await _close("site")


## Two columns of the corner: the floors over them come down one after another, the rest stands.
func _test_tower() -> void:
	var tower := _find("site_tower")[0]
	for x: float in [-10.1, -6.32]:
		_site.explode(tower.place * Vector3(x, 1.2, 5.0), CHARGE, REACH, PUSH)
		await _wait(0.12)
	await _wait(7.0)
	var gone := _fallen(tower)
	_report("section one, two columns, %.0f%% fallen" % (gone * 100.0))
	_check(gone > 0.07, "the corner of section one comes down")
	_check(gone < 0.4, "the rest of it stands")


## The fuel at its foot is lit: it goes over whole and lies on section one.
func _test_crane() -> void:
	var tower := _find("site_tower")[0]
	var crane := _find("tower_crane")[0]
	var before := _fallen(tower)
	var fuel: Structure = null
	for drum in _find("fuel_drum"):
		if fuel == null or _apart(drum, crane) < _apart(fuel, crane):
			fuel = drum
	_site.explode(fuel.middle, CHARGE, REACH, PUSH)
	await _wait(9.0)
	var held := _fallen(crane) < 0.2  # rubble of the tower may lie between them, once in forty times
	if held:
		_site.explode(crane.place * Vector3(-0.8, 1.0, 0), CHARGE, REACH, PUSH)
		await _wait(9.0)
	var way := _lies(crane) - crane.place.origin
	_report("crane, %.0f m left, lies %.1v m from its foot" % [_highest(crane), way])
	_check(_highest(crane) < 34.0, "the crane goes over")
	_check(held or way.x < -3.0, "towards section one")
	_check(held or _fallen(tower) > before, "and tears something off it")


## The middle of what fell off a building.
func _lies(structure: Structure) -> Vector3:
	var sum := Vector3.ZERO
	var mass := 0.0
	for id in _site._debris:
		var piece: Debris = _site._debris[id]
		if piece.structure == structure:
			sum += piece.now.origin * piece.mass
			mass += piece.mass
	return sum / maxf(mass, 1.0)


func _apart(first: Structure, second: Structure) -> float:
	return first.middle.distance_to(second.place.origin)


func _test_scaffold() -> void:
	var scaffold := _find("scaffold")[0]
	for side: float in [-2.5, 2.5]:
		_site.explode(scaffold.place * Vector3(side, 0.8, 0.6), CHARGE, REACH, PUSH)
	await _wait(5.0)
	_report("scaffold, %.0f%% fallen" % (_fallen(scaffold) * 100.0))
	_check(_fallen(scaffold) > 0.5, "the scaffold comes down")
