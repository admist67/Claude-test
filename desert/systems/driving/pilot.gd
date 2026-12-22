class_name Pilot
extends Node
## Turns fingers, tilt, gamepad and keys into the vehicle's pedals and wheel.

const PEDAL_RATE := 5.0
const BUTTON_RATE := 4.0
const SLIDE_RATE := 14.0

var vehicle: Vehicle
var touch: TouchControls

var _steer := 0.0


func _physics_process(delta: float) -> void:
	if vehicle == null:
		return
	var gas := maxf(Input.get_action_strength(&"accelerate"), float(touch.gas))
	var brake := maxf(Input.get_action_strength(&"brake"), float(touch.brake))
	var hold := maxf(Input.get_action_strength(&"handbrake"), float(touch.handbrake))
	vehicle.throttle = _ease(vehicle.throttle, gas, PEDAL_RATE * delta)
	vehicle.brake = _ease(vehicle.brake, brake, PEDAL_RATE * delta)
	vehicle.handbrake = hold
	var wanted := Input.get_axis(&"steer_left", &"steer_right")
	var rate := BUTTON_RATE * Settings.steering_speed
	match Settings.steering:
		Settings.Steering.BUTTONS:
			wanted += touch.steer
		Settings.Steering.SLIDER:
			wanted += touch.steer
			rate = SLIDE_RATE
		Settings.Steering.TILT:
			wanted += Metrics.tilt_to_steer(Input.get_gravity(), Settings.tilt_degrees)
			rate = SLIDE_RATE
	wanted = clampf(wanted, -1.0, 1.0)
	_steer = move_toward(_steer, wanted, rate * delta * (1.6 if _steer * wanted <= 0.0 else 1.0))
	vehicle.steering = _steer


## Pedals go down smoothly and let go at once.
func _ease(now: float, wanted: float, step: float) -> float:
	return minf(now + step, wanted)
