class_name DiggerForce
extends RefCounted
## What the machine does to whatever is in its way: finds out what its hull and its arm would run
## into, and lets the joules of the blow and of the engine out on it.

## A new blow begins: on the first touch, and then for every second of pushing.
signal struck

const LOOSE := Demolition.BIG_LAYER | Demolition.SMALL_LAYER
const MOST := 24
## Joules that are let out at once, and how long after the last touch a new one is a blow.
const PORTION := 9000.0
const HARDEST := 52000.0
const FRESH := 0.3
## Contacts farther to the side than this are struck apart.
const WIDE := 0.9
## A broken piece flies off at this speed at least, metres per second.
const DRIVES := 1.3
## What lies loose is struck only if it is hit faster than this, and not twice in this time.
const KNOCKS := 1.2
const AGAIN := 0.35
const BLOW := 1.0

var site: Worksite
## The bodies of the machine, no ray or box may find them.
var known: Array[RID] = []
## 1 when a blow has just landed … 0.
var felt := 0.0

var _bank := 0.0
var _last := -9.0
var _told := -9.0
var _clock := 0.0
var _hurt_at: Dictionary[int, float] = {}
var _box := BoxShape3D.new()


func _init(worksite: Worksite) -> void:
	site = worksite


func tick(delta: float) -> void:
	_clock += delta
	felt = move_toward(felt, 0.0, delta * 4.0)
	if _clock - _last > FRESH:
		_bank = 0.0


## Solid pieces that this box would be pushed into on its way from one place to another. Each is an
## answer like that of a ray, with the way of the blow.
func meets(half: Vector3, from: Transform3D, to: Transform3D) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for hit in _overlaps(half, to, Structure.LAYER | Demolition.GROUND_LAYER):
		var middle := _middle(hit)
		if middle == Vector3.INF:
			continue
		var home := to.affine_inverse() * middle
		var near := home.clamp(-half, half)
		var out := home / half
		var axis := out.abs().max_axis_index()
		var normal := Vector3.ZERO
		normal[axis] = signf(out[axis])
		var moved := to * near - from * near
		var outwards := to.basis * normal
		if moved.dot(outwards) <= 0.0001:
			continue
		hit.position = to * near
		hit.normal = -outwards
		hit.way = moved.normalized()
		hit.moved = moved.length()
		found.append(hit)
	return found


func _overlaps(half: Vector3, at: Transform3D, layers: int) -> Array[Dictionary]:
	_box.size = half * 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _box
	query.transform = at
	query.collision_mask = layers
	query.exclude = known
	var found := site.get_world_3d().direct_space_state.intersect_shape(query, MOST)
	for hit in found:
		hit.position = at.origin
	return found


## Where the piece is that was met. The ground is none, and heaps are climbed.
func _middle(hit: Dictionary) -> Vector3:
	var spot := site.ride(hit)
	if spot:
		return site._middle_of(spot)
	var body := hit.collider as StaticBody3D
	if body == null or body is Heap or body.get_parent() is Game:
		return Vector3.INF
	return body.global_position


## Wakes what lies still in this box, so that it gives way or falls off, and knocks it about if the
## box comes fast. Returns how many kilograms are in front of it.
func sweep(half: Vector3, from: Transform3D, to: Transform3D, delta: float) -> float:
	var mass := 0.0
	var moved := (to.origin - from.origin) / delta
	for hit in _overlaps(half, to, LOOSE):
		var debris: Debris = site._debris_of.get(hit.rid)
		if debris == null or not site.has(debris):
			continue
		var away := debris.now.origin - to.origin
		var ahead := away.dot(moved) > 0.0
		if ahead:
			mass += debris.mass
		if debris.frozen:
			site.wake(debris)
		if ahead and moved.length() > KNOCKS and not _was_hurt(debris):
			hit.position = debris.now.origin
			hit.normal = -moved.normalized()
			site.strike(hit, moved.normalized(), moved.length() * 260.0, 0.5, 0.6, true)
	return mass


func _was_hurt(debris: Debris) -> bool:
	if _clock - _hurt_at.get(debris.id, -9.0) < AGAIN:
		return true
	if _hurt_at.size() > 80:
		_hurt_at.clear()
	_hurt_at[debris.id] = _clock
	return false


## The weight of the machine on what is under its tracks.
func crush(touched: Array[Dictionary], energy: float) -> void:
	for hit in touched:
		if site.ride(hit).is_empty():
			continue
		var debris: Debris = site._debris_of.get(hit.rid)
		if debris:
			if not _was_hurt(debris):
				site.strike(hit, Vector3.DOWN, energy, 0.4, 0.0, true)
		elif randf() < 0.06:
			site.strike(hit, Vector3.DOWN, energy, 0.35, 0.0, true)


## Something solid is in the way: the first touch is a blow with the joules of the swing, after that
## the engine pushes with so many a second. `reach` is how wide a hole it makes. Returns true at the
## moment when a blow lands.
func press(
	met: Array[Dictionary], swing: float, engine: float, reach: float, speed: float, delta: float
) -> bool:
	var fresh := _clock - _last > FRESH
	_last = _clock
	var power: float = Tuning.value("machines")
	_bank = minf(_bank + (swing if fresh else engine * delta) * power, HARDEST * power)
	if not fresh and _bank < PORTION * power:
		return false
	if fresh or _clock - _told > BLOW:
		_told = _clock
		struck.emit()
	var chosen := _choose(met)
	var joules := _bank / chosen.size()
	_bank = 0.0
	for hit in chosen:
		_strike(hit, joules, reach, maxf(speed, DRIVES))
	felt = clampf(joules / 20000.0, 0.25, 1.0)
	return fresh


## The one in the middle, and those at both ends if they are far from it.
func _choose(met: Array[Dictionary]) -> Array[Dictionary]:
	var middle := Vector3.ZERO
	for hit in met:
		middle += hit.position / met.size()
	met.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return middle.distance_squared_to(a.position) < middle.distance_squared_to(b.position)
	)
	var chosen: Array[Dictionary] = [met[0]]
	var last := met[-1]
	if (last.position as Vector3).distance_to(met[0].position) > WIDE:
		chosen.append(last)
	return chosen


func _strike(hit: Dictionary, joules: float, reach: float, push: float) -> void:
	if site.ride(hit).is_empty():
		return
	var material := site.material_at(hit)
	if joules > 4000.0 and site.wrecking.is_tree(hit) and site.wrecking.chop(hit, 1.0):
		site.fx.hit(material, hit.position, hit.normal, joules)
		return
	site.wrecking.breach(hit, joules, reach, push)
	site.fx.shaken.emit(hit.position, clampf(joules / 60000.0, 0.05, 0.4))
