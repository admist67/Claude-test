class_name ChaseCam extends Camera3D
## Behind-the-car camera: follows a blend of heading and velocity, so a drift shows
## the car at an angle. FOV widens with speed and nitro, shakes on hits.

var target: Car
var _shake := 0.0
var _dir := Vector3.FORWARD


func snap() -> void:
	if target == null:
		return
	_dir = Vector3(sin(target.yaw), 0, cos(target.yaw))
	global_position = _desired()
	look_at(target.global_position + _dir * 4.0 + Vector3.UP * 1.2)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _desired() -> Vector3:
	var T := Game.tuning
	return target.global_position - _dir * float(T.camera_distance) + Vector3.UP * float(T.camera_height)


func _physics_process(dt: float) -> void:
	if target == null:
		return
	var heading := Vector3(sin(target.yaw), 0, cos(target.yaw))
	var v := target.vel
	var blend := heading
	if v.length() > 4.0 and target.vf > 0.0:
		blend = heading.lerp(v.normalized(), 0.55).normalized()
	_dir = _dir.slerp(blend, 1.0 - exp(-5.0 * dt)).normalized()
	global_position = global_position.lerp(_desired(), 1.0 - exp(-12.0 * dt))
	var look_at_p := target.global_position + _dir * 4.0 + Vector3.UP * 1.2
	look_at(look_at_p)
	var sp := clampf(target.vf / 38.0, 0.0, 1.4)
	var fov_target := 66.0 + sp * 10.0 + (8.0 if target.nitro_active else 0.0)
	fov = lerpf(fov, fov_target, 1.0 - exp(-4.0 * dt))
	if _shake > 0.01:
		h_offset = randf_range(-1, 1) * _shake * 0.15
		v_offset = randf_range(-1, 1) * _shake * 0.15
		_shake = move_toward(_shake, 0.0, dt * 3.0)
	else:
		h_offset = 0.0
		v_offset = 0.0
