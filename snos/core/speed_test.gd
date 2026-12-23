class_name SpeedTest
extends Control
## Finds out what the phone spends its time on: brings the biggest house down, then turns sharply
## from an empty field to the village, with the quick help of FrameKeeper and without it, and shows
## how long every part of a frame took. Also remembers the heaviest frame since the last test.

signal finished

const WATCH := 8.0
const SETTLE := 1.0
const MARGIN := 9.0
const EYES := 1.6
const CHARGE := 60000.0
## So many moving pieces are a collapse; hitches without one are none of the game's.
const COLLAPSE := 30
## From the corner of the village: out into the field, then in.
const CORNER := Vector3(-33, 0.05, -95)
const FIELD := Vector3(-1, 0, -1)
const VILLAGE := Vector3(0.45, 0, 0.9)
const REST := 3.5
const TURN := 0.3
const AFTER := 3.0
const MOMENT := 500.0
const LATE := 25.0
const JERK := 50.0

var game: Game
var busy := false

var _keeper: FrameKeeper
var _frames: Array[PackedFloat32Array] = []
var _most_moving := 0
var _worst := PackedFloat32Array()
var _worst_moving := 0
var _jerks := 0

@onready var _text: Label = $Panel/Rows/Text
@onready var _close: Button = $Panel/Rows/Close


func _ready() -> void:
	visible = false
	_close.pressed.connect(func() -> void: visible = false)


func start(new_game: Game, keeper: FrameKeeper) -> void:
	game = new_game
	_keeper = keeper
	keeper.parts.measured.connect(_note)


func run() -> void:
	if busy:
		return
	busy = true
	visible = true
	_close.visible = false
	var before := Transform3D(game.player.eyes().basis, game.player.global_position)
	var lines := PackedStringArray(["В среднем (в худшем кадре), мс"])
	lines.append(await _watch("как в игре"))
	game.restore()
	_keeper.start_afresh()
	lines.append(await _turn("поворот с помощью"))
	_keeper.start_afresh()
	_keeper.process_mode = Node.PROCESS_MODE_DISABLED
	lines.append(await _turn("поворот без неё"))
	_keeper.process_mode = Node.PROCESS_MODE_INHERIT
	game.player.stand_at(before)
	lines.append(_heaviest())
	_text.text = "\n\n".join(lines)
	_worst.clear()
	_jerks = 0
	_close.visible = true
	busy = false
	finished.emit()
	await _close.pressed


func _note() -> void:
	if not game.ready_to_play:
		return
	var parts := _keeper.parts
	var frame := PackedFloat32Array(
		[parts.whole, parts.physics, parts.scripts, parts.drawing, parts.picture]
	)
	var moving := game.demolition.moving_count()
	if busy:
		_frames.append(frame)
		_most_moving = maxi(_most_moving, moving)
	elif moving >= COLLAPSE and not visible:
		_jerks += 1 if parts.whole > JERK else 0
		if _worst.is_empty() or parts.whole > _worst[0]:
			_worst = frame
			_worst_moving = moving


## One collapse from the same spot; the dice fall the same way each time.
func _watch(title: String) -> String:
	_text.text = "Замер: %s…\nНичего не нажимай" % title
	game.restore()
	seed(4)
	var house := _biggest()
	var middle := house.box.get_center()
	await get_tree().physics_frame
	game.player.stand_at(_best_view(house.box))
	await get_tree().create_timer(SETTLE, true, false, true).timeout
	for i in 4:
		var corner := Vector3(sin(i * PI * 0.5 + PI * 0.25), 0, cos(i * PI * 0.5 + PI * 0.25))
		var at := middle + corner * house.box.size * 0.36
		at.y = 0.9
		await get_tree().physics_frame
		game.demolition.explode(at, CHARGE, 3.4, 9.0)
	_frames.clear()
	_most_moving = 0
	await get_tree().create_timer(WATCH, true, false, true).timeout
	return _sum_up(title)


## What the player feels on a sharp turn: the worst half a second right after it.
func _turn(title: String) -> String:
	_text.text = "Замер: %s…\nНичего не нажимай" % title
	var from := Basis.looking_at(FIELD)
	var to := Basis.looking_at(VILLAGE)
	game.player.stand_at(Transform3D(from, CORNER))
	await get_tree().create_timer(REST, true, false, true).timeout
	_frames.clear()
	var way := wrapf(to.get_euler().y - from.get_euler().y, -PI, PI)
	var turned := 0.0
	while turned < 1.0:
		var step := minf(get_process_delta_time() / TURN, 1.0 - turned)
		game.player.turn(way * step)
		turned += step
		await get_tree().process_frame
	await get_tree().create_timer(AFTER, true, false, true).timeout
	return _sum_up_turn(title)


func _sum_up_turn(title: String) -> String:
	var half_seconds: Array[float] = []
	var chip: Array[float] = []
	var passed := 0.0
	var count := 0
	var picture := 0.0
	var worst := 0.0
	for frame in _frames:
		passed += frame[0]
		count += 1
		picture += frame[4]
		worst = maxf(worst, frame[0])
		if passed >= MOMENT:
			half_seconds.append(count * 1000.0 / passed)
			chip.append(picture / count)
			passed = 0.0
			count = 0
			picture = 0.0
	return (
		"%s: худший кадр %.0f мс\nFPS по полсекунды: %s\nвидеочип, мс: %s"
		% [title.to_upper(), worst, _row(half_seconds), _row(chip)]
	)


func _row(numbers: Array[float]) -> String:
	return " · ".join(numbers.map(func(number: float) -> String: return "%.0f" % number))


func _biggest() -> Structure:
	var biggest := game.demolition.structures[0]
	for structure in game.demolition.structures:
		if structure.total_mass > biggest.total_mass:
			biggest = structure
	return biggest


## The side of the house from which the least stands in the way.
func _best_view(box: AABB) -> Transform3D:
	var middle := box.get_center()
	var space := game.player.get_world_3d().direct_space_state
	var best := Transform3D.IDENTITY
	var widest := -1.0
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI * 0.5)
		var away := absf(turn.z.dot(box.size)) * 0.5 + MARGIN
		var spot := Vector3(middle.x, 0.1, middle.z) + turn.z * away
		var free := INF
		for side: float in [-0.3, -0.15, 0.0, 0.15, 0.3]:
			var from := spot + Vector3.UP * EYES
			var to := from - turn.z * (MARGIN - 1.0) + turn.x * side * absf(turn.x.dot(box.size))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
			free = minf(free, from.distance_to(hit.position) if hit else MARGIN)
		if free > widest:
			widest = free
			best = Transform3D(turn, spot)
	return best


func _sum_up(title: String) -> String:
	var sum := PackedFloat32Array([0, 0, 0, 0, 0])
	var most := sum.duplicate()
	var late := 0
	var slowest := INF
	var second := 0.0
	var in_second := 0
	for frame in _frames:
		for i in 5:
			sum[i] += frame[i]
			most[i] = maxf(most[i], frame[i])
		late += 1 if frame[0] > LATE else 0
		second += frame[0]
		in_second += 1
		if second >= 1000.0:
			slowest = minf(slowest, in_second * 1000.0 / second)
			second = 0.0
			in_second = 0
	var count := maxi(_frames.size(), 1)
	var parts := []
	for i in range(1, 5):
		parts.append_array([sum[i] / count, most[i]])
	return (
		(
			"%s: FPS %.0f, худшая секунда %.0f, двигалось %d\n"
			% [
				title.to_upper(),
				count * 1000.0 / maxf(sum[0], 1.0),
				minf(slowest, 999.0),
				_most_moving
			]
		)
		+ (
			"картинка %.0f %%, опоздали %d из %d, худший кадр %.0f\n"
			% [get_viewport().scaling_3d_scale * 100.0, late, count, most[0]]
		)
		+ (
			"физика %.1f (%.0f) · скрипты %.1f (%.0f)\nотрисовка %.1f (%.0f) · видеочип %.1f (%.0f)"
			% parts
		)
	)


func _heaviest() -> String:
	if _worst.is_empty():
		return "До замера обвалов в игре не было"
	return (
		(
			"ДО ЗАМЕРА В ИГРЕ: рывков %d, худший кадр %.0f, двигалось %d\n"
			% [_jerks, _worst[0], _worst_moving]
		)
		+ "физика %.0f · скрипты %.0f · отрисовка %.0f · видеочип %.0f" % Array(_worst).slice(1)
	)
