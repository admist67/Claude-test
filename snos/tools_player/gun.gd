class_name Gun
extends PlayerTool
## Base of guns: shoots while the button is held, kicks back, reloads out of sight.

## Seconds between shots.
@export var pause := 1.0
@export var recoil := 0.08
@export var shot_sound := "cannon_shot"
@export var muzzle_power := 1.0
## Where the gun is held in front of the eyes, and where its mouth is.
@export var hold := Vector3(0.26, -0.24, -0.42)
@export var hold_turn := Vector3(0.0, 0.0, 0.0)
@export var mouth := Vector3(0.0, 0.0, -0.55)

var _since := 9.0
var _reloaded := true

@onready var _model: Node3D = $Model


func _ready() -> void:
	SurfaceLibrary.dress(_model, true)


func waiting() -> float:
	return clampf(1.0 - _since / pause, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_since += delta
	if not _reloaded and _since > pause * 0.55:
		_reloaded = true
		demolition.fx.sounds.play("reload", player.eyes().origin, 0.55)
	if not trigger or not visible or _since < pause:
		return
	_since = 0.0
	_reloaded = false
	struck.emit()
	var eyes := player.eyes()
	var way := -eyes.basis.z
	var from := eyes * (hold + mouth)
	# Do not shoot from behind a wall the gun is poked into.
	var near := player.aim(from.distance_to(eyes.origin) + 0.15)
	if not near.is_empty():
		from = eyes.origin + way * 0.1
	_flash(from + way * 0.15, way)
	player.recoil(recoil)
	_shoot(from, eyes, way)


func _shoot(_from: Vector3, _eyes: Transform3D, _way: Vector3) -> void:
	pass


## What is seen and heard at the mouth.
func _flash(at: Vector3, way: Vector3) -> void:
	demolition.fx.muzzle(at, way, shot_sound, muzzle_power)


## The point under the crosshair, so that what leaves the mouth lands where the player looks.
func _target(eyes: Transform3D, way: Vector3) -> Vector3:
	var hit := player.aim(90.0)
	return hit.position if hit else eyes.origin + way * 90.0


func _process(delta: float) -> void:
	var back := exp(-_since * 9.0) if _since < 2.0 else 0.0
	var down := sin(clampf((_since / pause - 0.2) / 0.7, 0.0, 1.0) * PI)
	_model.transform = _sway(delta) * _pose(back, down)


## `back` is 1 right after a shot, `down` is 1 in the middle of reloading.
func _pose(back: float, down: float) -> Transform3D:
	var pose := Transform3D(Basis.from_euler(hold_turn), hold)
	pose.origin += Vector3(0, 0.03 * back - 0.16 * down, 0.16 * back)
	pose.basis = Basis.from_euler(Vector3(0.22 * back - 0.5 * down, 0, 0.2 * down)) * pose.basis
	return pose
