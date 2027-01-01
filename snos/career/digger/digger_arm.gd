class_name DiggerArm
extends RefCounted
## The joints of the excavator: how far each is turned, how fast it moves and which way they have
## to turn for the teeth of the bucket to come to a place.

## Pins as art/digger.py has them, metres: the ring above the
## ground, the foot of the boom from its middle (right, up, forwards), the
## boom and the stick from pin to pin, the teeth from the pin of the bucket.
const RING := 0.96
const FOOT := Vector3(0.16, 0.62, 0.62)
const BOOM := 4.05
const STICK := 2.05
const TEETH := 1.12
## Which way the teeth are from that pin when the bucket points forward, degrees.
const TEETH_AT := -44.0
## Without a bucket the end of the stick strikes, so much beyond its pin.
const STUMP := 0.12
## How far the joints turn, degrees: boom, stick and bucket, each against what holds it.
const LEAST := Vector3(-22, -152, -135)
const MOST := Vector3(66, -24, 42)
## Degrees per second, and what they gain in a second.
const FASTEST := Vector3(74, 120, 190)
const GAINS := Vector3(420, 640, 1100)
## Radians for the house; a tied arm is swung faster, the whole machine is the club then.
const SWING := 2.0
const SWING_GAIN := 7.0
const SPIN := 2.6
## Close to where they go the joints slow down, in shares of a second.
const SOFT := 0.09
## Held like this it is out of the way: the elbow high up, the bucket under it.
const CARRIED := Vector3(61, -139, -40)

## Radians between the house and the tracks, and its speed.
var house := 0.0
var spin := 0.0
## Degrees of the boom, the stick and the bucket.
var joints := CARRIED
var has_bucket := true
## It has no strength, so a chain holds it.
var tied := false

var _speed := Vector3.ZERO


## How far the teeth or the end of the stick are from the pin they turn about.
func _tip() -> float:
	return TEETH if has_bucket else STUMP


func longest() -> float:
	return BOOM + STICK + _tip() - 0.12


## Angles that bring the teeth to a place: metres forwards from the middle of the ring and above it.
func reach_for(ahead: float, above: float) -> Vector3:
	var goal := Vector2(ahead - FOOT.z, above - FOOT.y)
	goal = goal.limit_length(longest())
	# Low down they point at the ground, high up at the ceiling.
	var points := remap(goal.y, -1.4, 4.5, -72.0, 28.0)
	var away := clampf(points, -80.0, 35.0)
	var wrist := goal - Vector2.from_angle(deg_to_rad(away)) * _tip()
	var far := clampf(wrist.length(), BOOM - STICK + 0.35, BOOM + STICK - 0.02)
	var at := atan2(wrist.y, wrist.x)
	var lift := acos((BOOM * BOOM + far * far - STICK * STICK) / (2.0 * BOOM * far))
	var bend := acos((BOOM * BOOM + STICK * STICK - far * far) / (2.0 * BOOM * STICK))
	var boom := clampf(rad_to_deg(at + lift), LEAST.x, MOST.x)
	var stick := clampf(rad_to_deg(bend) - 180.0, LEAST.y, MOST.y)
	var bucket := clampf(away - (TEETH_AT if has_bucket else 0.0) - boom - stick, LEAST.z, MOST.z)
	return Vector3(boom, stick, bucket)


## The next angles on the way there, without taking them yet: whoever asks finds out first whether
## something is in the way.
func next(goal: Vector3, delta: float) -> Vector3:
	var turned := joints
	for axis in 3:
		var left := goal[axis] - joints[axis]
		var wanted := clampf(left / SOFT, -FASTEST[axis], FASTEST[axis])
		_speed[axis] = move_toward(_speed[axis], wanted, GAINS[axis] * delta)
		turned[axis] += clampf(_speed[axis] * delta, -absf(left), absf(left))
	return turned


## The same for the house; `left` are the radians that it still has to turn.
func next_house(left: float, delta: float) -> float:
	var wanted := clampf(left / 0.16, -SWING, SWING)
	spin = move_toward(spin, wanted, SWING_GAIN * delta)
	return house + clampf(spin * delta, -absf(left), absf(left))


func whirl(way: float, delta: float) -> float:
	spin = move_toward(spin, SPIN * way, SPIN * 1.6 * delta)
	return house + spin * delta


func halt() -> void:
	_speed = Vector3.ZERO


## 0 … 1: how hard the pumps work.
func effort() -> float:
	var moves := 0.0
	for axis in 3:
		moves = maxf(moves, absf(_speed[axis]) / FASTEST[axis])
	return clampf(moves + absf(spin) / SWING * 0.6, 0.0, 1.0)


## Where the house, the boom, the stick and the bucket are with these angles, in the space of the
## machine.
static func frames(turned: float, angles: Vector3) -> Array[Transform3D]:
	var ring := Transform3D(Basis(Vector3.UP, turned), Vector3(0, RING, 0))
	var boom := ring * _bent(angles.x, Vector3(FOOT.x, FOOT.y, -FOOT.z))
	var stick := boom * _bent(angles.y, Vector3(0, 0.02, -BOOM))
	return [ring, boom, stick, stick * _bent(angles.z, Vector3(0, 0, -STICK))]


static func _bent(degrees: float, at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(degrees)), at)


func pose() -> Vector4:
	return Vector4(rad_to_deg(house), joints.x, joints.y, joints.z)
