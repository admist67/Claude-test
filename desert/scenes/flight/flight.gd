extends Node3D
## A free flight over the desert: the map, the air between biomes and the real frame rate on the
## phone. Left thumb flies where the camera looks, right thumb looks around.

const PAINTS: Array[Array] = [
	[Color("12707a"), Color("efe8da"), 0.45],
	[Color("e0a213"), Color("26262a"), 0.45],
	[Color("2b2d2f"), Color("c9501a"), 0.75],
	[Color("c23a22"), Color("efe6dc"), 0.4],
]
const QUALITY_NAMES: Array[String] = ["низкая", "средняя", "высокая"]
const STICK := 110.0
const LOOK_SPEED := 0.0032
const TOP_BAR := 100.0
const EDGE := 2020.0

@export var start_view := 0

var _stick_touch := -1
var _look_touch := -1
var _stick_from := Vector2.ZERO
var _stick := Vector2.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _quality := Desert.Quality.MEDIUM
var _worst_ms := 0.0
var _slowest := 0.0
var _refresh := 0.0
var _settle := 0.0

@onready var _desert: Desert = $Desert
@onready var _camera: Camera3D = $Camera
@onready var _info: Label = $Hud/Info
@onready var _places: HBoxContainer = $Hud/Places
@onready var _quality_button: Button = $Hud/Quality
@onready var _base: Control = $Hud/Base
@onready var _knob: Control = $Hud/Base/Knob


func _ready() -> void:
	for i in _desert.views.size():
		if i < PAINTS.size():
			_park(_desert.views[i], PAINTS[i])
		var button := Button.new()
		button.text = _desert.views[i]["title"]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.y = 70.0
		button.pressed.connect(_go_to.bind(i))
		_places.add_child(button)
	_quality_button.pressed.connect(_next_quality)
	_apply_quality()
	_go_to(start_view)


func _process(delta: float) -> void:
	var push := Vector3(_stick.x, 0.0, _stick.y)
	if push != Vector3.ZERO:
		var above := _camera.position.y - _ground_under(_camera.position)
		var speed := clampf(10.0 + above * 1.4, 10.0, 180.0)
		_camera.position += _camera.basis * push * push.length() * speed * delta
	var p := _camera.position.clamp(Vector3(-EDGE, -100.0, -EDGE), Vector3(EDGE, 500.0, EDGE))
	p.y = maxf(p.y, _ground_under(p) + 1.6)
	_camera.position = p
	_desert.focus(p)
	_measure(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag:
		if event.index == _look_touch:
			_yaw -= event.relative.x * LOOK_SPEED
			_pitch = clampf(_pitch - event.relative.y * LOOK_SPEED, -1.5, 1.5)
			_camera.basis = Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
		elif event.index == _stick_touch:
			_stick = ((event.position - _stick_from) / STICK).limit_length()
			_knob.position = (_base.size - _knob.size) * 0.5 + _stick * STICK * 0.6


func _touch(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		if event.index == _stick_touch:
			_stick_touch = -1
			_stick = Vector2.ZERO
			_knob.position = (_base.size - _knob.size) * 0.5
		elif event.index == _look_touch:
			_look_touch = -1
		return
	if event.position.y < TOP_BAR:
		return
	if event.position.x < get_viewport().get_visible_rect().size.x * 0.4:
		if _stick_touch < 0:
			_stick_touch = event.index
			_stick_from = event.position
			_base.global_position = event.position - _base.size * 0.5
	elif _look_touch < 0:
		_look_touch = event.index


func _go_to(index: int) -> void:
	var view: Dictionary = _desert.views[index]
	var at := Vector3(view["at"][0], 0.0, view["at"][1])
	_yaw = -deg_to_rad(view["heading"])
	_pitch = view.get("pitch", -0.08)
	_camera.basis = Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	var back := _camera.basis.z * Vector3(1.0, 0.0, 1.0)
	var p := at + back.normalized() * 6.2 + _camera.basis.x * 0.9
	p.y = maxf(_ground_under(p), _ground_under(at)) + float(view.get("lift", 2.2))
	_camera.position = p
	_desert.focus(p)
	_settle = 2.0


func _park(view: Dictionary, paint: Array) -> void:
	var car: Node3D = preload("res://vehicles/buggy/buggy.glb").instantiate()
	var x := float(view["at"][0])
	var z := float(view["at"][1])
	var up := _desert.ground.normal(x, z)
	var yaw := deg_to_rad(float(view["heading"]) - 32.0)
	var forward := Vector3(sin(yaw), 0.0, -cos(yaw))
	forward = (forward - up * forward.dot(up)).normalized()
	car.basis = Basis(forward.cross(up), up, -forward)
	car.position = Vector3(x, _desert.ground.height(x, z) - 0.02, z)
	add_child(car)
	var weights := _desert.ground.weights(x, z)
	var dust: Color = Biome.mix(_desert.biomes, weights, &"sand")
	BuggyLook.dress(car, paint[0], paint[1], paint[2], dust)


func _next_quality() -> void:
	_quality = ((_quality + 1) % QUALITY_NAMES.size()) as Desert.Quality
	_apply_quality()


func _apply_quality() -> void:
	_desert.apply_quality(_quality)
	_quality_button.text = "Графика: " + QUALITY_NAMES[_quality]
	_settle = 2.0


func _ground_under(p: Vector3) -> float:
	return _desert.ground.height(p.x, p.z)


## Loading hitches right after a jump or a quality change do not count.
func _measure(delta: float) -> void:
	_settle -= delta
	if _settle > 0.0:
		_slowest = INF
	_worst_ms = maxf(_worst_ms, delta * 1000.0)
	_refresh += delta
	if _refresh < 0.5:
		return
	_refresh = 0.0
	var fps := Engine.get_frames_per_second()
	_slowest = minf(_slowest, fps) if _settle <= 0.0 else INF
	var version: String = ProjectSettings.get_setting("application/config/version")
	_info.text = (
		"%s   FPS %d   мин. %s   худший кадр %.0f мс\nТреугольников %d тыс.   вызовов %d   высота %d м"
		% [
			version,
			fps,
			"…" if is_inf(_slowest) else str(int(_slowest)),
			_worst_ms,
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			_camera.position.y - _ground_under(_camera.position),
		]
	)
	_worst_ms = 0.0
