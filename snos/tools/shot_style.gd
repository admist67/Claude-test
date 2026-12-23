extends SceneTree
## Style frames: -- OUT_PREFIX VARIANT VIEW   (VIEW: street, corner, hut)

const VIEWS := {
	"street": [Vector3(0.3, 1.7, 0.6), Vector3(0.6, 3.0, -16.0), 60.0],
	"corner": [Vector3(3.9, 1.65, -7.6), Vector3(6.0, 3.0, -14.6), 66.0],
	"hut": [Vector3(-1.6, 1.65, -5.4), Vector3(-6.4, 2.1, -11.8), 60.0],
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var scene: Node3D = load("res://scenes/style/style.tscn").instantiate()
	scene.set("variant", int(args[1]))
	root.add_child(scene)
	var camera: Camera3D = scene.get_node("Camera")
	for view in args[2].split(","):
		var spec: Array = VIEWS[view]
		camera.look_at_from_position(spec[0], spec[1])
		camera.fov = spec[2]
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%s_%s.png" % [args[0], args[1], view])
		print(
			(
				"%s draws %d, thousand triangles %d"
				% [
					view,
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0
				]
			)
		)
	quit()
