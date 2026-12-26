class_name LimpChain
extends MultiMeshInstance3D
## Two half balls that have lost their speed and the chain between them. The balls are bodies, the
## links only points that are pulled along: they lie on what is under them and wind round a post.

const LINKS := 17
const LENGTH := 1.16
const STEP := LENGTH / LINKS
const MASS := 5.0
const RADIUS := 0.075
## The eye of a ball where the chain begins, from its middle.
const EYE := Vector3(0.09, 0, 0)
const PULLS := 5
const RADIUS_OF_LINK := 0.014
const DAMP := 0.985
const LIE_FOR := 26.0
## Slower than this for a while everything stays as it is.
const STILL := 0.09
const STILL_TIME := 0.6

var _at := PackedVector3Array()
var _was := PackedVector3Array()
var _shown := PackedVector3Array()
var _calm := 0.0
var _left := LIE_FOR

@onready var _balls: Array[RigidBody3D] = [$Left, $Right]


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ($Link/link as MeshInstance3D).mesh
	multimesh.instance_count = LINKS
	multimesh.custom_aabb = Shot.ANYWHERE
	material_override = SurfaceLibrary.solid("iron")
	$Link.queue_free()


## `arm` leads from the middle to one of the balls.
func drop(site: Worksite, at: Vector3, arm: Vector3, speed: Vector3) -> void:
	add_to_group(Demolition.RUBBLE)
	site.add_child(self)
	SurfaceLibrary.dress(self)
	var space := get_world_3d().direct_space_state
	for i in 2:
		var way := arm if i else -arm
		var query := PhysicsRayQueryParameters3D.create(at, at + way, Projectile.MASK)
		var wall := space.intersect_ray(query)
		if wall:  # not inside of what it struck
			way = way.normalized() * maxf(at.distance_to(wall.position) - RADIUS, 0.0)
		var ball := _balls[i]
		ball.global_transform = Transform3D(_along(-way), at + way)
		ball.linear_velocity = speed + way.cross(Vector3.UP) * 3.0
		ball.angular_velocity = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 5.0
		ball.reset_physics_interpolation()
	var from := _eye(0)
	var to := _eye(1)
	for i in LINKS + 1:
		var point := from.lerp(to, i / float(LINKS))
		point += Vector3.UP * sin(i * PI / LINKS) * 0.12
		_at.append(point)
		_was.append(point - speed / Engine.physics_ticks_per_second)
	_shown = _at.duplicate()
	site.fx.sounds.play("chain_drop", at, 1.1)


## Turned so that its own x axis looks that way.
func _along(way: Vector3) -> Basis:
	if way.length_squared() < 1e-4:
		return Basis.IDENTITY
	var x := way.normalized()
	var z := x.cross(Vector3.UP if absf(x.y) < 0.95 else Vector3.RIGHT).normalized()
	return Basis(x, z.cross(x), z)


func _eye(ball: int) -> Vector3:
	return _balls[ball].global_transform * EYE


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	_shown = _at.duplicate()
	var fast := maxf(_balls[0].linear_velocity.length(), _balls[1].linear_velocity.length())
	_calm = _calm + delta if fast < STILL else 0.0
	if _calm > STILL_TIME:
		return
	_move_links(delta)
	_hold_balls(delta)


func _move_links(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var from := _at.duplicate()
	for i in range(1, LINKS):
		var on := (_at[i] - _was[i]) * DAMP
		_at[i] += on + Vector3.DOWN * 9.8 * delta * delta
	_at[0] = _eye(0)
	_at[LINKS] = _eye(1)
	for pull in PULLS:
		for i in LINKS:
			var way := _at[i + 1] - _at[i]
			var over := way.length() - STEP
			if over <= 0.0:
				continue
			way = way.normalized() * over
			if i > 0:
				_at[i] += way * (0.5 if i < LINKS - 1 else 1.0)
			if i < LINKS - 1:
				_at[i + 1] -= way * (0.5 if i > 0 else 1.0)
	var known: Array[RID] = [_balls[0].get_rid(), _balls[1].get_rid()]
	for i in range(1, LINKS):
		var way := _at[i] - from[i]
		if way.length_squared() > 1e-6:
			var to := _at[i] + way.normalized() * RADIUS_OF_LINK
			var query := PhysicsRayQueryParameters3D.create(from[i], to, Projectile.MASK, known)
			var hit := space.intersect_ray(query)
			if hit:
				_at[i] = hit.position + hit.normal * RADIUS_OF_LINK
				from[i] = from[i].lerp(_at[i], 0.8)
	_was = from


## A chain that is stretched keeps the balls from flying on, round a corner too.
func _hold_balls(delta: float) -> void:
	var long := 0.0
	for i in LINKS:
		long += _at[i].distance_to(_at[i + 1])
	var over := long - LENGTH * 1.02
	if over <= 0.0:
		return
	for i in 2:
		var ball := _balls[i]
		var way := (_at[1] - _at[0]) if i == 0 else (_at[LINKS - 1] - _at[LINKS])
		if way.length_squared() < 1e-6:
			continue
		way = way.normalized()
		var away := maxf(-ball.linear_velocity.dot(way), 0.0) + minf(over * 0.2 / delta, 2.5)
		ball.apply_impulse(way * away * MASS, ball.global_basis * EYE * 0.5)


func _process(_delta: float) -> void:
	if _at.is_empty():
		return
	var part := Engine.get_physics_interpolation_fraction()
	var a := _shown[0].lerp(_at[0], part)
	for i in LINKS:
		var b := _shown[i + 1].lerp(_at[i + 1], part)
		# Every other link stands on its edge.
		var turn := _along(b - a) * Basis(Vector3.RIGHT, (i % 2) * PI * 0.5 + 0.4)
		multimesh.set_instance_transform(i, Transform3D(turn, (a + b) * 0.5))
		a = b
