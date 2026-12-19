extends CharacterBody3D
## First-person walk. Moves by the move_* actions (keys, or the touch stick that presses them),
## looks by a touch drag (ui/touch_controls.gd -> look) or by the mouse with a held button.

@export var speed := 1.6  # m/s, a calm walk around a small flat
@export var look_deg_per_px := 0.22
@export var pitch_limit := 70.0

var _last := Vector3.ZERO

@onready var cam: Camera3D = $Camera3D


func _ready() -> void:
	_last = global_position


func look(relative: Vector2) -> void:
	rotate_y(deg_to_rad(-relative.x * look_deg_per_px))
	var pitch := cam.rotation.x - deg_to_rad(relative.y * look_deg_per_px)
	cam.rotation.x = clampf(pitch, deg_to_rad(-pitch_limit), deg_to_rad(pitch_limit))


func _unhandled_input(event: InputEvent) -> void:
	var m := event as InputEventMouseMotion
	if m and m.device != InputEvent.DEVICE_ID_EMULATION and m.button_mask != 0:
		look(m.relative)


func _physics_process(delta: float) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := global_basis * Vector3(v.x, 0.0, v.y)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	Metrics.add_distance(global_position.distance_to(_last))
	_last = global_position
