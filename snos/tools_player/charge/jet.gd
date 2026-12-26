extends Projectile
## What a shaped charge throws out: a thin stream of metal that goes through one wall after the
## other and leaves a hole in each. Beside its way almost nothing happens.

const SPEED := 260.0
const REACH := 9.0
const WALLS := 4
## Metres to the next piece of the same wall at most.
const THICK := 0.7
const WIDE := 0.32
const ENERGY := 62000.0
## Kilograms that push out what it hits, at this speed.
const MASS := 10.0
const PUSH := 34.0
const MEETINGS := 6
const HEATS := 1200.0
const FADES := 0.2
const SMOKE := Color(0.30, 0.28, 0.27, 0.5)
## Metres between two puffs along the way.
const PUFFS := 0.45

var _left := ENERGY
var _from := Vector3.ZERO
var _way := Vector3.ZERO
var _walls := 0
var _wall_at := -INF
var _smoked := 0.0
var _gone := -1.0

@onready var _streak: Node3D = $Streak


func burn(site: Worksite, from: Vector3, way: Vector3, power: float) -> void:
	_from = from
	_way = way
	_left *= power
	launch(site, from, way * SPEED)
	_streak.scale = Vector3(1, 1, 0.01)
	site.fx.muzzle(from - way * 0.15, -way, "jet", 1.3)
	site.fx.ricochet(from, -way)
	site.fx.shaken.emit(from, 0.45)


func _physics_process(delta: float) -> void:
	if _gone >= 0.0:
		_gone += delta
		if _gone > FADES:
			queue_free()
		return
	var left := delta
	for meeting in MEETINGS:
		var before := global_position
		var hit := _advance(left)
		var at: Vector3 = hit.position if hit else global_position
		left = maxf(left - before.distance_to(at) / SPEED, 0.0)
		if hit and not _through(hit):
			global_position = at
			_end()
			return
		global_position = at
		if hit.is_empty() or left <= 0.0:
			break
	if _run() >= REACH:
		global_position = _from + _way * REACH
		_end()


func _run() -> float:
	return (global_position - _from).dot(_way)


## Whether it goes on behind what it has met.
func _through(hit: Dictionary) -> bool:
	if demolition.dent(hit, HEATS):
		return false
	if hit.collider:
		demolition.fx.ricochet(hit.position, hit.normal)
		return false
	var at: float = (hit.position - _from).dot(_way)
	if at > REACH:
		return false
	if at - _wall_at > THICK:
		_walls += 1
		if _walls > WALLS:
			return false
	_wall_at = at
	var stuff := demolition.material_at(hit)
	_left = demolition.bore(hit, _way * PUSH, MASS, WIDE, _left)
	_passed.append(hit.rid)
	if _left <= 0.0:
		return false
	demolition.fx.dust(stuff, hit.position + _way * 0.3, _way * 3.0, 0.8, 3)
	return true


func _end() -> void:
	_gone = 0.0


func _process(_delta: float) -> void:
	var long := maxf(_run(), 0.05)
	while _smoked < long and _smoked < REACH:
		demolition.fx.trail(_from + _way * _smoked, SMOKE, randf_range(0.35, 0.6), 0.4)
		_smoked += PUFFS
	var thin := 1.0 - maxf(_gone, 0.0) / FADES
	_streak.global_position = _from
	_streak.scale = Vector3(thin, thin, long)
