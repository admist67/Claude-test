extends Control

var _taps := 0


func _ready() -> void:
	$Box/Tap.pressed.connect(_on_tap)
	$Box/Info.text = "%s, Godot %s" % [OS.get_name(), Engine.get_version_info().string]


func _on_tap() -> void:
	_taps += 1
	$Box/Tap.text = "Натиснуто: %d" % _taps
	Input.vibrate_handheld(30)
