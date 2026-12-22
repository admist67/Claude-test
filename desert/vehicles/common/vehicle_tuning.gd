class_name VehicleTuning
extends Resource
## Every number of one vehicle's behaviour. The tuning panel edits a copy of this.

@export_group("Body")
@export_range(150.0, 2000.0) var mass := 780.0
## Centre of mass in the model: height above the ground and shift to the rear.
@export_range(0.2, 0.9) var mass_height := 0.46
@export_range(-0.5, 0.5) var mass_back := 0.2
## Resistance to pitch, yaw and roll, kg·m².
@export var inertia := Vector3(860.0, 980.0, 380.0)
@export_range(0.0, 2.0) var air_drag := 0.7

@export_group("Suspension")
@export_range(0.1, 0.5) var travel := 0.36
## Bounces per second of the sprung corner: lower is softer.
@export_range(0.8, 4.0) var spring_front := 1.3
@export_range(0.8, 4.0) var spring_rear := 1.4
## Share of critical damping when the wheel goes up and when it comes back.
@export_range(0.05, 1.2) var damping_bump := 0.42
@export_range(0.05, 1.5) var damping_rebound := 0.7
@export_range(0.0, 2.0) var anti_roll_front := 0.16
@export_range(0.0, 2.0) var anti_roll_rear := 0.05
@export_range(20.0, 400.0) var bump_stop := 130.0

@export_group("Tyres")
@export_range(0.3, 2.0) var grip_front := 1.0
@export_range(0.3, 2.0) var grip_rear := 1.06
## 0 — side forces act at the ground and tip the car; 1 — at the centre of mass, it never rolls.
@export_range(0.0, 1.0) var roll_resistance := 0.3
@export_range(0.2, 6.0) var wheel_inertia := 1.4

@export_group("Engine")
@export_range(20.0, 500.0) var torque := 205.0
@export var torque_rpm := 4300.0
@export var idle_rpm := 950.0
@export var redline_rpm := 6800.0
@export_range(0.0, 0.2) var flywheel := 0.03
@export_range(0.0, 80.0) var engine_brake := 26.0
## Total ratios from the engine to the wheels.
@export var gears: Array[float] = [22.0, 14.5, 10.0, 7.4]
@export var reverse_gear := 20.0
@export var shift_time := 0.16
## Share of the engine sent to the front wheels.
@export_range(0.0, 1.0) var front_drive := 0.0
## 0 — open differential, 1 — both wheels locked together.
@export_range(0.0, 1.0) var differential_lock := 0.65

## Eases the gas when the driven wheels spin up. 0 — off.
@export_range(0.0, 1.0) var traction_help := 0.55

@export_group("Brakes")
@export var brake_front := 1050.0
@export var brake_rear := 620.0
@export var handbrake := 1900.0

@export_group("Steering")
@export_range(10.0, 45.0) var steer_slow := 33.0
@export_range(3.0, 30.0) var steer_fast := 13.0
@export var steer_fast_speed := 30.0
## Full locks per second.
@export_range(0.5, 12.0) var steer_speed := 3.6
@export_range(0.5, 12.0) var steer_return := 5.5
## How much the front wheels turn into a slide by themselves.
@export_range(0.0, 1.0) var counter_steer := 0.55
@export_range(0.0, 3.0) var yaw_calm := 0.5

@export_group("Air")
@export_range(0.0, 6.0) var air_pitch := 1.5
@export_range(0.0, 6.0) var air_roll := 1.0
@export_range(0.0, 6.0) var air_level := 1.1
@export_range(0.0, 3.0) var air_calm := 0.7


func spring(front: bool, load: float) -> float:
	var f := spring_front if front else spring_rear
	return load / 9.81 * pow(TAU * f, 2.0)
