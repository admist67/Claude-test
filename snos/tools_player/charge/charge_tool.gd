extends PlayerTool
## Explosives: stick charges to anything, then set them all off with the remote.

signal count_changed(count: int)

const REACH := 3.2
const MOST := 12
const ENERGY := 42000.0
const RADIUS := 2.5
const PUSH := 11.0
## Seconds between two charges of one detonation.
const RIPPLE := 0.09
const HAND := Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.24, -0.27, -0.52))
const REMOTE := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.22, -0.24, -0.46))

var _placed: Array[Node3D] = []
var _riders: Array[Dictionary] = []
var _homes: Array[Transform3D] = []
var _fuse := -1.0
var _wanted := false
var _place_time := 9.0
var _remote_time := 9.0

@onready var _model: Node3D = $Model
@onready var _remote: Node3D = $Remote


func _ready() -> void:
	SurfaceLibrary.dress(_model, true)
	SurfaceLibrary.dress(_remote, true)


func press() -> void:
	_wanted = _placed.size() < MOST and _place_time >= 0.3 and _fuse < 0.0


## Only within a tick: between ticks the physics runs in its own thread and answers nothing.
func _place() -> void:
	_wanted = false
	var hit := player.aim(REACH)
	if hit.is_empty():
		return
	_place_time = 0.0
	var up: Vector3 = hit.normal
	var side := up.cross(player.eyes().basis.y if absf(up.y) < 0.8 else -player.eyes().basis.z)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var at := Transform3D(Basis(side.cross(up), up, side).orthonormalized(), hit.position)
	var charge: Node3D = preload("res://tools_player/charge/charge.glb").instantiate()
	charge.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	demolition.add_child(charge)
	SurfaceLibrary.dress(charge)
	charge.global_transform = at
	var rider := demolition.ride(hit)
	_placed.append(charge)
	_riders.append(rider)
	var now: Variant = demolition.ride_transform(rider) if rider else Transform3D.IDENTITY
	_homes.append((now as Transform3D).affine_inverse() * at)
	demolition.fx.sounds.play("place", hit.position, 0.8)
	Settings.buzz(15, 0.4)
	count_changed.emit(_placed.size())


func detonate() -> void:
	if _placed.is_empty() or _fuse >= 0.0:
		return
	_fuse = 0.22
	_remote_time = 0.0
	struck.emit()
	demolition.fx.sounds.play("beep", player.eyes().origin - player.eyes().basis.z, 0.6)
	Settings.buzz(20, 0.5)


func count() -> int:
	return _placed.size()


func clear() -> void:
	for charge in _placed:
		charge.queue_free()
	_placed.clear()
	_riders.clear()
	_homes.clear()
	_fuse = -1.0
	_wanted = false
	count_changed.emit(0)


func _process(delta: float) -> void:
	_place_time += delta
	_remote_time += delta
	for i in _placed.size():
		if _riders[i]:
			var now: Variant = demolition.ride_transform(_riders[i])
			if now != null:
				_placed[i].global_transform = (now as Transform3D) * _homes[i]
	var sway := _sway(delta)
	var reach := maxf(0.0, 1.0 - _place_time / 0.35)
	_model.transform = sway * HAND.translated(Vector3(-0.1, 0.06, -0.25) * sin(reach * PI))
	_model.visible = _placed.size() < MOST
	var shown := smoothstep(0.0, 0.12, _remote_time) * (1.0 - smoothstep(0.7, 1.0, _remote_time))
	_remote.visible = shown > 0.0
	_remote.transform = REMOTE.translated(Vector3.DOWN * (1.0 - shown) * 0.4)


func _physics_process(delta: float) -> void:
	if _wanted:
		_place()
	if _fuse < 0.0:
		return
	_fuse -= delta
	if _fuse > 0.0:
		return
	var charge: Node3D = _placed.pop_front()
	_riders.pop_front()
	_homes.pop_front()
	var at := charge.global_position + charge.global_basis.y * 0.06
	charge.queue_free()
	var power := Tuning.value("blast")
	var radius := RADIUS * Tuning.value("blast_radius")
	demolition.explode(at, ENERGY * power, radius, PUSH * sqrt(power))
	_fuse = -1.0 if _placed.is_empty() else RIPPLE
	count_changed.emit(_placed.size())
