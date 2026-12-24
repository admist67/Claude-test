extends SceneTree
## Fuel drums: a blow lights one, a blast sets off the next, a restart puts them all back.
## godot --headless --fixed-fps 60 --path . -s res://tests/test_fuel.gd

const ROW := 5
const APART := 2.4

var _failed := 0
var _site: Worksite
var _drums: Array[Structure] = []


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	_site = load("res://destruction/demolition.tscn").instantiate()
	_site.patient = true
	root.add_child(_site)
	seed(3)
	for i in ROW:
		var place := Transform3D(Basis.IDENTITY, Vector3(i * APART, 0, 0))
		_drums.append(_site.add_building("fuel_drum", place))
	var far := Transform3D(Basis.IDENTITY, Vector3(-20, 0, 0))
	_drums.append(_site.add_building("fuel_drum", far))
	_site.finish_map()
	for i in 3:
		await _test_chain()
		_site.restore()
		_strike(_drums[0], 1000.0, 1.0)
		_strike(_drums[0], 1000.0, 1.0)
		await _wait(0.5)
		_check(_site.burning() == 1, "a drum burns once more")
		_site.restore()
		_check(_site.burning() == 0 and _site.destroyed() == 0.0, "a restart puts the fires out")
		await _wait(3.0)
		_check(_site.destroyed() == 0.0, "nothing goes off after a restart")
	await _test_nudge()
	print("fuel: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _strike(drum: Structure, energy: float, push: float) -> void:
	var way := Vector3(0, 0, -1)
	var at := drum.middle - way * 0.28
	var hit := {"rid": drum.bodies[0], "position": at, "normal": -way, "shape": 0}
	_site.strike(hit, way, energy, 0.5, push)


func _gone(drum: Structure) -> bool:
	return not drum.graph.standing.has(1)


func _test_chain() -> void:
	_strike(_drums[0], 1000.0, 1.0)
	_strike(_drums[0], 1000.0, 1.0)
	_check(_site.burning() == 1, "two blows make a leak")
	await _wait(1.0)
	_check(not _gone(_drums[1]), "there is time to run away")
	await _wait(4.5)
	for i in ROW:
		_check(_gone(_drums[i]), "drum %d of the row goes off" % i)
	_check(not _gone(_drums[ROW]), "the one far away stays")
	_check(_site.burning() == 0, "nothing burns for ever")


func _test_nudge() -> void:
	_strike(_drums[0], 120.0, 0.5)
	await _wait(2.5)
	_check(_site.burning() == 0 and not _gone(_drums[1]), "a nudge does no harm")
