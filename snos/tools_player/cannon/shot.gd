class_name Shot
extends MultiMeshInstance3D
## A load of shot: a sheaf of small iron balls. None of them has a body, each only looks along its
## way every tick and is drawn as a short bright streak.

const COUNT := 16
const SPEED := 74.0
## They do not all leave at once: this share faster or slower.
const UNEVEN := 0.13
## Half of the cone, radians: a spot of a metre at four metres, a swathe of four at fifteen.
const SPREAD := 0.14
const MASS := 0.38
const FALL := 9.8
## Share of its speed that the air takes in a second.
const AIR := 0.7
const LIFE := 1.0
## One goes through so many things at most, and never slower than this.
const THROUGH := 3
const SPENT := 24.0
## Stone and iron are too much for something so small: it chips bricks and scratches the rest.
## Joules a square metre from which a material counts as this hard, and the share that bites.
const FIRM := 3000.0
const HARD := 9000.0
const CHIPS := 0.62
const SCRATCHES := 0.12
const STREAK := 0.012
const THICK := 0.035
## Where it may be seen: the engine does not look where the streaks are.
const ANYWHERE := AABB(Vector3(-200, -50, -200), Vector3(400, 150, 400))
const NOWHERE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

@export var streak: Mesh

var demolition: Worksite

var _from := Vector3.ZERO
var _at := PackedVector3Array()
var _was := PackedVector3Array()
## Zero for one that has stopped.
var _speed := PackedVector3Array()
var _passed: Array[Array] = []
var _age := 0.0
var _left := 0


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = streak
	multimesh.instance_count = COUNT
	multimesh.custom_aabb = ANYWHERE


func scatter(site: Worksite, from: Vector3, way: Vector3) -> void:
	demolition = site
	_from = from
	add_to_group(Demolition.RUBBLE)
	var side := way.cross(Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT).normalized()
	var turned := randf() * TAU
	for i in COUNT:
		# Laid out like the seeds of a sunflower, so that no gap is wide enough for a board.
		var angle := turned + i * 2.39996 + randf_range(-0.2, 0.2)
		var wide := SPREAD * sqrt((i + 0.5) / COUNT) * randf_range(0.9, 1.1)
		var aside := side.rotated(way, angle) * tan(wide)
		_at.append(from)
		_speed.append((way + aside).normalized() * SPEED * randf_range(1.0 - UNEVEN, 1.0 + UNEVEN))
		_passed.append([])
	_was = _at.duplicate()
	_left = COUNT
	site.add_child(self)
	_draw(0.0)


func _physics_process(delta: float) -> void:
	_age += delta
	_was = _at.duplicate()
	for i in _at.size():
		if _speed[i] != Vector3.ZERO:
			_fly(i, delta)
	if _left <= 0 or _age > LIFE:
		queue_free()


func _fly(i: int, delta: float) -> void:
	_speed[i] = _speed[i] * (1.0 - AIR * delta) + Vector3.DOWN * FALL * delta
	var left := delta
	while left > 0.0:
		var to := _at[i] + _speed[i] * left
		var query := PhysicsRayQueryParameters3D.create(_at[i], to, Projectile.MASK, _passed[i])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			_at[i] = to
			return
		left -= _at[i].distance_to(hit.position) / _speed[i].length()
		_at[i] = hit.position
		_speed[i] = _meet(i, hit)
		if _speed[i] == Vector3.ZERO:
			_left -= 1
			return


## Returns the speed it goes on with, or nothing.
func _meet(i: int, hit: Dictionary) -> Vector3:
	var speed := _speed[i]
	var energy := 0.5 * MASS * speed.length_squared() * Tuning.value("cannon")
	var material := demolition.material_at(hit)
	if material == null:
		if not demolition.dent(hit, energy):
			var soil: DestructMaterial = load("res://materials/destruct/brick.tres")
			demolition.fx.grind(soil, hit.position, hit.normal * 2.4, 5)
			demolition.fx.sounds.play("brick_hit", hit.position, 0.5, 1.4)
		return Vector3.ZERO
	if material.toughness > HARD:
		energy *= SCRATCHES
	elif material.toughness > FIRM and material.chip != &"splinter":
		energy *= CHIPS
	_passed[i].append(hit.rid)
	var on := demolition.pierce(hit, speed, MASS, energy)
	if on.dot(speed) <= 0.0 or on.length() < SPENT or _passed[i].size() >= THROUGH:
		return Vector3.ZERO
	return on


func _process(_delta: float) -> void:
	_draw(Engine.get_physics_interpolation_fraction())


func _draw(part: float) -> void:
	for i in multimesh.instance_count:
		if i >= _speed.size() or _speed[i] == Vector3.ZERO:
			multimesh.set_instance_transform(i, NOWHERE)
			continue
		var up := Vector3.UP if absf(_speed[i].normalized().y) < 0.98 else Vector3.RIGHT
		var head := _was[i].lerp(_at[i], part)
		var long := minf(_speed[i].length() * STREAK, head.distance_to(_from))
		var turn := Basis.looking_at(_speed[i], up).scaled_local(Vector3(THICK, THICK, long))
		var middle := head - _speed[i].normalized() * long * 0.5
		multimesh.set_instance_transform(i, Transform3D(turn, middle))
