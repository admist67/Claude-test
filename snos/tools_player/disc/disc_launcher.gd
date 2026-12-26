extends Gun
## Disc launcher: a wheel whips saw blades out. It turns in the hands, so that the blade meets what
## it is aimed at square to the grain: flat for a tree, on its edge for a log.

const SPEED := 46.0
const FALL := 2.4
## What it throws; the blade on a lead has a pace of its own.
const DISCS: Dictionary[StringName, PackedScene] = {
	&"": preload("res://tools_player/disc/flying_disc.tscn"),
	&"guided": preload("res://tools_player/disc/guided_disc.tscn"),
	&"blasting": preload("res://tools_player/disc/blasting_disc.tscn"),
}
## How far it sees what it is aimed at, and how many ticks pass between two looks.
const SEES := 60.0
const LOOKS := 5
## The part of a pause in which a new blade comes up from the cage.
const EMPTY := 0.42
const LOADED := 0.72
const DEPTH := 0.05
## A led blade flies at a point of the line of sight so many metres ahead of where it is.
const AHEAD := 6.5
## Behind something it goes across rather than on, and this far behind it still belongs there.
const ACROSS := 1.5
const BEHIND := 13.0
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
## What the blade shall be square to: the grain of the wood in the middle of the view.
var _grain := Vector3.UP
## The blade on the lead, as long as it can be led.
var _led: GuidedDisc
## The button has not been let go since the last one flew.
var _spent := false

@onready var _disc: Node3D = $Model/disc
@onready var _wheel: Node3D = $Model/wheel
@onready var _needle: Node3D = $Model/needle
@onready var _seat := _disc.position
@onready var _needle_home := _needle.basis
@onready var _needle_axis := Vector3(0, cos(deg_to_rad(52)), sin(deg_to_rad(52)))
@onready var _arms: Array[Node3D] = [$Model/left_arm, $Model/right_arm]
@onready var _engine: Motor = $Engine
@onready var _eye: Node3D = $Model/Mods/guided/glow
@onready var _insert: Node3D = $Model/Mods/blasting/insert


func fit(modification: StringName) -> void:
	_let_go()
	super(modification)


func put_away() -> void:
	_let_go()
	super()


func press() -> void:
	_spent = false
	super()


func release() -> void:
	_let_go()
	super()


## The ring round the button is the lead that is left.
func waiting() -> float:
	return _led.leash / GuidedDisc.LEASH if _led else super()


func _physics_process(delta: float) -> void:
	if visible:
		_looks += 1
		if _looks % LOOKS == 0:
			_look()
	if mod != &"guided":
		super(delta)
		return
	if _led:
		_lead()
	var held := trigger
	trigger = held and not _spent
	super(delta)
	trigger = held


## Takes the blade to where the player looks: along the line of sight, and to the very point if it
## is ahead of the blade. What it has just passed is left alone, so it goes round a corner; to
## something much nearer it comes back, if it can be seen from here.
func _lead() -> void:
	if not is_instance_valid(_led) or _led.leash <= 0.0:
		_let_go()
		return
	var eyes := player.eyes()
	var way := -eyes.basis.z
	var deep := maxf((_led.global_position - eyes.origin).dot(way), 0.0)
	var far := deep + AHEAD
	var hit := player.aim(SEES)
	if hit:
		var point := eyes.origin.distance_to(hit.position)
		if point > deep:
			far = minf(far, point + 0.3)  # into it, not up to it
		elif point < deep - BEHIND and _sees(eyes.origin, _led.global_position):
			far = point + 0.3
		else:
			far = deep + ACROSS
	_led.target = eyes.origin + way * far
	_led.grain = _grain


func _sees(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | Structure.LAYER)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _let_go() -> void:
	if _led == null:
		return
	if is_instance_valid(_led):
		_led.let_go()
	_led = null
	_since = pause * EMPTY  # the next one comes up only now
	_reloaded = false


func _look() -> void:
	var hit := player.aim(SEES)
	_wanted_tilt = 0.0
	_grain = Vector3.UP
	if hit.is_empty():
		return
	var material := demolition.material_at(hit)
	if material == null or material.chip != &"splinter":
		return
	var along := demolition.grain_at(hit)
	_grain = along
	along -= hit.way * along.dot(hit.way)
	if along.length() < 0.35:
		return
	# The blade has two sides, so half a turn is the same: take the one the hands can do.
	var eyes := player.eyes()
	var tilt := atan2(-along.dot(eyes.basis.x), along.dot(eyes.basis.y))
	_wanted_tilt = wrapf(tilt, -PI * 0.25, PI * 0.75)


func _shoot(from: Vector3, eyes: Transform3D, way: Vector3) -> void:
	_look()
	var fast := GuidedDisc.CRUISE if mod == &"guided" else SPEED
	var target := _target(eyes, way)
	var flight := minf(from.distance_to(target) / fast, 1.2)
	var speed := (target - from).normalized() * fast
	speed.y += 0.5 * FALL * flight
	var disc: FlyingDisc = DISCS[mod].instantiate()
	disc.gravity = FALL
	disc.up = Basis(eyes.basis.z, _wanted_tilt) * eyes.basis.y
	disc.launch(demolition, from, speed)
	_pressure = 0.25
	if disc is GuidedDisc:
		_led = disc
		_led.target = target
		_spent = true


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
	var part := _since / pause if _led == null else 0.0
	_disc.visible = part > EMPTY
	_disc.position = _seat + Vector3.DOWN * DEPTH * (1.0 - smoothstep(EMPTY, LOADED, part))
	_disc.rotate_y(-TURNS * _speed * delta * smoothstep(LOADED, 1.0, part))
	_wheel.rotate_y(WHIPS * _speed * delta)
	_eye.visible = _led != null
	_insert.transform = _disc.transform
	_insert.visible = _disc.visible


func _pose(back: float, down: float) -> Transform3D:
	# It loads itself, so it dips less than a gun that hands reload.
	var pose := super(back, down * 0.35)
	pose.basis = pose.basis * Basis(Vector3.BACK, _tilt)
	for arm in _arms:  # it turns in the hands, the elbows stay down
		arm.basis = Basis(Vector3.BACK, -_tilt * 0.9)
	pose.origin += Vector3(0.03, 0.02, 0.0) * sin(_tilt)
	return pose
