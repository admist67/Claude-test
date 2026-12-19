extends CharacterBody3D
## First-person walk. Moves by the move_* actions (keys, or the touch stick that presses them),
## looks by a touch drag (ui/touch_controls.gd -> look), a held mouse button or the look_* keys.
## sit()/stand(): the camera glides to a seat view and back (the code session camera).

signal seated_changed(seated: bool)

@export var speed := 1.6  # m/s, a calm walk around a small flat
@export var look_deg_per_px := 0.22
@export var look_keys_deg_per_s := 90.0
@export var pitch_limit := 70.0
@export var glide_s := 0.9

var seated := false
var _last := Vector3.ZERO
var _eye := Transform3D.IDENTITY  # camera transform in the body while walking
var _fov := 62.0
var _tween: Tween

@onready var cam: Camera3D = $Camera3D


func _ready() -> void:
	_last = global_position
	_eye = cam.transform
	_fov = cam.fov


func look(relative: Vector2) -> void:
	if seated or cam.top_level:
		return
	rotate_y(deg_to_rad(-relative.x * look_deg_per_px))
	var pitch := cam.rotation.x - deg_to_rad(relative.y * look_deg_per_px)
	cam.rotation.x = clampf(pitch, deg_to_rad(-pitch_limit), deg_to_rad(pitch_limit))


## Glide the camera to a seat view (global transform) with its own FOV.
func sit(view: Transform3D, fov: float) -> void:
	if seated:
		return
	seated = true
	_eye = cam.transform
	var from := cam.global_transform
	cam.top_level = true
	cam.global_transform = from
	_glide(view, fov)
	seated_changed.emit(true)


func stand() -> void:
	if not seated:
		return
	seated = false
	_glide(global_transform * _eye, _fov).tween_callback(_release_camera)
	seated_changed.emit(false)


func _glide(to: Transform3D, fov: float) -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.set_parallel()
	_tween.tween_property(cam, "global_transform", to, glide_s)
	_tween.tween_property(cam, "fov", fov, glide_s)
	_tween.set_parallel(false)
	return _tween


func _release_camera() -> void:
	cam.top_level = false
	cam.transform = _eye


func _unhandled_input(event: InputEvent) -> void:
	var m := event as InputEventMouseMotion
	if m and m.device != InputEvent.DEVICE_ID_EMULATION and m.button_mask != 0:
		look(m.relative)


func _process(delta: float) -> void:
	var k := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if k != Vector2.ZERO:
		look(k * look_keys_deg_per_s * delta / look_deg_per_px)


func _physics_process(delta: float) -> void:
	var v := Vector2.ZERO
	if not seated and not cam.top_level:
		v = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := global_basis * Vector3(v.x, 0.0, v.y)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	Metrics.add_distance(global_position.distance_to(_last))
	_last = global_position
