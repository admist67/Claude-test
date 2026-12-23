extends SceneTree
## A made-up phone whose graphics chip is slow for a while after a light view:
## godot --headless --path . -s res://tests/test_frame_keeper.gd

const REFRESH := 1000.0 / 60.0
## Work of the picture in milliseconds of a chip at full speed.
const FIELD := 4.0
const VILLAGE := 8.0
const COLLAPSE := 20.0

var _failed := 0
var _keeper: FrameKeeper
var _site: Demolition
var _speed := 1.0
var _late := 0
var _coarsest := 0
var _changes := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_site = Demolition.new()
	_keeper = FrameKeeper.new()
	_keeper.demolition = _site
	root.add_child(_keeper)
	_keeper.set_process(false)
	_test_sharp_turn()
	_test_turns_to_and_fro()
	_test_too_weak_chip()
	_test_slow_physics()
	_keeper.free()
	_site.free()
	print("frame keeper: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


## The chip runs just fast enough, speeds up within two seconds and slows down as slowly.
func _play(seconds: float, work: float, physics := 3.0) -> void:
	_late = 0
	_coarsest = 0
	_changes = 0
	var passed := 0.0
	while passed < seconds:
		var scale := FrameKeeper.SCALES[_keeper.level]
		var load := work * (0.25 + 0.75 * scale * scale)
		var needed := clampf(load / 13.0, 0.15, 1.0)
		var picture := load / _speed
		var whole := maxf(maxf(picture, physics), REFRESH)
		_speed = move_toward(_speed, needed, whole / 1000.0 * 0.3)
		_keeper.parts.whole = whole
		_keeper.parts.physics = physics
		_keeper.parts.picture = picture
		var before := _keeper.level
		_keeper._process(whole / 1000.0)
		_changes += 1 if _keeper.level != before else 0
		_coarsest = maxi(_coarsest, _keeper.level)
		_late += 1 if whole > REFRESH + 1.0 else 0
		passed += whole / 1000.0


func _afresh() -> void:
	_keeper.start_afresh()
	_speed = 1.0


func _test_sharp_turn() -> void:
	_afresh()
	_play(8.0, FIELD)
	_check(_late == 0 and _keeper.level == 0, "an empty field is drawn finely")
	_play(1.0, VILLAGE)
	_check(_late <= 8, "a sharp turn is smooth again at once, late: %d" % _late)
	_check(_coarsest > 0, "the picture helps out")
	_play(9.0, VILLAGE)
	_check(_keeper.level <= 1, "and is fine again soon, level %d" % _keeper.level)
	_play(45.0, VILLAGE)
	_check(_keeper.level == 0, "fully in the end, level %d" % _keeper.level)


func _test_turns_to_and_fro() -> void:
	_afresh()
	_play(8.0, FIELD)
	var late := 0
	for i in 5:
		_play(4.0, VILLAGE)
		late += _late
		_play(4.0, FIELD)
		late += _late
	_check(late <= 40, "turning to and fro stays smooth, late: %d" % late)


func _test_too_weak_chip() -> void:
	_afresh()
	_play(10.0, COLLAPSE)
	_check(_keeper.level > 0, "a picture that never fits stays coarser")
	_play(60.0, COLLAPSE)
	_check(_changes <= 12, "and does not flicker, changes: %d" % _changes)


func _test_slow_physics() -> void:
	_afresh()
	_play(5.0, FIELD, 40.0)
	_check(_keeper.level == 0, "the picture does not pay for the physics")
