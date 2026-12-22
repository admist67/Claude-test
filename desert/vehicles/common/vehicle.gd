class_name Vehicle
extends RigidBody3D
## A driven body on independent wheels. Forces come from springs, tyres, engine and brakes; nothing
## here draws or sounds. Inputs are plain numbers, so touch, gamepad and tests drive it alike.

signal bumped(strength: float)

const ROCK_LAYER := 2
const SOFT_SPEED := 2.5
const HOLD_SPEED := 0.6

@export var tuning: VehicleTuning

var ground: Ground
var throttle := 0.0
var brake := 0.0
var handbrake := 0.0
## -1 left … 1 right.
var steering := 0.0

var wheels: Array[Wheel] = []
var rpm := 0.0
## -1 reverse, 0 while shifting, 1… forward.
var gear := 1
## Forward speed, m/s.
var speed := 0.0
var engine_load := 0.0
var steer_angle := 0.0
var air_time := 0.0
var flipped_time := 0.0

var _shift_left := 0.0
var _gear_wanted := 1
var _over_rev := 0.0
var _gas := 0.0
var _stop := 0.0
var _old_velocity := Vector3.ZERO
var _touch := PhysicsShapeQueryParameters3D.new()
var _ball := SphereShape3D.new()


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | ROCK_LAYER
	can_sleep = false
	custom_integrator = false
	_touch.collision_mask = ROCK_LAYER
	_touch.shape = _ball
	for mount in find_children("*", "WheelMount", false, false):
		add_wheel(mount.position, mount.radius, mount.width, mount.position.z < 0.0)
	apply_tuning()


func add_wheel(rest: Vector3, radius: float, width: float, front: bool) -> void:
	var w := Wheel.new()
	w.rest = rest
	w.radius = radius
	w.width = width
	w.front = front
	w.side = signf(rest.x)
	wheels.append(w)


## Recomputes what depends on the tuning. Call after changing any number.
func apply_tuning() -> void:
	mass = tuning.mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, tuning.mass_height, tuning.mass_back)
	inertia = tuning.inertia
	if wheels.is_empty():
		return
	var nose := 0.0
	var tail := 0.0
	for w in wheels:
		if w.front:
			nose = w.rest.z
		else:
			tail = w.rest.z
	var front_share := (tail - tuning.mass_back) / (tail - nose)
	for w in wheels:
		var share := front_share if w.front else 1.0 - front_share
		w.static_load = mass * 9.81 * share * 0.5
		w.spring = tuning.spring(w.front, w.static_load)
		w.sag = w.static_load / w.spring
		var critical := 2.0 * sqrt(w.spring * w.static_load / 9.81)
		w.damping_bump = critical * tuning.damping_bump
		w.damping_rebound = critical * tuning.damping_rebound


## Puts the vehicle on its wheels at a point, at rest.
func place(at: Vector3, heading: float) -> void:
	ground.sample(at.x, at.z)
	var up := ground.up
	var forward := Vector3(sin(heading), 0.0, -cos(heading))
	forward = (forward - up * forward.dot(up)).normalized()
	var stand := Basis(forward.cross(up), up, -forward)
	global_transform = Transform3D(stand, Vector3(at.x, maxf(at.y, ground.y) + 0.25, at.z))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_old_velocity = Vector3.ZERO
	for w in wheels:
		w.spin = 0.0
		w.compression = 0.0
	gear = 1
	_gear_wanted = 1
	_shift_left = 0.0
	flipped_time = 0.0
	reset_physics_interpolation()


func grounded_wheels() -> int:
	var count := 0
	for w in wheels:
		count += int(w.touching)
	return count


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if ground == null:
		return
	var dt := state.step
	var body := state.transform
	var forward := -body.basis.z
	speed = state.linear_velocity.dot(forward)
	_read_pedals()
	_steer(state, dt)
	var touching := 0
	for w in wheels:
		_probe(w, state)
		touching += int(w.touching)
	_suspend(state)
	_shift(dt)
	_drive(state, dt)
	state.apply_central_force(
		-state.linear_velocity * state.linear_velocity.length() * tuning.air_drag
	)
	if touching == 0:
		_fly(state, dt)
	else:
		air_time = 0.0
		var spin := state.angular_velocity.dot(body.basis.y)
		state.apply_torque(-body.basis.y * spin * tuning.yaw_calm * tuning.inertia.y)
		_hold(state, touching)
	var is_flipped := body.basis.y.y < 0.35 and state.linear_velocity.length() < 2.5
	flipped_time = flipped_time + dt if is_flipped else 0.0
	var jolt := (state.linear_velocity - _old_velocity).length()
	if jolt > 1.2 and touching < 4:
		bumped.emit(jolt)
	_old_velocity = state.linear_velocity


## The brake pedal reverses once the vehicle stands; the gas pedal brakes a backward roll.
func _read_pedals() -> void:
	var is_back := gear < 0
	if is_back:
		if throttle > 0.05 and speed > -1.0:
			_set_gear(1)
	elif brake > 0.05 and throttle < 0.05 and speed < 0.8 and handbrake < 0.5:
		_set_gear(-1)
	_gas = brake if is_back else throttle
	_stop = throttle if is_back else brake


func _steer(state: PhysicsDirectBodyState3D, dt: float) -> void:
	var quick := clampf(absf(speed) / tuning.steer_fast_speed, 0.0, 1.0)
	var lock := deg_to_rad(lerpf(tuning.steer_slow, tuning.steer_fast, sqrt(quick)))
	var target := steering * lock
	var side := state.linear_velocity.dot(state.transform.basis.x)
	if speed > 3.0:
		target += atan2(side, speed) * tuning.counter_steer * clampf((speed - 3.0) / 5.0, 0.0, 1.0)
	var limit := deg_to_rad(tuning.steer_slow)
	target = clampf(target, -limit, limit)
	var is_returning := absf(target) < absf(steer_angle) or target * steer_angle < 0.0
	var rate := tuning.steer_return if is_returning else tuning.steer_speed
	steer_angle = move_toward(steer_angle, target, rate * limit * dt)


## Finds what is under the wheel: the height map, or a rock standing on it.
func _probe(w: Wheel, state: PhysicsDirectBodyState3D) -> void:
	var body := state.transform
	var up := body.basis.y
	var droop := body * (w.rest - Vector3(0.0, w.sag, 0.0))
	var along := -body.basis.z
	w.steer = steer_angle if w.front else 0.0
	var reach := w.radius * 0.55
	var short := sqrt(w.radius * w.radius - reach * reach)
	w.surface.blend(ground.loose, ground.hard, ground.hardness(droop.x, droop.z))
	var wave := TAU / w.surface.bump_length
	var lift := (
		w.surface.bump
		* sin((droop.x + droop.z * 0.6) * wave)
		* sin((droop.z - droop.x * 0.45) * wave * 0.83)
	)
	lift -= w.surface.sink
	var best := -INF
	var normal := Vector3.ZERO
	for i in 3:
		var p := droop + along * (reach * (i - 1))
		ground.sample(p.x, p.z)
		normal += ground.up
		var gap := (p.y - ground.y - lift) * ground.up.y
		var press := (w.radius if i == 1 else short) - gap
		best = maxf(best, press / maxf(ground.up.dot(up), 0.35))
	w.normal = normal.normalized()
	w.on_rock = false
	best = maxf(best, _probe_rock(w, state, droop, up, best))
	w.touching = best > 0.0 and w.normal.dot(up) > 0.2
	w.compression = clampf(best, 0.0, tuning.travel + 0.05) if w.touching else 0.0
	if not w.touching:
		return
	var over := maxf(best - w.compression, 0.0)
	w.point = droop + up * (w.compression + over) - w.normal * w.radius
	w.velocity = _velocity_at(state, w.point)


## Rolls a ball of the wheel's size down onto the rocks; returns how far they push it up.
func _probe_rock(
	w: Wheel, state: PhysicsDirectBodyState3D, droop: Vector3, up: Vector3, best: float
) -> float:
	var space := state.get_space_state()
	var way := -up * tuning.travel
	_ball.radius = w.radius
	_touch.transform = Transform3D(Basis.IDENTITY, droop - way)
	_touch.motion = way
	var part := space.cast_motion(_touch)
	if part.is_empty() or part[1] >= 1.0:
		return -INF
	var press := tuning.travel * (1.0 - part[1])
	if press <= best:
		return -INF
	_touch.transform.origin += way * part[1]
	_touch.motion = Vector3.ZERO
	var hit := space.get_rest_info(_touch)
	if hit.is_empty() or hit["normal"].dot(up) < 0.4:
		return -INF
	w.normal = hit["normal"]
	w.on_rock = true
	w.surface.blend(ground.rock, ground.rock, 0.0)
	return press


func _velocity_at(state: PhysicsDirectBodyState3D, at: Vector3) -> Vector3:
	var arm := at - state.transform * center_of_mass
	return state.linear_velocity + state.angular_velocity.cross(arm)


func _suspend(state: PhysicsDirectBodyState3D) -> void:
	for i in wheels.size():
		var w := wheels[i]
		if not w.touching:
			w.load = 0.0
			continue
		var pushing := -w.velocity.dot(w.normal)
		var push := w.spring * w.compression
		push += pushing * (w.damping_bump if pushing > 0.0 else w.damping_rebound)
		var other := _across(i)
		var bar := tuning.anti_roll_front if w.front else tuning.anti_roll_rear
		push += (w.compression - other.compression) * w.spring * bar
		var stop := w.compression - tuning.travel * 0.86
		if stop > 0.0:
			push += stop * tuning.bump_stop * 1000.0 + pushing * w.damping_rebound * 2.5
		w.load = clampf(push, 0.0, w.static_load * 14.0)
		state.apply_force(w.normal * w.load, w.point - state.transform.origin)


func _across(index: int) -> Wheel:
	for w in wheels:
		if w.front == wheels[index].front and w != wheels[index]:
			return w
	return wheels[index]


func _set_gear(wanted: int) -> void:
	if wanted == _gear_wanted:
		return
	_gear_wanted = wanted
	_shift_left = tuning.shift_time
	if signi(wanted) != signi(gear):
		gear = wanted


func _ratio(index: int) -> float:
	return -tuning.reverse_gear if index < 0 else tuning.gears[maxi(index, 1) - 1]


func _shift(dt: float) -> void:
	if _shift_left > 0.0:
		_shift_left -= dt
		if _shift_left <= 0.0:
			gear = _gear_wanted
		return
	if gear < 0:
		return
	var to_rpm := 60.0 / TAU / wheels[-1].radius
	var road := absf(speed) * _ratio(gear) * to_rpm
	_over_rev = _over_rev + dt if rpm > tuning.redline_rpm * 0.96 else 0.0
	var ripe := tuning.redline_rpm * lerpf(0.55, 0.88, _gas)
	if gear < tuning.gears.size() and (road > ripe or (_over_rev > 0.5 and speed > 4.0)):
		_over_rev = 0.0
		_set_gear(gear + 1)
	elif gear > 1:
		var lower := absf(speed) * _ratio(gear - 1) * to_rpm
		if lower < tuning.redline_rpm * lerpf(0.38, 0.62, _gas):
			_set_gear(gear - 1)


func _drive(state: PhysicsDirectBodyState3D, dt: float) -> void:
	var ratio := _ratio(gear)
	var rear_spin := 0.0
	var driven := 0
	for w in wheels:
		if not w.front or tuning.front_drive > 0.0:
			rear_spin += w.spin
			driven += 1
	rear_spin /= maxi(driven, 1)
	var from_wheels := rear_spin * ratio * 60.0 / TAU
	var launch := lerpf(tuning.idle_rpm, tuning.torque_rpm * 0.8, _gas)
	var target := maxf(from_wheels, launch if absi(gear) == 1 else tuning.idle_rpm)
	if _shift_left > 0.0:
		target = lerpf(rpm, tuning.idle_rpm, 0.1)
	rpm = lerpf(rpm, minf(target, tuning.redline_rpm * 1.02), 1.0 - exp(-dt * 26.0))
	var torque := 0.0
	if _shift_left <= 0.0:
		var span := (rpm - tuning.torque_rpm) / tuning.redline_rpm
		torque = tuning.torque * maxf(1.0 - 1.9 * span * span, 0.0) * _gas
		torque *= 1.0 - tuning.traction_help * _wheelspin()
		if from_wheels > tuning.redline_rpm:
			torque = 0.0
		if from_wheels > tuning.idle_rpm:
			torque -= tuning.engine_brake * (1.0 - _gas) * from_wheels / tuning.redline_rpm
	engine_load = _gas if _shift_left <= 0.0 else 0.0
	for w in wheels:
		var share := (tuning.front_drive if w.front else 1.0 - tuning.front_drive) * 0.5
		var carried := tuning.wheel_inertia + tuning.flywheel * ratio * ratio * share
		var stop := _stop * (tuning.brake_front if w.front else tuning.brake_rear)
		if not w.front:
			stop += handbrake * tuning.handbrake
		_roll(w, state, dt, torque * ratio * share, stop, carried)
	_lock_axle(false)
	if tuning.front_drive > 0.0:
		_lock_axle(true)
	for w in wheels:
		w.angle = wrapf(w.angle + w.spin * dt, 0.0, TAU)


## 0 while the driven wheels bite, 1 when they spin far past the best slip.
func _wheelspin() -> float:
	var worst := 0.0
	for w in wheels:
		if w.touching and (not w.front or tuning.front_drive > 0.0):
			worst = maxf(worst, w.slip)
	return clampf((worst - 1.1) / 1.6, 0.0, 1.0) * (1.0 - handbrake)


func _lock_axle(front: bool) -> void:
	var sum := 0.0
	for w in wheels:
		sum += w.spin * 0.5 if w.front == front else 0.0
	for w in wheels:
		if w.front == front:
			w.spin = lerpf(w.spin, sum, tuning.differential_lock * 0.5)


## Turns the wheel and grips the ground. Spin is solved implicitly: a light wheel on a stiff tyre
## would otherwise ring at any sane time step.
func _roll(
	w: Wheel, state: PhysicsDirectBodyState3D, dt: float, torque: float, stop: float, carried: float
) -> void:
	w.force = Vector3.ZERO
	if not w.touching or w.load <= 0.0:
		w.slip = 0.0
		w.scrub = 0.0
		w.spin += torque / carried * dt
		w.spin = move_toward(w.spin, 0.0, (stop / carried + 0.6) * dt)
		return
	var basis_now := state.transform.basis
	var ahead := -basis_now.z.rotated(basis_now.y, -w.steer)
	ahead = (ahead - w.normal * ahead.dot(w.normal)).normalized()
	var right := ahead.cross(w.normal)
	var along := w.velocity.dot(ahead)
	var across := w.velocity.dot(right)
	var on := w.surface
	var grip := on.grip * (tuning.grip_front if w.front else tuning.grip_rear)
	grip *= clampf(1.08 - 0.08 * w.load / w.static_load, 0.7, 1.05)
	var most := grip * w.load
	var base := maxf(absf(along), SOFT_SPEED)
	var side_slip := across / base / on.peak_angle
	var stiff := 0.0
	var spin := w.spin
	for i in 3:
		var spin_slip := (spin * w.radius - along) / base / on.peak_spin
		w.slip = sqrt(spin_slip * spin_slip + side_slip * side_slip)
		stiff = most * _curve(w.slip, on.slide) / maxf(w.slip, 0.001)
		var hold := stiff / (base * on.peak_spin)
		var weight := carried + dt * hold * w.radius * w.radius
		spin = (carried * w.spin + dt * (torque + hold * w.radius * along)) / weight
		spin = move_toward(spin, 0.0, dt * stop / weight)
	w.spin = spin
	var drag := on.rolling + on.rolling_speed * absf(along)
	var push := stiff * (spin * w.radius - along) / (base * on.peak_spin)
	push -= w.load * drag * clampf(along / 0.8, -1.0, 1.0)
	var pull := -stiff * side_slip
	w.scrub = Vector2(spin * w.radius - along, across).length()
	w.force = ahead * push + right * pull
	var arm := w.point - state.transform.origin
	state.apply_force(ahead * push, arm)
	var centre := state.transform * center_of_mass
	var rise := (centre - w.point).dot(basis_now.y) * tuning.roll_resistance
	state.apply_force(right * pull, arm + basis_now.y * rise)


## Grip over slip: 0…1 up to the peak, then down to the sliding share.
func _curve(slip: float, slide: float) -> float:
	if slip < 1.0:
		return slip * (2.0 - slip)
	return slide + (1.0 - slide) / (1.0 + (slip - 1.0) * 0.8)


func _fly(state: PhysicsDirectBodyState3D, dt: float) -> void:
	air_time += dt
	var axes := state.transform.basis
	var pitch := (throttle - brake) * tuning.air_pitch
	var turn := axes.x * pitch - (axes.z + axes.y * 0.4) * steering * tuning.air_roll
	var path := state.linear_velocity
	var level := axes.y.cross(Vector3.UP)
	if path.length() > 6.0:
		var nose := -axes.z
		level = level * 0.6 + nose.cross(path.normalized()) * 0.5
	turn += level * tuning.air_level - state.angular_velocity * tuning.air_calm
	state.apply_torque(axes * (tuning.inertia * (axes.transposed() * turn)))


## A parked vehicle stays put on a slope instead of creeping.
func _hold(state: PhysicsDirectBodyState3D, touching: int) -> void:
	if _gas > 0.02 or state.linear_velocity.length() > HOLD_SPEED or touching < 3:
		return
	var up := state.transform.basis.y
	var slide := state.linear_velocity - up * state.linear_velocity.dot(up)
	var pull := state.total_gravity - up * state.total_gravity.dot(up)
	state.apply_central_force((-(slide / state.step) * 0.5 - pull).limit_length(6.0) * mass)
