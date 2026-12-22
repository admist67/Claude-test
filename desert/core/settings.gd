extends Node
## The player's choices, kept between runs, and the vehicle numbers changed on the tuning panel.

signal changed

enum Steering { BUTTONS, SLIDER, TILT }

const FILE := "user://settings.cfg"
const SCHEMA_VERSION := 1
const NUMBERS: Array[StringName] = [
	&"steering",
	&"steering_speed",
	&"tilt_degrees",
	&"quality",
	&"volume",
	&"paint",
	&"vibration",
	&"show_fps",
	&"hold_fps",
]

var steering := Steering.BUTTONS
## How fast the on-screen wheel answers, 1 is normal.
var steering_speed := 1.0
var tilt_degrees := 28.0
var quality := 2
var volume := 0.8
var paint := 0
var vibration := true
var show_fps := true
## Lower the resolution of the 3D picture when frames come late.
var hold_fps := true
## "buggy/spring_front" → value. Only what differs from the data files.
var tuning: Dictionary[String, float] = {}


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(FILE) != OK or file.get_value("file", "version", 0) != SCHEMA_VERSION:
		return
	for key in NUMBERS:
		set(key, file.get_value("player", key, get(key)))
	if file.has_section("tuning"):
		for key in file.get_section_keys("tuning"):
			tuning[key] = file.get_value("tuning", key)


func change(key: StringName, value: Variant) -> void:
	set(key, value)
	save()
	changed.emit()


func save() -> void:
	var file := ConfigFile.new()
	file.set_value("file", "version", SCHEMA_VERSION)
	for key in NUMBERS:
		file.set_value("player", key, get(key))
	for key in tuning:
		file.set_value("tuning", key, tuning[key])
	file.save(FILE)
