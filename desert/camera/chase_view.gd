class_name ChaseView
extends CameraView
## Third person behind a vehicle: follows the way it moves more than the way it points, so slides
## are seen from the side; falls back and widens with speed.

@export var distance := 4.7
@export var distance_fast := 6.1
@export var height := 1.8
@export var aim_height := 1.05
@export var fov_slow := 62.0
@export var fov_fast := 78.0
@export var fast_speed := 32.0
@export var turn_rate := 5.0
@export var rise_rate := 7.0
@export_range(0.0, 1.0) var follow_travel := 0.65
@export var clearance := 0.55
@export var shake := 0.012

var ground: Ground

var _yaw := 0.0
var _aim := Vector3.ZERO
var _quick := 0.0
var _clock := 0.0


func snap(target: Node3D) -> void:
	_yaw = _heading(-target.global_basis.z)
	_aim = target.global_position
	_quick = 0.0


func pose(target: Node3D, look: Vector2, delta: float) -> Transform3D:
	var vehicle := target as Vehicle
	var stand := target.get_global_transform_interpolated()
	var travel := vehicle.linear_velocity * Vector3(1.0, 0.0, 1.0)
	var nose := -stand.basis.z
	var pace := travel.length()
	var wanted := _yaw
	if stand.basis.y.y > 0.2 and Vector2(nose.x, nose.z).length() > 0.3:
		wanted = _heading(nose)
	if pace > 2.5 and vehicle.speed > 0.0:
		var drift := angle_difference(wanted, _heading(travel))
		wanted += drift * follow_travel * clampf((pace - 2.5) / 6.0, 0.0, 1.0)
	_yaw = lerp_angle(_yaw, wanted, 1.0 - exp(-delta * turn_rate))
	_quick = lerpf(_quick, clampf(pace / fast_speed, 0.0, 1.0), 1.0 - exp(-delta * 2.2))
	_aim.x = stand.origin.x
	_aim.z = stand.origin.z
	_aim.y = lerpf(_aim.y, stand.origin.y, 1.0 - exp(-delta * rise_rate))
	_aim.y = clampf(_aim.y, stand.origin.y - 0.9, stand.origin.y + 0.9)
	var turn := Basis(Vector3.UP, _yaw - look.x) * Basis(Vector3.RIGHT, look.y)
	var away := lerpf(distance, distance_fast, _quick)
	var focus := _aim + Vector3.UP * aim_height
	var at := focus + turn * Vector3(0.0, height - aim_height, away)
	at = _keep_clear(target, focus, at)
	fov = lerpf(fov_slow, fov_fast, _quick)
	_clock += delta
	var rough := shake * _quick * vehicle.grounded_wheels() * 0.25
	at.y += sin(_clock * 31.0) * sin(_clock * 17.3) * rough
	return Transform3D(Basis.IDENTITY, at).looking_at(focus + Vector3.UP * 0.25)


func _keep_clear(target: Node3D, focus: Vector3, at: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(focus, at, Vehicle.ROCK_LAYER)
	var hit := target.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		at = focus.lerp(hit["position"], 0.92)
	if ground:
		at.y = maxf(at.y, ground.height(at.x, at.z) + clearance)
	return at


func _heading(way: Vector3) -> float:
	return atan2(-way.x, -way.z)
