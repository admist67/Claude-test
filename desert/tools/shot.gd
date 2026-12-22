extends SceneTree
## Frames of the drive without waiting for a software renderer: the game runs blind and draws only
## just before each picture.
##   … --script res://tools/shot.gd -- OUT PLACE PLAN WARM
## PLAN: "0 gas; 2 right; 2.6 -right; 3 look 1.2 0; 4 shot; 4.1 call _pause true; 4.2 shot",
##   also "put X Z HEADING" and "clean" (no buttons).
## WARM: frames drawn before a shot, dust needs about 50. QUALITY env: 0 low (default) … 2 high.

const KEYS := {
	"gas": "accelerate",
	"brake": "brake",
	"left": "steer_left",
	"right": "steer_right",
	"hand": "handbrake",
	"recover": "recover",
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var warm := int(args[3]) / 60.0
	var game: Node = load("res://scenes/drive/drive.tscn").instantiate()
	game.set("start_place", int(args[1]))
	root.get_node("Settings").set("quality", int(OS.get_environment("QUALITY")))
	root.add_child(game)
	root.scaling_3d_scale = 1.0
	current_scene = game
	var steps: Array = []
	for part in args[2].split(";"):
		var words := part.strip_edges().split(" ")
		steps.append([float(words[0]), words[1], words.slice(2)])
	var shots := steps.filter(func(s: Array) -> bool: return s[1] == "shot")
	var clock := 0.0
	var began := Time.get_ticks_msec()
	var count := 0
	while not steps.is_empty():
		RenderingServer.render_loop_enabled = (
			clock < 0.1
			or shots.any(
				func(s: Array) -> bool: return s[0] - clock < warm and s[0] >= clock - 0.02
			)
		)
		await process_frame
		clock += 1.0 / 30.0
		while not steps.is_empty() and steps[0][0] <= clock:
			var step: Array = steps.pop_front()
			var order: String = step[1]
			var rest: Array = step[2]
			if order == "put":
				game.call(
					"_put",
					Vector3(float(rest[0]), -INF, float(rest[1])),
					deg_to_rad(float(rest[2]))
				)
				game.get_node("Desert/Scatter").call(
					"focus", game.get_node("Buggy").global_position, true
				)
			elif order == "clean":
				game.get_node("Screen").visible = false
			elif order == "shot":
				RenderingServer.render_loop_enabled = true
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s_%d.png" % [args[0], count])
				count += 1
				print(
					(
						"shot draws %d, thousand triangles %d"
						% [
							Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
							(
								Performance.get_monitor(
									Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME
								)
								/ 1000.0
							),
						]
					)
				)
				print(
					(
						"shot %d at %.1f s, wall %.1f s"
						% [count, clock, (Time.get_ticks_msec() - began) / 1000.0]
					)
				)
			elif order == "look":
				game.get_node("Camera").turn(Vector2(float(step[2][0]), float(step[2][1])))
			elif order == "call":
				game.call(step[2][0], str_to_var(" ".join(step[2].slice(1))))
			elif order == "set":
				root.get_node("Settings").call("change", step[2][0], str_to_var(step[2][1]))
			elif order == "page":
				game.get_node("Screen/Menu").call("_open", " ".join(step[2]))
			elif order.begins_with("-"):
				Input.action_release(KEYS[order.substr(1)])
			else:
				Input.action_press(KEYS[order])
	quit()
