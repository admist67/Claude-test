class_name SawPole
extends Node3D
## A pole of tubes that slide out of each other with a little saw at its end. It points at the cut
## and slides out until the saw is there.

## Metres in front of the hands where the bar is when the pole is pushed together, how far it slides
## out and how fast.
const SHORT := 1.57
const LONGEST := 4.4
const SLIDES := 5.5
## In front of the eyes: where the hands hold it, and where it points while it only runs.
const HOLD := Vector3(0.20, -0.36, -0.06)
const REST := Vector3(-0.06, 0.02, -1.6)
## Where its axis runs through the model of the saw.
const AXIS := Vector3(0.083, -0.022, 0.0)
## The left hand lets go of the handle of the saw and takes the grip on the pole.
const GRIP := Vector3(0.083, -0.022, -0.42)
const HANDLE := Vector3(-0.024, 0.158, 0.0)
## So near to the cut the saw is at work.
const NEAR := 0.14

## Whether the little saw has got to what it was pointed at.
var arrived := false

var _way := (REST - HOLD).normalized()
var _out := 0.0
var _back := 0.0

@onready var _tubes: Array[Node3D] = [$pole_1, $pole_2, $pole_3, $pole_4]
@onready var _head: Node3D = $pole_head
@onready var _head_at := _head.position.z


## What carries the left hand from the handle of the saw to the grip on the pole.
static func left_hand() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5), GRIP).translated_local(-HANDLE)


static func left_arm() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.25), GRIP + Vector3(-0.03, 0.02, 0.05))


func push_together() -> void:
	_out = 0.0
	_way = (REST - HOLD).normalized()


## `target` is where it should cut, in front of the eyes, or null.
func point_at(target: Variant, tilt: float, delta: float) -> void:
	var wanted: Vector3 = ((target if target != null else REST) as Vector3) - HOLD
	var way := wanted.normalized()
	_way = _way.slerp(way, 1.0 - exp(-10.0 * delta)).normalized()
	var far := wanted.length() - SHORT if target != null else 0.0
	_out = move_toward(_out, clampf(far, 0.0, LONGEST), delta * SLIDES)
	_back = lerpf(_back, clampf(-far, 0.0, 0.8), 1.0 - exp(-10.0 * delta))
	arrived = target != null and far - _out < NEAR and _way.angle_to(way) < 0.05
	for i in _tubes.size():
		_tubes[i].position.z = -_out * (i + 1) / _tubes.size()
	_head.position.z = _head_at - _out
	_head.basis = Basis(Vector3.BACK, tilt)


## Where the saw is that the pole is clamped to.
func held() -> Transform3D:
	var turned := Basis.looking_at(_way)
	return Transform3D(turned, HOLD - _way * _back - turned * AXIS)
