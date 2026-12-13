class_name AIDriver extends RefCounted
## Follows the centerline with its own lane, slows for corners, drifts and uses nitro
## if the cup allows it. Also drives the player's car on autopilot (finish, captures).

var autopilot := false
var skill := 1.0            # cornering grip multiplier
var lat_acc := 15.0         # m/s^2 the bot dares in corners
var can_drift := false
var can_nitro := false
var lane := 0.0
var _lane_target := 0.0
var _lane_timer := 0.0
var _drift_hold := 0.0
var rng := RandomNumberGenerator.new()


func _init(p_skill := 1.0, p_drift := false, p_nitro := false, seed_v := 0) -> void:
	skill = p_skill
	lat_acc = 15.0 * p_skill
	can_drift = p_drift
	can_nitro = p_nitro
	rng.seed = seed_v
	_lane_target = rng.randf_range(-3.0, 3.0)
	lane = _lane_target


func update(car: Car, dt: float) -> void:
	var tr := car.track
	var speed := absf(car.vf)
	# lane wandering + avoid the car right ahead
	_lane_timer -= dt
	if _lane_timer <= 0.0:
		_lane_timer = rng.randf_range(2.0, 5.0)
		_lane_target = rng.randf_range(-tr.half + 2.5, tr.half - 2.5) * 0.7
	var ahead := _car_ahead(car)
	if ahead:
		var their := tr.lateral_of(ahead.global_position, car.track_i)
		_lane_target = their + (3.2 if their < 0 else -3.2)
		_lane_target = clampf(_lane_target, -tr.half + 2.0, tr.half - 2.0)
	lane = move_toward(lane, _lane_target, dt * 2.5)
	# steering toward a look-ahead point
	var look := 7.0 + speed * 0.55
	var d := car.track_d + look
	var curve_here := tr.turn[tr.index_at(car.track_d + look * 0.5)]
	var lane_now := lane - signf(curve_here) * clampf(absf(curve_here) * 120.0, 0.0, 2.5)
	var target := tr.sample(d) + tr.right_at(d) * lane_now
	var to := target - car.global_position
	var fwd := Vector3(sin(car.yaw), 0, cos(car.yaw))
	var ang := atan2(fwd.cross(to).y, fwd.dot(to))
	var steer := clampf(-ang * 2.4, -1.0, 1.0)
	# speed planning from the curvature ahead
	var k := tr.max_curv(car.track_d + 4.0, car.track_d + 18.0 + speed * 1.5)
	var v_target: float = Game.tuning.max_speed * car.stats.speed * car.speed_mult
	if k > 0.001:
		v_target = minf(v_target, sqrt(lat_acc / k))
	var gas := 1.0
	var brake := 0.0
	if speed > v_target + 1.5:
		gas = 0.0
		brake = 1.0 if speed > v_target + 4.0 else 0.0
	# drifting through sharp bends
	if can_drift and k > 0.03 and speed > 16.0 and absf(steer) > 0.4 and not car.drifting:
		_drift_hold = 0.25
	if _drift_hold > 0.0:
		_drift_hold -= dt
		brake = 1.0
		gas = 1.0
	if car.drifting:
		brake = 0.0
		gas = 1.0
		# hold the drift through the bend, then let go
		if k < 0.012 or absf(car.slip) > 0.6:
			steer = 0.0
	car.in_steer = steer
	car.in_gas = gas
	car.in_brake = brake
	var straight := tr.max_curv(car.track_d, car.track_d + 60.0) < 0.006
	car.in_nitro = can_nitro and car.nitro > 0.35 and straight
	if not can_drift:
		car.nitro = minf(1.0, car.nitro + dt * 0.02)


func _car_ahead(car: Car) -> Car:
	var best: Car = null
	var best_d := 12.0
	var fwd := Vector3(sin(car.yaw), 0, cos(car.yaw))
	for other in car.get_parent().get_children():
		if other == car or not other is Car:
			continue
		var to: Vector3 = (other as Car).global_position - car.global_position
		var along := to.dot(fwd)
		if along < 0.0 or along > best_d:
			continue
		var side := absf(to.dot(Vector3(-fwd.z, 0, fwd.x)))
		if side < 2.4 and (other as Car).vf < car.vf + 1.0:
			best = other
			best_d = along
	return best
