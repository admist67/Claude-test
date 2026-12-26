extends PlayerTool
## Sledgehammer: a heavy swing with a pause to feel its weight.

const ENERGY := 1000.0
const RADIUS := 0.42
const PUSH := 3.4
const REACH := 2.7
## The swing as (time, tilt, turn, roll, position), radians and metres in front of the eyes.
const SWING := [
	[0.00, Vector3(-0.40, 0.12, 0.10), Vector3(0.36, -0.80, -0.72)],
	[0.24, Vector3(0.62, -0.25, -0.12), Vector3(0.34, -0.38, -0.50)],
	[0.30, Vector3(0.66, -0.27, -0.12), Vector3(0.34, -0.36, -0.49)],
	[0.40, Vector3(-1.42, 0.10, 0.22), Vector3(0.12, -0.52, -0.92)],
	[0.47, Vector3(-1.34, 0.10, 0.22), Vector3(0.13, -0.50, -0.86)],
	[0.82, Vector3(-0.40, 0.12, 0.10), Vector3(0.36, -0.80, -0.72)],
]
const STRIKE_AT := 0.385

var _time := 9.0
var _struck := true

@onready var _model: Node3D = $Model


func _ready() -> void:
	SurfaceLibrary.dress(_model, true)


func _process(delta: float) -> void:
	_time += delta
	if trigger and _time >= SWING[-1][0]:
		_time = 0.0
		_struck = false
	if not _struck and _time >= 0.26 and _time - delta < 0.26:
		demolition.fx.sounds.play("swing", player.eyes().origin - player.eyes().basis.z, 0.7)
	_model.transform = _sway(delta) * _pose(_time)


func _physics_process(_delta: float) -> void:
	if _struck or _time < STRIKE_AT:
		return
	_struck = true
	var hit := player.aim(REACH)
	if hit.is_empty():
		return
	struck.emit()
	var power := ENERGY * Tuning.value("hammer")
	if hit.collider and not hit.collider is Keg:  # the ground
		demolition.fx.hit(
			load("res://materials/destruct/brick.tres"), hit.position, hit.normal, 300.0
		)
	else:
		demolition.strike(hit, hit.way, power, RADIUS * pow(Tuning.value("hammer"), 0.3), PUSH)
	player.kick(0.42)
	Settings.buzz(35, 0.8)


func _pose(time: float) -> Transform3D:
	for i in range(1, SWING.size()):
		if time < SWING[i][0]:
			var part: float = (time - SWING[i - 1][0]) / (SWING[i][0] - SWING[i - 1][0])
			part = part * part if i == 3 else smoothstep(0.0, 1.0, part)
			var turn := (SWING[i - 1][1] as Vector3).lerp(SWING[i][1], part)
			var place := (SWING[i - 1][2] as Vector3).lerp(SWING[i][2], part)
			return Transform3D(Basis.from_euler(turn), place)
	return Transform3D(Basis.from_euler(SWING[0][1]), SWING[0][2])
