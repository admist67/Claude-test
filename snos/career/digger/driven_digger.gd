class_name DrivenDigger
extends Node3D
## The excavator as one drives it. Only mended parts work: the engine turns the house, the tracks
## carry it about, the boom obeys, the bucket makes wide holes and the blade clears the way. It
## moves as a body without weight of its own: nothing throws it over, and what stands in its way
## stops it until it breaks.

## A blow has landed here, so hard: 0 … 1.
signal landed(at: Vector3, power: float)

const MASS := 21000.0
## Metres per second, radians per second, and what it gains and loses in a second.
const SPEED := 3.3
const BACK_SPEED := 2.4
const TURNS := 1.25
const GAINS := 3.0
const BRAKES := 7.0
const TURN_GAINS := 4.5
## Turned away farther than the first it drives backwards, until it is closer than the second.
const BACK_FROM := deg_to_rad(125.0)
const BACK_TO := deg_to_rad(95.0)
## Of the joules of the moving machine so many go into the wall, and the engine pushes with so many
## a second: without a blade and with one.
const RAMS := 0.16
const RAMS_MOST := 34000.0
const PUSHES: Array[float] = [20000.0, 42000.0]
const RAM_REACH: Array[float] = [0.85, 1.3]
## Kilograms of rubble it still pushes at full speed.
const SHOVES: Array[float] = [5000.0, 14000.0]
## Of the arm: the weight that strikes, its strength and how wide a hole it makes, as a mere stick
## and with the bucket.
const ARM_MASS := 2600.0
const ARM_LEAST := 9000.0
const ARM_MOST := 42000.0
const ARM_PUSHES: Array[float] = [26000.0, 52000.0]
const ARM_REACH: Array[float] = [0.75, 1.2]
## A tied arm strikes with the whole house behind it.
const CLUB := 15000.0
const CLUB_REACH := 0.95
const CRUSHES := 700.0
const CRUSH_EVERY := 6
## Boxes of the hull below the ring: middle and half of the size. They begin above what it climbs.
const HULL_AT := Vector3(0, 0.76, 0)
const HULL := Vector3(1.26, 0.24, 1.84)
const BLADE_AHEAD := 0.58
## Limb -> the boxes it is made of: its place in DiggerArm.frames(), how far it is tilted, its middle
## and half of its size.
const LIMBS: Array[Array] = [
	[0, 0.0, Vector3(-0.10, 1.15, 0.51), Vector3(1.28, 0.98, 1.74)],
	[1, 19.0, Vector3(0, 0.42, -0.95), Vector3(0.20, 0.26, 1.10)],
	[1, -17.4, Vector3(0, 0.40, -3.0), Vector3(0.20, 0.24, 1.18)],
	[2, 0.0, Vector3(0, 0.08, -0.78), Vector3(0.19, 0.25, 1.37)],
	[3, 0.0, Vector3(0, -0.20, -0.46), Vector3(0.46, 0.60, 0.56)],
]
## The shell of the bucket for what lies in it: middle, tilt and half of the size of every plate.
const SHELL: Array[Array] = [
	[Vector3(0, 0.38, -0.42), -6.0, Vector3(0.45, 0.04, 0.44)],
	[Vector3(0, -0.10, -0.96), 82.0, Vector3(0.45, 0.04, 0.44)],
	[Vector3(-0.44, -0.10, -0.50), 0.0, Vector3(0.03, 0.46, 0.44)],
	[Vector3(0.44, -0.10, -0.50), 0.0, Vector3(0.03, 0.46, 0.44)],
]

## Where to go, in the world and up to 1 long; which way the driver looks; where the teeth have to
## go, if anywhere.
var wish := Vector3.ZERO
var look := 0.0
var goal := Vector3.INF
var manned := false
## The bodies of the machine.
var known: Array[RID] = []

var arm := DiggerArm.new()

var _site: Worksite
var _borders := Rect2()
var _mended: Array[StringName] = []
var _model := DiggerModel.new()
var _feet := DiggerFeet.new()
var _force: DiggerForce
var _bodies: Array[AnimatableBody3D] = []
var _home := Transform3D.IDENTITY
var _speed := 0.0
var _turning := 0.0
var _backwards := false
var _whirl := 1.0
var _load := 0.0
## Kilograms of rubble before it.
var _heap := 0.0
var _ticks := 0


func _init(site: Worksite, mended: Array[StringName], borders: Rect2) -> void:
	_site = site
	_mended = mended
	_borders = borders
	name = "Digger"
	_force = DiggerForce.new(site)
	add_child(_model)
	_model.set_going(mended)
	arm.has_bucket = &"bucket" in mended
	arm.tied = not &"boom" in mended
	if arm.tied:
		arm.joints = Vector3(DiggerModel.TIED.y, DiggerModel.TIED.z, DiggerModel.TIED.w)


func _ready() -> void:
	_make_bodies()
	_force.known = known
	add_child(DiggerVoice.new(self))
	_show_pose()


func site() -> Worksite:
	return _site


## What tells when a blow begins.
func force() -> DiggerForce:
	return _force


func has(part: StringName) -> bool:
	return part in _mended


## Puts it somewhere for good: it comes back here with the rest of the map.
func park(at: Transform3D) -> void:
	_home = at
	go_home()


func go_home() -> void:
	global_transform = _home
	wish = Vector3.ZERO
	goal = Vector3.INF
	look = _home.basis.get_euler().y
	_speed = 0.0
	_turning = 0.0
	arm.house = 0.0
	arm.spin = 0.0
	arm.halt()
	if not arm.tied:
		arm.joints = DiggerArm.CARRIED
	_show_pose()
	reset_physics_interpolation()


## Metres per second over the ground, the way the tracks point.
func speed() -> float:
	return _speed


func turning() -> float:
	return _turning


## 0 … 1: how hard the engine works.
func effort() -> float:
	var drives := maxf(absf(_speed) / SPEED, absf(_turning) / TURNS)
	return clampf(maxf(_load, maxf(drives * 0.7, arm.effort() * 0.8)), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_ticks += 1
	_force.tick(delta)
	_load = move_toward(_load, 0.0, delta * 3.0)
	if not manned and _speed == 0.0:
		if _ticks % 10 == 0:
			_settle(global_transform, delta * 10.0)
		return
	_drive(delta)
	_work(delta)


# ---------------------------------------------------------------- tracks


func _drive(delta: float) -> void:
	_steer(delta)
	var from := global_transform
	var to := _ahead(from, _speed * delta, _turning * delta)
	if _speed or _turning:
		var met := _meets_ground(from, to)
		if met and absf(_speed) > 0.05 and absf(_turning) > 0.05:
			var straight := _ahead(from, _speed * delta, 0.0)
			var left := _meets_ground(from, straight)
			if left.is_empty():
				to = straight
				_turning = 0.0
				met = left
		if met:
			_ram(met, delta)
			to = from
		else:
			_clear_way(from, to, delta)
	_settle(to, delta)
	_model.roll(
		(_speed - _turning * DiggerModel.GAUGE) * delta,
		(_speed + _turning * DiggerModel.GAUGE) * delta
	)


func _steer(delta: float) -> void:
	var pace := 0.0
	var turn := 0.0
	var wants := minf(wish.length(), 1.0) if manned and has(&"track") else 0.0
	if wants > 0.1:
		var ahead := -global_basis.z * Vector3(1, 0, 1)
		var away := ahead.signed_angle_to(wish, Vector3.UP)
		_backwards = absf(away) > (BACK_TO if _backwards else BACK_FROM)
		var left := wrapf(away + PI, -PI, PI) if _backwards else away
		turn = clampf(left / 0.3, -TURNS, TURNS)
		pace = (-BACK_SPEED if _backwards else SPEED) * wants * pow(maxf(cos(left), 0.0), 2.0)
		pace *= _easier()
	var slows := absf(pace) < absf(_speed) or pace * _speed < 0.0
	_speed = move_toward(_speed, pace, (BRAKES if slows else GAINS) * delta)
	_turning = move_toward(_turning, turn, TURN_GAINS * delta)


func _easier() -> float:
	var most := SHOVES[int(has(&"blade"))]
	return clampf(1.0 - (_heap - most) / most, 0.2, 1.0)


func _ahead(from: Transform3D, metres: float, angle: float) -> Transform3D:
	var flat := (-from.basis.z * Vector3(1, 0, 1)).normalized()
	var to := Transform3D(Basis(Vector3.UP, angle) * from.basis, from.origin + flat * metres)
	if _borders.has_area():
		to.origin.x = clampf(to.origin.x, _borders.position.x, _borders.end.x)
		to.origin.z = clampf(to.origin.z, _borders.position.y, _borders.end.y)
	return to


func _hull() -> Array[Vector3]:
	if not has(&"blade"):
		return [HULL_AT, HULL]
	var half := BLADE_AHEAD * 0.5
	return [HULL_AT + Vector3(0, 0, -half), HULL + Vector3(0.03, 0, half)]


## Everything solid that hull and arm would be pushed into.
func _meets_ground(from: Transform3D, to: Transform3D) -> Array[Dictionary]:
	var hull := _hull()
	var at := Transform3D(Basis.IDENTITY, hull[0])
	var met := _force.meets(hull[1], from * at, to * at)
	met.append_array(_limbs_meet(from, to, arm.house, arm.joints, arm.house, arm.joints))
	return met


func _ram(met: Array[Dictionary], delta: float) -> void:
	var fast := maxf(absf(_speed), absf(_turning) * 1.5)
	var blade := int(has(&"blade"))
	var swing := clampf(0.5 * MASS * fast * fast * RAMS, 0.0, RAMS_MOST)
	var hit := _force.press(met, swing, PUSHES[blade], RAM_REACH[blade], fast, delta)
	_load = 1.0
	_speed = move_toward(_speed, 0.0, absf(_speed) * (0.5 if hit else delta * 6.0))
	_turning *= 0.5
	if hit:
		_tell(met[0], swing / RAMS_MOST)


func _clear_way(from: Transform3D, to: Transform3D, delta: float) -> void:
	if _ticks % 2 == 0:
		var hull := _hull()
		var at := Transform3D(Basis.IDENTITY, hull[0] + Vector3.UP * 0.1)
		var half := hull[1] + Vector3(0.1, 0.3, 0.12)
		_heap = _force.sweep(half, from * at, to * at, delta)
	if absf(_speed) > 0.3 and _ticks % CRUSH_EVERY == 0:
		_force.crush(_feet.touched, CRUSHES)


func _settle(to: Transform3D, delta: float) -> void:
	var space := get_world_3d().direct_space_state
	global_transform = _feet.settle(space, global_transform, to, known, delta)
	_move_bodies()


# ---------------------------------------------------------------- house and arm


func _work(delta: float) -> void:
	var house := arm.house
	var joints := arm.joints
	if arm.tied and goal != Vector3.INF:
		house = arm.whirl(_whirl, delta)
	elif manned:
		house = arm.next_house(_left_to_turn(), delta)
	if not arm.tied:
		joints = arm.next(_wanted_pose(), delta)
	if is_equal_approx(house, arm.house) and joints.is_equal_approx(arm.joints):
		return
	var here := global_transform
	var met := _limbs_meet(here, here, arm.house, arm.joints, house, joints)
	if met:
		# One of the two may still be free to go.
		if _limbs_meet(here, here, arm.house, arm.joints, arm.house, joints).is_empty():
			arm.joints = joints
		elif _limbs_meet(here, here, arm.house, arm.joints, house, arm.joints).is_empty():
			arm.house = house
		_hit_with_arm(met, delta)
	else:
		_sweep_with_arm(house, joints, delta)
		arm.house = wrapf(house, -PI, PI)
		arm.joints = joints
	_show_pose()


## Radians. The arm is not in the middle of the house, so it turns a little farther.
func _left_to_turn() -> float:
	var heading := look
	if goal != Vector3.INF:
		var away := (goal - global_position) * Vector3(1, 0, 1)
		var far := maxf(away.length(), 1.5)
		heading = atan2(-away.x, -away.z) + asin(DiggerArm.FOOT.x / far)
	return wrapf(heading - global_basis.get_euler().y - arm.house, -PI, PI)


func _wanted_pose() -> Vector3:
	if goal == Vector3.INF:
		return DiggerArm.CARRIED
	var home := global_transform.affine_inverse() * goal
	var ahead := Vector2(home.x, home.z).length()
	var wanted := arm.reach_for(ahead, maxf(home.y, 0.02) - DiggerArm.RING)
	# First it turns there, then it stretches out.
	var aside := absf(_left_to_turn())
	return DiggerArm.CARRIED.lerp(wanted, clampf(1.3 - aside * 1.6, 0.0, 1.0))


func _limbs_meet(
	from: Transform3D,
	to: Transform3D,
	house: float,
	joints: Vector3,
	next_house: float,
	next_joints: Vector3
) -> Array[Dictionary]:
	var was := DiggerArm.frames(house, joints)
	var will := DiggerArm.frames(next_house, next_joints)
	var met: Array[Dictionary] = []
	for limb in LIMBS:
		if limb[0] == 3 and not arm.has_bucket:
			continue
		var at := _tilted(limb[1], limb[2])
		met.append_array(_force.meets(limb[3], from * was[limb[0]] * at, to * will[limb[0]] * at))
	return met


static func _tilted(degrees: float, at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(degrees)), at)


func _hit_with_arm(met: Array[Dictionary], delta: float) -> void:
	var fast := 0.0
	for hit in met:
		fast = maxf(fast, hit.moved / delta)
	var full := int(arm.has_bucket)
	var swing := clampf(0.5 * ARM_MASS * fast * fast, ARM_LEAST, ARM_MOST)
	var engine := ARM_PUSHES[full]
	var reach := ARM_REACH[full]
	if arm.tied:
		swing = CLUB * clampf(absf(arm.spin) / DiggerArm.SPIN, 0.2, 1.0)
		engine = ARM_PUSHES[0]
		reach = CLUB_REACH
	var hit := _force.press(met, swing, engine, reach, minf(fast, 3.5), delta)
	_load = 1.0
	arm.halt()
	arm.spin *= 0.55 if hit else 1.0 - minf(delta * 8.0, 1.0)
	if hit:
		_tell(met[0], swing / ARM_MOST)


func _sweep_with_arm(house: float, joints: Vector3, delta: float) -> void:
	var was := DiggerArm.frames(arm.house, arm.joints)
	var will := DiggerArm.frames(house, joints)
	for limb in LIMBS:
		# Every box has its turn: what lies loose does not hurry.
		if (limb[0] == 3 and not arm.has_bucket) or (_ticks + limb[0]) % 2:
			continue
		var at := _tilted(limb[1], limb[2])
		var half: Vector3 = limb[3] + Vector3.ONE * 0.1
		_force.sweep(
			half, global_transform * was[limb[0]] * at, global_transform * will[limb[0]] * at, delta
		)


func _tell(hit: Dictionary, power: float) -> void:
	landed.emit(hit.position, clampf(power, 0.15, 1.0))


# ---------------------------------------------------------------- looks and bodies


func _show_pose() -> void:
	_model.pose(arm.pose())
	_move_bodies()


## What debris lies on and what one runs into. They go where the limbs are and push whatever is loose.
func _make_bodies() -> void:
	for limb in 5:
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.top_level = true
		body.collision_layer = Demolition.GROUND_LAYER
		body.collision_mask = 0
		add_child(body)
		_bodies.append(body)
		known.append(body.get_rid())
	_add_box(0, Vector3(0, 0.66, 0), 0.0, Vector3(1.25, 0.29, 1.8))
	if has(&"blade"):
		_add_box(0, Vector3(0, 0.40, -2.24), 0.0, Vector3(1.28, 0.27, 0.10))
	for limb in LIMBS:
		if limb[0] < 3:
			_add_box(limb[0] + 1, limb[2], limb[1], limb[3])
	if arm.has_bucket:
		for plate in SHELL:
			_add_box(4, plate[0], plate[1], plate[2])


func _add_box(body: int, at: Vector3, tilt: float, half: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = half * 2.0
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.transform = _tilted(tilt, at)
	_bodies[body].add_child(shape)


func _move_bodies() -> void:
	if _bodies.is_empty():
		return
	_bodies[0].global_transform = global_transform
	var frames := DiggerArm.frames(arm.house, arm.joints)
	for limb in 4:
		_bodies[limb + 1].global_transform = global_transform * frames[limb]
