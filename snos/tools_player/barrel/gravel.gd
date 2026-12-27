class_name Gravel
extends Node
## Stones that a blast has thrown to all sides, as rays: they go through glass and boards, tear
## slates off and only chip what is harder.

const STONES := 48
const FAR := 12.0
## So many of them each tick, the first at once.
const AT_ONCE := 12
## Joules of a stone near the blast, what is left of that at the end of its way, and its speed.
const ENERGY := 2200.0
const LEFT := 0.35
const SPEED := 42.0
const MASS := 1.4
## Things one of them goes through.
const MEETS := 3
## Pieces heavier than this only get a dent, and only the share of the joules for that.
const LIGHT := 14.0
const CHIPS := 0.3
const DENT := 0.16
## The turn from one to the next that spreads them evenly, and how high the steepest flies.
const TURN := 2.39996
const LOW := -0.09
const HIGH := 0.75
## One ray is a handful: what is light so near to its hit gets its share, too.
const HANDFUL := 0.42
const NEIGHBOURS := 8
## After so many pieces only the hits themselves come off: the phone has to carry all of them.
const PLENTY := 60
const STONE: DestructMaterial = preload("res://materials/destruct/concrete.tres")

var _site: Worksite
var _from := Vector3.ZERO
var _turn := randf() * TAU
var _thrown := 0
var _out := 0


func fly(site: Worksite, from: Vector3) -> void:
	_site = site
	_from = from
	add_to_group(Demolition.RUBBLE)
	site.add_child(self)
	site.fx.sounds.play("gravel", from, 1.6)


func _physics_process(_delta: float) -> void:
	for i in AT_ONCE:
		var which := _thrown * 7 % STONES  # neighbours do not fly in the same tick
		var part := (which + 0.5) / STONES
		var rise := lerpf(LOW, HIGH, part * part)
		var side := Vector3.RIGHT.rotated(Vector3.UP, _turn + which * TURN)
		_throw((side * sqrt(1.0 - rise * rise) + Vector3.UP * rise).normalized())
		_thrown += 1
	if _thrown >= STONES:
		queue_free()


func _throw(way: Vector3) -> void:
	_site.fx.crumble(STONE, _from + way * 0.5, way * SPEED * 0.6, 0.0025)
	var space := _site.get_world_3d().direct_space_state
	var passed: Array[RID] = []
	var from := _from
	var energy := ENERGY
	for thing in MEETS:
		var query := PhysicsRayQueryParameters3D.create(
			from, _from + way * FAR, Projectile.MASK, passed
		)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return
		if hit.collider and not hit.collider is Thing:
			_site.fx.dust(STONE, hit.position, Vector3.UP * 2.0, 0.4, 1)
			return
		var share := lerpf(1.0, LEFT, _from.distance_to(hit.position) / FAR)
		energy = _meet(hit, way, energy, energy * share)
		if energy <= 0.0:
			return
		passed.append(hit.rid)
		from = hit.position


## Returns what the stones have left behind this thing.
func _meet(hit: Dictionary, way: Vector3, energy: float, felt: float) -> float:
	var spot := _site.ride(hit)
	if spot.is_empty():
		_site.dent(hit, felt * CHIPS)
		return 0.0
	var need := _need(spot)
	if need > felt * 0.8:
		_site.strike(hit, way, felt * CHIPS, DENT, 1.5)
		return 0.0
	for near in _around(hit) if _out < PLENTY else []:
		if _need(_site.ride(near)) < felt * 0.4:
			_site.pierce(near, way * SPEED, MASS, felt * 0.5)
			_out += 1
	_site.pierce(hit, way * SPEED, MASS, minf(felt, need * 1.4 + 60.0))
	return energy - need - 120.0


## Joules that knock out what is here; stone is too heavy for that.
func _need(spot: Dictionary) -> float:
	if spot.is_empty():
		return INF
	var structure: Structure = spot.structure
	if structure.graph.mass[spot.shard] > LIGHT:
		return INF
	return structure.grip_of(spot.shard) * Tuning.value("strength")


func _around(hit: Dictionary) -> Array[Dictionary]:
	var ball := SphereShape3D.new()
	ball.radius = HANDFUL
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = hit.position
	query.collision_mask = Structure.LAYER
	query.exclude = [hit.rid]
	var found := _site.get_world_3d().direct_space_state.intersect_shape(query, NEIGHBOURS)
	for part in found:
		part.position = hit.position
		part.normal = hit.normal
	return found
