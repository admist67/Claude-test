extends Node
## Numbers the frame capture and the on-screen readout share.

var events: Dictionary[String, int] = {}


func count(event_name: String) -> void:
	events[event_name] = events.get(event_name, 0) + 1


func to_dict() -> Dictionary:
	return {"events": events, "fps": Engine.get_frames_per_second()}


## Steering from the phone's gravity vector: -1 (tilted left) … 1 (tilted right).
static func tilt_to_steer(gravity: Vector3, max_degrees: float) -> float:
	if gravity.length_squared() < 0.01:
		return 0.0
	var angle := rad_to_deg(asin(clampf(gravity.normalized().x, -1.0, 1.0)))
	return clampf(angle / max_degrees, -1.0, 1.0)
