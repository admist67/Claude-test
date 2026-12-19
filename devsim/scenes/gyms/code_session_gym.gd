extends Node
## M01 gym: the real room, already seated at the desk with the code session open.
## Keys (debug/tuning_panel.gd): R restart · 1/2 presets · T ×0.25 · Tab panel · P dump · O overlay.


func _ready() -> void:
	var room: Node = load("res://scenes/lookdev/lookdev.tscn").instantiate()
	add_child(room)
	room.sit_now.call_deferred()
