extends SceneTree
## Looks where the labels and panels of the packed game stand. The export writes scenes anew, and
## once it moved all of them into the corner.


func _initialize() -> void:
	var game: Node = (load("res://scenes/village.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var screen := root.get_visible_rect()
	var counters: Control = game.get_node("Hud/Safe/Counters")
	var destroyed: Control = game.get_node("Hud/Safe/Destroyed")
	var fine := not counters.get_global_rect().intersects(destroyed.get_global_rect())
	fine = fine and counters.position.x > 0.0 and counters.position.y > 0.0
	for path: String in ["Destroyed", "Panel", "SpeedTest/Panel"]:
		var control: Control = game.get_node("Hud/Safe/" + path)
		var place := control.get_global_rect()
		if absf(place.get_center().x - screen.get_center().x) > 1.0 or place.position.y <= 0.0:
			fine = false
			print("SCRIPT ERROR: %s stands at %s of %s" % [path, place, screen])
	print("hud: ok" if fine else "SCRIPT ERROR: the labels stand wrong")
	OS.kill(OS.get_process_id())
