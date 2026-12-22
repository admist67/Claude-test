extends Node3D
## Build check: proves the renderer, Jolt, touch, sensors and saves work on the phone.

const SAVE_PATH := "user://build_check.cfg"
const MAX_CRATES := 40
const BOARD_TILT_DEGREES := 30.0

var _crates: Array[RigidBody3D] = []
var _launches := 0
var _worst_ms := 0.0
var _refresh := 0.0
var _crate_mesh := BoxMesh.new()
var _crate_shape := BoxShape3D.new()

@onready var _info: Label = $Hud/Info
@onready var _tilt_bar: ProgressBar = $Hud/Tilt
@onready var _spawn: Marker3D = $Spawn


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.45, 0.2, 0.1)
	material.roughness = 0.8
	_crate_mesh.material = material
	_launches = _count_launch()
	for i in 6:
		_drop_crate()


func _process(delta: float) -> void:
	_worst_ms = maxf(_worst_ms, delta * 1000.0)
	_refresh -= delta
	_tilt_bar.value = Metrics.tilt_to_steer(Input.get_gravity(), BOARD_TILT_DEGREES)
	if _refresh > 0.0:
		return
	_refresh = 0.5
	_info.text = _describe()
	_worst_ms = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_drop_crate()


func _describe() -> String:
	var screen := DisplayServer.screen_get_size()
	var version: String = ProjectSettings.get_setting("application/config/version")
	return (
		"\n"
		. join(
			[
				"ПУСТЫНЯ · проверка сборки · версия %s" % version,
				"FPS: %d   худший кадр: %.1f мс" % [Engine.get_frames_per_second(), _worst_ms],
				(
					"Экран: %d×%d, %.0f Гц"
					% [screen.x, screen.y, DisplayServer.screen_get_refresh_rate()]
				),
				"Видеочип: %s" % RenderingServer.get_video_adapter_name(),
				(
					"Рендерер: %s, Vulkan %s"
					% [
						RenderingServer.get_current_rendering_method(),
						RenderingServer.get_video_adapter_api_version()
					]
				),
				"Физика: %s" % ProjectSettings.get_setting("physics/3d/physics_engine"),
				"Запуск №%d   ящиков: %d" % [_launches, _crates.size()],
			]
		)
	)


func _drop_crate() -> void:
	var crate: RigidBody3D
	if _crates.size() >= MAX_CRATES:
		crate = _crates.pop_front()
	else:
		crate = RigidBody3D.new()
		var mesh := MeshInstance3D.new()
		mesh.mesh = _crate_mesh
		var shape := CollisionShape3D.new()
		shape.shape = _crate_shape
		crate.add_child(mesh)
		crate.add_child(shape)
		add_child(crate)
	var n := Metrics.events.get("crate", 0) as int
	var offset := Vector3(sin(n * 2.4) * 1.5, (n % 6) * 1.3, cos(n * 1.7) * 1.5)
	crate.global_transform = Transform3D(
		Basis.from_euler(Vector3(n * 0.7, n * 1.1, n * 0.3)), _spawn.global_position + offset
	)
	crate.linear_velocity = Vector3.ZERO
	crate.angular_velocity = Vector3.ZERO
	crate.reset_physics_interpolation()
	_crates.append(crate)
	Metrics.count("crate")


func _count_launch() -> int:
	var save := ConfigFile.new()
	save.load(SAVE_PATH)
	var launches := save.get_value("check", "launches", 0) as int + 1
	save.set_value("check", "launches", launches)
	save.save(SAVE_PATH)
	return launches
