class_name PowderTrail
extends Node3D
## Powder on the ground: points a hand's breadth apart and the lines between them. Fire runs along
## the lines from point to point, both ways at a crossing, and tells what it has reached.

## The fire is at a point.
signal reached(at: Vector3)

const STEP := 0.2
const MOST := 640
const WIDE := 0.17
const LIFT := 0.014
const STEEP := 0.45
## Metres a second, and the longest a line may take: a long one burns faster.
const RUNS := 5.0
const LONGEST := 8.0
## An older line this near is crossed, not passed by.
const CROSSES := 0.17
## A blast lights powder as far as this share of its radius.
const HEAT := 1.1
const COOLS := 1.1
## Points looked at in a tick, whether the floor is still there.
const LOOKS := 4
const SIZZLE := 0.32

var _site: Worksite
var _at: Array[Vector3] = []
var _links: Array[PackedInt32Array] = []
var _burnt := PackedByteArray()
## Ends of every line, and whether the fire has passed it.
var _ends: Array[Vector2i] = []
var _passed := PackedByteArray()
var _fronts: Array[Dictionary] = []
var _hot: Dictionary[int, float] = {}
var _speed := RUNS
var _sizzle := 0.0
var _looked := 0
var _heaps: MultiMesh

@onready var _drawing: MultiMeshInstance3D = $Heaps


func _ready() -> void:
	_heaps = (_drawing.multimesh as MultiMesh).duplicate()
	_heaps.instance_count = MOST
	_drawing.multimesh = _heaps
	_heaps.visible_instance_count = 1  # one is shown while the map loads, see Game._rehearse
	_heaps.set_instance_transform(0, Transform3D.IDENTITY)
	set_physics_process(false)


func start(site: Worksite) -> void:
	_site = site
	site.add_child(self)
	site.blasted.connect(_on_blast)
	_heaps.visible_instance_count = 0
	set_physics_process(true)


func clear() -> void:
	_at.clear()
	_links.clear()
	_burnt.clear()
	_ends.clear()
	_passed.clear()
	_fronts.clear()
	_hot.clear()
	_heaps.visible_instance_count = 0


func burning() -> bool:
	return not _fronts.is_empty()


func full() -> bool:
	return _ends.size() >= MOST - 1


## The nearest powder that has not burnt, or -1.
func near(place: Vector3, reach: float) -> int:
	var best := -1
	for i in _at.size():
		var away := _at[i].distance_to(place)
		if away < reach and not _burnt[i]:
			reach = away
			best = i
	return best


## The powder at this point is still there to burn.
func waits(point: int) -> bool:
	return point < _at.size() and not _burnt[point]


func place_of(point: int) -> Vector3:
	return _at[point]


## Lets powder fall on the ground under `place` and joins it to a point (-1: a new line). Returns
## the new point, or -1 if there is no ground.
func pour(place: Vector3, from: int) -> int:
	if from < 0 and _ends.size() > MOST / 2 and near(place, INF) < 0 and _fronts.is_empty():
		clear()  # only old stains are left: room for new powder
	var hit := _ground(place)
	if hit.is_empty() or full():
		return -1
	var point := _at.size()
	_at.append(hit.position + hit.normal * LIFT)
	_links.append(PackedInt32Array())
	_burnt.append(0)
	if from >= 0:
		_join(from, point, hit.normal)
		for i in point - 6:
			if not _burnt[i] and i != from and _at[i].distance_to(_at[point]) < CROSSES:
				_join(i, point, hit.normal)
				break
	return point


func light(point: int) -> void:
	_speed = maxf(RUNS, _ends.size() * STEP / LONGEST)
	_arrive(point)


## Lights the line at `first`, if there is one, and every other line at the end poured last.
func light_all(first := -1) -> void:
	if first >= 0:
		light(first)
	var seen := _burnt.duplicate()
	for front in _fronts:
		_mark_line(front.to, seen)
	for point in range(_at.size() - 1, -1, -1):
		if not seen[point]:
			_mark_line(point, seen)
			light(point)


func _mark_line(point: int, seen: PackedByteArray) -> void:
	var line := PackedInt32Array([point])
	seen[point] = 1
	while not line.is_empty():
		var here := line[-1]
		line.resize(line.size() - 1)
		for link in _links[here]:
			var other := _other(link, here)
			if not seen[other]:
				seen[other] = 1
				line.append(other)


func _ground(place: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		place + Vector3.UP * 0.5, place + Vector3.DOWN * 2.2, 1 | Structure.LAYER
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit if hit and hit.normal.y > 0.5 else {}


func _join(a: int, b: int, up: Vector3) -> void:
	var link := _ends.size()
	_ends.append(Vector2i(a, b))
	_passed.append(0)
	_links[a].append(link)
	_links[b].append(link)
	var along := _at[b] - _at[a]
	var length := maxf(along.length(), 0.01)
	var side := along.cross(up).normalized()
	var drawn := Basis(along * (1.0 + 0.05 / length), side.cross(along / length), side * WIDE)
	if absf(along.y) > STEEP:  # it has rained down a ledge
		drawn = Basis.from_scale(Vector3.ZERO)
	_heaps.set_instance_transform(link, Transform3D(drawn, (_at[a] + _at[b]) * 0.5))
	_heaps.set_instance_custom_data(link, Color(0, 0, 0, 0))
	_heaps.visible_instance_count = link + 1


func _other(link: int, point: int) -> int:
	var ends := _ends[link]
	return ends.y if ends.x == point else ends.x


func _physics_process(delta: float) -> void:
	_look_for_floor()
	for link: int in _hot.keys():
		_hot[link] -= delta / COOLS
		_heaps.set_instance_custom_data(link, Color(1, maxf(_hot[link], 0.0), 0, 0))
		if _hot[link] <= 0.0:
			_hot.erase(link)
	if _fronts.is_empty():
		return
	for n in range(_fronts.size() - 1, -1, -1):
		var front := _fronts[n]
		front.gone += _speed * delta
		if front.gone >= front.length:
			_fronts.remove_at(n)
			_arrive(front.to)
	_sizzle -= delta
	for n in mini(_fronts.size(), 3):
		var front := _fronts[n]
		var way: Vector3 = (_at[front.to] - _at[front.from]) / front.length
		var at: Vector3 = _at[front.from] + way * front.gone
		_site.fx.fuse(at, -way)
		if _sizzle <= 0.0 and n == 0:
			_sizzle = SIZZLE
			_site.fx.sounds.play("fizz", at, 1.0)


func _arrive(point: int) -> void:
	if _burnt[point]:
		return
	_burnt[point] = 1
	for link in _links[point]:
		if _passed[link]:
			continue
		_pass(link)
		var to := _other(link, point)
		if not _burnt[to]:
			var length := maxf(_at[point].distance_to(_at[to]), 0.01)
			_fronts.append({"from": point, "to": to, "gone": 0.0, "length": length})
	reached.emit(_at[point])


func _pass(link: int) -> void:
	_passed[link] = 1
	_hot[link] = 1.0


## What lies in a blast burns at once and lights the rest.
func _on_blast(blast: Vector3, radius: float) -> void:
	var caught := PackedInt32Array()
	for i in _at.size():
		if not _burnt[i] and _at[i].distance_to(blast) < radius * HEAT:
			caught.append(i)
			_burnt[i] = 1
	for i in caught:
		for link in _links[i]:
			if _passed[link]:
				continue
			_pass(link)
			var to := _other(link, i)
			if not _burnt[to]:
				var length := maxf(_at[i].distance_to(_at[to]), 0.01)
				_fronts.append({"from": i, "to": to, "gone": 0.0, "length": length})
	if caught:
		reached.emit(_at[caught[0]])


## Powder falls with the floor, and the line is broken there.
func _look_for_floor() -> void:
	for i in mini(LOOKS, _at.size()):
		_looked = (_looked + 1) % _at.size()
		if _burnt[_looked] and _links[_looked].is_empty():
			continue
		var query := PhysicsRayQueryParameters3D.create(
			_at[_looked] + Vector3.UP * 0.1, _at[_looked] + Vector3.DOWN * 0.3, 1 | Structure.LAYER
		)
		if get_world_3d().direct_space_state.intersect_ray(query):
			continue
		_burnt[_looked] = 1
		for link in _links[_looked]:
			_passed[link] = 1
			_hot.erase(link)
			_heaps.set_instance_transform(
				link, Transform3D(Basis.from_scale(Vector3.ZERO), _at[_looked])
			)
		_links[_looked].clear()
