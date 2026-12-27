class_name Fuel
extends RefCounted
## Everything on the map that has fuel in it (see Blueprint.fuel). Blows and falls spring a leak: it
## burns for a moment, long enough to run away, then blows up. One that stands in a blast follows
## almost at once, so a depot goes off in a chain.

## A plain charge, by which the size of a blast is measured.
const SAMPLE := 42000.0
const RADIUS := 2.5
const PUSH := 11.0
const GROWS := 0.45
## Joules of blows a tank stands before it leaks.
const STANDS := 1800.0
## Seconds it burns after a blow, and after a blast nearby.
const BURNS := Vector2(1.7, 2.3)
const CATCHES := Vector2(0.12, 0.45)
## How far a blast sets others on fire, as a share of its radius.
const HEAT := 1.35
## Two of them never go off in the same moment.
const RIPPLE := 0.08
const NEVER := INF

var _site: Worksite
var _stores: Array[Structure] = []
var _blows: Dictionary[int, float] = {}
## Number of the building -> seconds left.
var _burning: Dictionary[int, float] = {}
var _spent: Dictionary[int, bool] = {}
var _pause := 0.0
var _ticks := 0


func _init(site: Worksite) -> void:
	_site = site


func add(structure: Structure) -> void:
	_stores.append(structure)


func restore() -> void:
	_blows.clear()
	_burning.clear()
	_spent.clear()
	_pause = 0.0


## It has been taken away and cannot catch fire any more.
func forget(structure: Structure) -> void:
	_burning.erase(structure.index)
	_spent[structure.index] = true


func burning() -> int:
	return _burning.size()


func hurt(structure: Structure, energy: float, broke: bool) -> void:
	_blows[structure.index] = _blows.get(structure.index, 0.0) + energy
	if broke or _blows[structure.index] >= STANDS:
		_light(structure, randf_range(BURNS.x, BURNS.y))


func heat(point: Vector3, radius: float) -> void:
	for structure in _stores:
		if _spot(structure).distance_to(point) < radius * HEAT:
			_light(structure, randf_range(CATCHES.x, CATCHES.y))


func tick(delta: float) -> void:
	_pause -= delta
	_ticks += 1
	for index: int in _burning.keys():
		_burning[index] -= delta
		var structure := _site.structures[index]
		if _ticks % 3 == index % 3:
			_site.fx.burn(_spot(structure))
		if _burning[index] <= 0.0 and _pause <= 0.0:
			_pause = RIPPLE
			_burning.erase(index)
			_spent[index] = true
			_blow_up(structure)


func _light(structure: Structure, seconds: float) -> void:
	if _spent.has(structure.index):
		return
	if not _burning.has(structure.index):
		_site.fx.sounds.play("hiss", _spot(structure), 1.2, 0.8)
	_burning[structure.index] = minf(_burning.get(structure.index, NEVER), seconds)


func _blow_up(structure: Structure) -> void:
	var size := structure.blueprint.fuel / SAMPLE
	var power := Tuning.value("blast")
	var radius := RADIUS * pow(size, GROWS) * Tuning.value("blast_radius")
	var at := _spot(structure)
	at.y = maxf(at.y, 0.3)
	_site.explode(at, structure.blueprint.fuel * power, radius, PUSH * sqrt(power))
	_site.fx.fireball(at, radius)


## Where most of it is by now; it may have been thrown somewhere else.
func _spot(structure: Structure) -> Vector3:
	var at := structure.middle
	for shard in structure.center.size():
		var frame: Variant = _site.ride_transform({"structure": structure, "shard": shard})
		if frame != null:
			return (frame as Transform3D) * at
	return at
