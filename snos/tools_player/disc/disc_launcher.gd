extends Gun
## Disc launcher: a wheel whips saw blades out. It turns in the hands, so that the blade meets what
## it is aimed at square to the grain: flat for a tree, on its edge for a log.

const SPEED := 46.0
const FALL := 2.4
const DISC := preload("res://tools_player/disc/flying_disc.tscn")
## How far it sees what it is aimed at, and how many ticks pass between two looks.
const SEES := 60.0
const LOOKS := 5
## The part of a pause in which a new blade comes up from the cage.
const EMPTY := 0.42
const LOADED := 0.72
const DEPTH := 0.05
## Radians a second: the wheel, and the blade that waits.
const WHIPS := 70.0
const TURNS := 26.0
## The needle: where it stands without pressure, and how far it goes.
const NEEDLE_LOW := -1.9
const NEEDLE_RANGE := 3.4

## 0 is flat, a quarter turn stands on its edge.
var _tilt := 0.0
var _wanted_tilt := 0.0
var _speed := 0.0
var _pressure := 1.0
var _looks := 0

@onready var _disc: Node3D = $Model/disc
@onready var _wheel: Node3D = $Model/wheel
@onready var _needle: Node3D = $Model/needle
@onready var _seat := _disc.position
@onready var _needle_home := _needle.basis
@onready var _needle_axis := Vector3(0, cos(deg_to_rad(52)), sin(deg_to_rad(52)))
@onready var _arms: Array[Node3D] = [$Model/left_arm, $Model/right_arm]
@onready var _engine: Motor = $Engine


func _physics_process(delta: float) -> void:
	if visible:
		_looks += 1
		if _looks % LOOKS == 0:
			_look()
	super(delta)


func _look() -> void:
	var hit := player.aim(SEES)
	_wanted_tilt = 0.0
	if hit.is_empty():
		return
	var material := demolition.material_at(hit)
	if material == null or material.chip != &"splinter":
		return
	var along := demolition.grain_at(hit)
	along -= hit.way * along.dot(hit.way)
	if along.length() < 0.35:
		return
	# The blade has two sides, so half a turn is the same: take the one the hands can do.
	var eyes := player.eyes()
	var tilt := atan2(-along.dot(eyes.basis.x), along.dot(eyes.basis.y))
	_wanted_tilt = wrapf(tilt, -PI * 0.25, PI * 0.75)


func _shoot(from: Vector3, eyes: Transform3D, way: Vector3) -> void:
	_look()
	var target := _target(eyes, way)
	var flight := minf(from.distance_to(target) / SPEED, 1.2)
	var speed := (target - from).normalized() * SPEED
	speed.y += 0.5 * FALL * flight
	var disc: FlyingDisc = DISC.instantiate()
	disc.gravity = FALL
	disc.up = Basis(eyes.basis.z, _wanted_tilt) * eyes.basis.y
	disc.launch(demolition, from, speed)
	_pressure = 0.25


func _flash(at: Vector3, way: Vector3) -> void:
	demolition.fx.muzzle(at, way, shot_sound, 0.0)


func _process(delta: float) -> void:
	_tilt = lerpf(_tilt, _wanted_tilt, 1.0 - exp(-11.0 * delta))
	super(delta)
	_speed = lerpf(_speed, 1.0 if trigger and visible else 0.3, 1.0 - exp(-7.0 * delta))
	_engine.run(lerpf(0.05, 0.30, _speed) if visible else 0.0, lerpf(0.6, 1.25, _speed), delta)
	if not visible:
		return
	_pressure = move_toward(_pressure, 1.0 - 0.06 * _speed, delta / pause * 1.1)
	var shiver := randf_range(-0.03, 0.03) * _speed
	_needle.basis = (
		Basis(_needle_axis, -(NEEDLE_LOW + NEEDLE_RANGE * _pressure + shiver)) * _needle_home
	)
	var part := _since / pause
	_disc.visible = part > EMPTY
	_disc.position = _seat + Vector3.DOWN * DEPTH * (1.0 - smoothstep(EMPTY, LOADED, part))
	_disc.rotate_y(-TURNS * _speed * delta * smoothstep(LOADED, 1.0, part))
	_wheel.rotate_y(WHIPS * _speed * delta)


func _pose(back: float, down: float) -> Transform3D:
	# It loads itself, so it dips less than a gun that hands reload.
	var pose := super(back, down * 0.35)
	pose.basis = pose.basis * Basis(Vector3.BACK, _tilt)
	for arm in _arms:  # it turns in the hands, the elbows stay down
		arm.basis = Basis(Vector3.BACK, -_tilt * 0.9)
	pose.origin += Vector3(0.03, 0.02, 0.0) * sin(_tilt)
	return pose
