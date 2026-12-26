class_name PowerTool
extends PlayerTool
## Base of tools with an engine that work for as long as the button is held.

## Seconds of work that count as one blow.
const BLOW := 1.0

## How far in front of the eyes it reaches, and how often a second it bites.
@export var reach := 2.0
@export var bites := 20.0
@export var hold := Vector3(0.20, -0.26, -0.40)
@export var hold_turn := Vector3.ZERO
## Metres in front of the eyes where the point of the tool is while it only runs.
@export var point := 1.0

## 0 … 1: how fast the engine turns, and whether it is at work on something.
var speed := 0.0
var load := 0.0
## What it touches: the answer of the last ray, empty in the air.
var touch := {}

var _since := 0.0
var _press := 0.0
var _worked := 0.0
var _buzz := 0.0

@onready var _model: Node3D = $Model


func _ready() -> void:
	SurfaceLibrary.dress(_model, true)


func press() -> void:
	super()
	_worked = BLOW


func put_away() -> void:
	super()
	touch = {}


## These go into what they work on, the rest of the tool stays in front of it.
func _sink(names: Array[String]) -> void:
	for part in names:
		(_model.get_node(part) as MeshInstance3D).set_instance_shader_parameter(&"in_front", 0.0)


func _physics_process(delta: float) -> void:
	_since += delta
	if not trigger or not visible:
		touch = {}
		return
	if speed < 0.5 or _since < 1.0 / bites:
		return
	var spent := minf(_since, 2.0 / bites)
	_since = 0.0
	touch = _feel()
	if touch:
		if _worked >= BLOW:
			_worked = 0.0
			struck.emit()
		_worked += spent
		_bite(touch, spent)


## What is within reach where the player looks.
func _feel() -> Dictionary:
	return player.aim(reach)


## One small piece of work, `spent` seconds of it.
func _bite(_hit: Dictionary, _spent: float) -> void:
	pass


func _process(delta: float) -> void:
	if not visible and speed < 0.01:
		return
	speed = move_toward(speed, 1.0 if trigger and visible else 0.0, delta * 5.0)
	load = lerpf(load, 1.0 if touch else 0.0, 1.0 - exp(-12.0 * delta))
	var ahead := 0.0
	if touch:
		ahead = clampf(player.eyes().origin.distance_to(touch.position) - point, -0.12, 0.6)
	_press = lerpf(_press, ahead, 1.0 - exp(-11.0 * delta))
	_buzz -= delta
	if trigger and visible and _buzz <= 0.0:
		_buzz = 0.11
		Settings.buzz(int(lerpf(12.0, 45.0, load)), lerpf(0.12, 0.7, load))
	_model.transform = _sway(delta) * _pose()
	_run(delta)


func _pose() -> Transform3D:
	# At work it is lifted and turned, so that its point is where the player looks.
	var at := hold + Vector3(-hold.x * 0.5, -hold.y * 0.3, 0) * load + Vector3.FORWARD * _press
	var length := point + hold.z
	var aimed := Vector3(atan2(-hold.y * 0.7, length), atan2(hold.x * 0.5, length), 0)
	return Transform3D(Basis.from_euler(hold_turn.lerp(aimed, load)), at)


## Sounds and moving parts.
func _run(_delta: float) -> void:
	pass


## The hands cannot hold it still.
func _tremble(power: float) -> Vector3:
	return Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0)) * power
