extends SceneTree
## Frame of the build check with one button pressed: -- OUT.png [pieces|links] [seconds]


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var scene: Node = load("res://scenes/check/build_check.tscn").instantiate()
	root.add_child(scene)
	await create_timer(1.5).timeout
	if args.size() > 1:
		var button := "PiecesButton" if args[1] == "pieces" else "LinksButton"
		(scene.get_node("%" + button) as Button).pressed.emit()
	await create_timer(float(args[2]) if args.size() > 2 else 1.0).timeout
	root.get_texture().get_image().save_png(args[0])
	quit()
