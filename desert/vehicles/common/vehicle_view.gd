class_name VehicleView
extends Node3D
## Moves the model after the simulation: wheels, suspension arms, steering wheel and the driver's
## hands. Reads the vehicle, changes nothing in it.

const HAND_TURN := 0.75

@export var vehicle: Vehicle

var _wheels: Array[Node3D] = []
var _steering: Node3D
var _moving: Array[GeometryInstance3D] = []
var _parts: Array[GeometryInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for mount: WheelMount in vehicle.find_children("*", "WheelMount", false, false):
		_wheels.append(find_child(mount.node))
	_steering = find_child("steering")
	_parts.assign(find_children("*", "GeometryInstance3D", true, false))
	_moving = [find_child("suspension"), find_child("driver")]


func _process(_delta: float) -> void:
	var lift := Vector4.ZERO
	for i in vehicle.wheels.size():
		var w := vehicle.wheels[i]
		lift[i] = w.compression - w.sag
		var turn := Basis(Vector3.UP, -w.steer) * Basis(Vector3.RIGHT, -w.angle)
		_wheels[i].transform = Transform3D(turn, w.hub())
	var turned := -vehicle.steer_angle / deg_to_rad(vehicle.tuning.steer_slow) * HAND_TURN
	_steering.basis = Basis(Vector3(0.0, 0.469, 0.883), turned)
	for part in _moving:
		part.set_instance_shader_parameter("travel", lift)
		part.set_instance_shader_parameter("hands", turned)
	var at := vehicle.global_position
	var sun := vehicle.ground.sunlight(at.x, at.z) if vehicle.ground else 1.0
	for part in _parts:
		part.set_instance_shader_parameter("sun_visible", sun)
