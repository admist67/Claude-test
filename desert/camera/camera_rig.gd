class_name CameraRig
extends Camera3D
## The only camera of the game. Shows the target through one of its CameraView children and blends
## when the view changes.

const BLEND := 0.6
const RETURN_AFTER := 1.4
const LOOK_LIMIT := Vector2(-0.35, 1.1)

var target: Node3D
var view: CameraView

var _look := Vector2.ZERO
var _idle := 0.0
var _blend := 1.0
var _from := Transform3D.IDENTITY


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_cull_mask_value(11, false)  # the copies of the vehicle that only cast its shadow


func show_target(next: Node3D, next_view: CameraView, is_cut := false) -> void:
	_from = global_transform
	_blend = 1.0 if is_cut else 0.0
	target = next
	view = next_view
	_look = Vector2.ZERO
	view.snap(target)


func turn(by: Vector2) -> void:
	_look.x = wrapf(_look.x + by.x, -PI, PI)
	_look.y = clampf(_look.y - by.y, -LOOK_LIMIT.y, -LOOK_LIMIT.x)
	_idle = 0.0


func _process(delta: float) -> void:
	if target == null:
		return
	_idle += delta
	if _idle > RETURN_AFTER:
		_look = _look.lerp(Vector2.ZERO, 1.0 - exp(-delta * 3.0))
	var pose := view.pose(target, _look, delta)
	_blend = minf(_blend + delta / BLEND, 1.0)
	if _blend < 1.0:
		pose = _from.interpolate_with(pose, smoothstep(0.0, 1.0, _blend))
	global_transform = pose
	fov = view.fov
