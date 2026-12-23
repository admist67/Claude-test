extends SceneTree
## Films the test ground: -- OUT_PREFIX SCENARIO   Scenarios below are lists of steps:
## Only the last frames before a shot are drawn, everything else runs blind and fast.
## ["go", position, look_at], ["wait", seconds], ["hit"], ["put", look_at], ["bang"], ["shot", name]

## Frames drawn before a shot, so that dust has time to grow.
const LEAD := 5
const SCENARIOS := {
	"views":
	[
		["shot", "start"],
		["go", Vector3(-1.5, 0, -1.5), Vector3(-7, 1.6, -9)],
		["shot", "house"],
		["go", Vector3(3, 0, 0), Vector3(9, 1.2, 0)],
		["shot", "walls"],
		["go", Vector3(-6.0, 0, 6.0), Vector3(-24, 1.0, 4.0)],
		["shot", "grass"],
	],
	"hammer":
	[
		["go", Vector3(0.8, 0, -7.4), Vector3(1.0, 1.4, -9.5)],
		["hit"],
		["shot", "brick1"],
		["hit"],
		["hit"],
		["shot", "brick3"],
		["hit"],
		["hit"],
		["wait", 1.5],
		["shot", "brick5"],
	],
	"cannon":
	[
		["take", 2],
		["go", Vector3(0.2, 0, -2.5), Vector3(1.0, 1.4, -9.5)],
		["shot", "0hold"],
		["fire", 0.1],
		["shot", "1shot"],
		["wait", 1.0],
		["shot", "2hole"],
		["go", Vector3(-1.5, 0, -1.5), Vector3(-6.0, 1.5, -7.0)],
		["fire", 1.0],
		["fire", 1.0],
		["fire", 1.0],
		["wait", 1.0],
		["shot", "3house"],
	],
	"rocket":
	[
		["take", 3],
		["go", Vector3(0.6, 0, 1.0), Vector3(-6.0, 1.7, -7.0)],
		["shot", "0hold"],
		["fire", 0.12],
		["shot", "1fly"],
		["wait", 0.18],
		["shot", "2bang"],
		["wait", 0.5],
		["shot", "3after"],
	],
	"walls":
	[
		["go", Vector3(4.6, 0, -6.2), Vector3(5.7, 1.2, -7.6)],
		["hit"],
		["hit"],
		["hit"],
		["hit"],
		["wait", 1.0],
		["shot", "log"],
		["go", Vector3(7.6, 0, -3.6), Vector3(8.7, 1.4, -2.3)],
		["hit"],
		["hit"],
		["hit"],
		["hit"],
		["wait", 1.5],
		["shot", "concrete"],
		["go", Vector3(6.4, 0, 1.0), Vector3(8.9, 1.2, 1.4)],
		["hit"],
		["shot", "glass"],
		["go", Vector3(5.0, 0, 4.0), Vector3(7.1, 1.1, 5.5)],
		["hit"],
		["hit"],
		["hit"],
		["wait", 0.6],
		["shot", "metal"],
	],
	"screens":
	[
		["go", Vector3(-1.5, 0, -1.5), Vector3(-7, 1.6, -9)],
		["act", &"tune"],
		["wait", 0.6],
		["shot", "panel"],
		["act", &"tune"],
		["act", &"pause"],
		["shot", "pause"],
	],
	"ruin":
	[
		["go", Vector3(-4.6, 0, -4.8), Vector3(-4.9, 0.6, -6.6)],
		["put"],
		["go", Vector3(-8.6, 0, -4.2), Vector3(-8.3, 0.6, -5.7)],
		["put"],
		["go", Vector3(-10.6, 0, -8.2), Vector3(-9.0, 0.6, -8.7)],
		["put"],
		["go", Vector3(-3.0, 0, -9.0), Vector3(-4.6, 0.6, -8.6)],
		["put"],
		["go", Vector3(-1.2, 0, -1.6), Vector3(-6.6, 1.6, -8.4)],
		["bang"],
		["wait", 0.2],
		["shot", "0"],
		["wait", 0.6],
		["shot", "1"],
		["wait", 0.8],
		["shot", "2"],
		["wait", 5.0],
		["shot", "3"],
		["go", Vector3(-4.4, 0, -4.4), Vector3(-6.6, 0.6, -8.4)],
		["shot", "4"],
		["go", Vector3(1.6, 0, -11.0), Vector3(-6.6, 1.2, -8.4)],
		["shot", "5"],
	],
	"blast":
	[
		["go", Vector3(-3.8, 0, -4.4), Vector3(-4.8, 0.9, -6.6)],
		["put"],
		["go", Vector3(-6.2, 0, -3.4), Vector3(-6.4, 0.9, -5.6)],
		["put"],
		["shot", "charge"],
		["go", Vector3(0.6, 0, -0.5), Vector3(-6.4, 1.8, -8.0)],
		["bang"],
		["wait", 0.32],
		["shot", "0"],
		["wait", 0.35],
		["shot", "1"],
		["wait", 0.8],
		["shot", "2"],
		["wait", 1.2],
		["shot", "3"],
		["wait", 4.0],
		["shot", "4"],
		["go", Vector3(1.6, 0, -11.0), Vector3(-6.6, 1.2, -8.4)],
		["shot", "5"],
	],
}

var _scene: Node3D
var _player: Player
var _prefix := ""
var _worst := 0.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_prefix = args[0]
	seed(5)
	_scene = load("res://scenes/gyms/test_ground.tscn").instantiate()
	root.add_child(_scene)
	root.msaa_3d = Viewport.MSAA_DISABLED  # software rendering is slow enough
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	_player = _scene.get_node("Player")
	(_scene.get_node("Demolition") as Demolition).patient = true
	_scene.get_node("FrameKeeper").process_mode = Node.PROCESS_MODE_DISABLED
	RenderingServer.render_loop_enabled = false
	await _wait(0.3)
	for step: Array in SCENARIOS[args[1]]:
		await call("_do_" + step[0], step)
	quit()


func _wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await physics_frame
		_worst = maxf(_worst, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))


func _do_wait(step: Array) -> void:
	await _wait(step[1])


func _do_go(step: Array) -> void:
	_player.global_position = step[1]
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	var way: Vector3 = (step[2] - step[1] - Vector3.UP * Player.EYES).normalized()
	_player.set("_yaw", atan2(-way.x, -way.z))
	_player.set("_pitch", asin(way.y))
	await _wait(0.1)


func _do_hit(_step: Array) -> void:
	if _player.tool_index != 0:
		_player.take(0)
	_player.tool().press()
	await _wait(0.2)
	_player.tool().release()
	await _wait(0.75)


func _do_put(_step: Array) -> void:
	if _player.tool_index != 1:
		_player.take(1)
	await _wait(0.4)
	_player.tool().press()
	await _wait(0.4)


func _do_act(step: Array) -> void:
	_scene.call("_act", step[1])


func _do_take(step: Array) -> void:
	_scene.call("_act", StringName("take_%d" % step[1]))
	await _wait(0.6)


func _do_fire(step: Array) -> void:
	_player.tool().press()
	await _wait(0.05)
	_player.tool().release()
	await _wait(step[1])


func _do_bang(_step: Array) -> void:
	_player.tools[1].call("detonate")


func _do_shot(step: Array) -> void:
	RenderingServer.render_loop_enabled = true
	for i in LEAD:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s_%s.png" % [_prefix, step[1]])
	var demolition: Demolition = _scene.get("demolition")
	print(
		(
			"[%d s] %s: moving %d, debris %d, destroyed %.1f%%, worst physics %.1f ms, draws %d, thousand triangles %d"
			% [
				Time.get_ticks_msec() / 1000,
				step[1],
				demolition.moving_count(),
				demolition.debris_count(),
				demolition.destroyed() * 100.0,
				_worst * 1000.0,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0
			]
		)
	)
	_worst = 0.0
	RenderingServer.render_loop_enabled = false
