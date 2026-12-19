extends Node
## Numbers for CAPTURE (metrics.json, key "game"). The game itself never reads them.

var distance := 0.0
var completed := false
var events: Array[String] = []


func add_distance(d: float) -> void:
	distance += d
	if not completed and distance >= 1.0:
		completed = true
		events.append("walked_1m")


func to_dict() -> Dictionary:
	return {"distance": snappedf(distance, 0.01), "completed": completed, "events": events}
