extends "res://tests/works_test.gd"
## The whole brickworks: everything has room, stands untouched, breaks where it is hit.
## godot --headless --fixed-fps 60 --path . -s res://tests/test_factory.gd


func _run() -> void:
	await _open("factory", FactoryLayout.WAYS, FactoryLayout.HEAPS)
	await _throw(["brick_stack", "cable_drum", "dumpster", "forklift"])
	await _test_silo()
	await _test_stack()
	await _test_hall()
	await _close("factory")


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


func _test_hall() -> void:
	var hall := _find("kiln_hall")[0]
	for spot: Vector3 in [
		Vector3(-9, 1, 6), Vector3(9, 1, 6), Vector3(-9, 1, -6), Vector3(9, 1, -6)
	]:
		_site.explode(hall.place * spot, CHARGE, REACH, PUSH)
	await _wait(5.0)
	_report("kiln hall, four charges, %.0f%% fallen" % (_fallen(hall) * 100.0))
	_check(_fallen(hall) > 0.03, "the hall breaks")
