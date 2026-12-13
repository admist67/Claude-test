extends Node
## Autoload: input actions, data files, tuning and save.

const TUNING_PATH := "res://data/tuning.json"
const USER_TUNING := "user://tuning.json"

var tuning: Dictionary = {}
var default_tuning: Dictionary = {}
var cars: Array = []
var bot_models: Array = []


func _ready() -> void:
	_add_action("steer_left", [KEY_LEFT, KEY_A])
	_add_action("steer_right", [KEY_RIGHT, KEY_D])
	_add_action("gas", [KEY_UP, KEY_W])
	_add_action("brake", [KEY_DOWN, KEY_S, KEY_SPACE])
	_add_action("nitro", [KEY_SHIFT, KEY_N])
	default_tuning = load_json(TUNING_PATH)
	tuning = default_tuning.duplicate()
	var saved := load_json(USER_TUNING)
	for k in saved:
		if tuning.has(k):
			tuning[k] = saved[k]
	var cdata := load_json("res://data/cars.json")
	cars = cdata.get("cars", [])
	bot_models = cdata.get("bot_models", [])


func _add_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func save_tuning() -> void:
	var f := FileAccess.open(USER_TUNING, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(tuning, "  "))


func reset_tuning() -> void:
	tuning = default_tuning.duplicate()
	save_tuning()


func car_by_id(id: String) -> Dictionary:
	for c in cars:
		if c.id == id:
			return c
	return cars[0]
