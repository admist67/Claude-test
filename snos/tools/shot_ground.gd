extends SceneTree
## Films the test ground: -- OUT_PREFIX SCENARIO   Scenarios below are lists of steps:
## Only the last frames before a shot are drawn, everything else runs blind and fast.
## ["go", position, look_at], ["wait", seconds], ["hit"], ["put", look_at], ["bang"], ["shot", name]

## Frames drawn before a shot, so that dust has time to grow.
const LEAD := 5
const SCENARIOS := {
	"saw":
	[
		["take", 4],
		["go", Vector3(-3.2, 0, -18.2), Vector3(-4.7, 0.8, -18.9)],
		["shot", "0ease"],
		["hold", 0.9],
		["shot", "1cut"],
		["wait", 2.2],
		["let"],
		["go", Vector3(1.0, 0, -13.0), Vector3(-6.0, 2.5, -19.5)],
		["shot", "2falls"],
		["wait", 1.2],
		["shot", "3lies"],
	],
	"saw_wall":
	[
		["take", 4],
		["go", Vector3(-8.0, 0, -6.0), Vector3(-9.5, 1.3, -6.0)],
		["hold", 0.7],
		["shot", "0log"],
		["wait", 1.3],
		["shot", "1log"],
		["go", Vector3(-8.0, 0, -6.0), Vector3(-9.5, 0.9, -6.4)],
		["wait", 2.0],
		["go", Vector3(-8.0, 0, -6.0), Vector3(-9.5, 1.6, -6.7)],
		["wait", 2.0],
		["let"],
		["shot", "2hole"],
	],
	"breaker":
	[
		["take", 5],
		["go", Vector3(-9.5, 0, -22.6), Vector3(-10.0, 1.4, -22.6)],
		["hold", 0.6],
		["shot", "0brick"],
		["wait", 1.4],
		["shot", "1brick"],
		["go", Vector3(-9.5, 0, -22.6), Vector3(-10.0, 1.5, -22.0)],
		["wait", 2.0],
		["let"],
		["wait", 0.5],
		["shot", "2hole"],
	],
	"winch":
	[
		["take", 6],
		["go", Vector3(-2.4, 0, -22.0), Vector3(-10.0, 1.5, -22.4)],
		["hold", 0.12],
		["shot", "0flies"],
		["wait", 0.5],
		["shot", "1pulls"],
		["wait", 1.4],
		["shot", "2torn"],
		["wait", 1.0],
		["let"],
		["shot", "3hole"],
	],
	"winch_tree":
	[
		["take", 6],
		["go", Vector3(3.0, 0, -14.0), Vector3(-4.7, 3.0, -18.9)],
		["hold", 0.8],
		["shot", "0pulls"],
		["wait", 1.0],
		["shot", "1falls"],
		["wait", 1.0],
		["let"],
		["shot", "2lies"],
		["go", Vector3(-9.8, 0, -72.5), Vector3(-13.8, 1.0, -64.6)],
		["hold", 1.2],
		["shot", "3tractor"],
		["let"],
	],
	"beacon":
	[
		["take", 7],
		["go", Vector3(-1.2, 0, -5.6), Vector3(-13.0, 5.7, -5.6)],
		["hold", 0.1],
		["let"],
		["go", Vector3(1.6, 0, 7.5), Vector3(-11.5, 4.2, -6.0)],
		["wait", 1.6],
		["shot", "0smoke"],
		["wait", 1.35],
		["shot", "1bomb"],
		["wait", 0.62],
		["shot", "2"],
		["wait", 0.12],
		["shot", "3"],
		["wait", 0.35],
		["shot", "4"],
		["wait", 1.0],
		["shot", "5"],
		["wait", 3.0],
		["shot", "6"],
	],
	"tower":
	[
		["go", Vector3(16.2, 0, -23.8), Vector3(17.4, 0.9, -23.8)],
		["put"],
		["go", Vector3(17.0, 0, -21.8), Vector3(17.7, 0.9, -23.1)],
		["put"],
		["go", Vector3(17.0, 0, -25.8), Vector3(17.7, 0.9, -24.5)],
		["put"],
		["go", Vector3(-3.0, 0, -20), Vector3(16, 5.4, -25)],
		["bang"],
		["wait", 1.5],
		["shot", "1"],
		["wait", 1.0],
		["shot", "2"],
		["wait", 0.7],
		["shot", "3"],
		["wait", 3.5],
		["shot", "4"],
	],
	"izba":
	[
		["go", Vector3(-8.0, 0, -4.7), Vector3(-9.5, 0.9, -4.7)],
		["put"],
		["go", Vector3(-13.0, 0, -9.3), Vector3(-13.0, 0.9, -7.7)],
		["put"],
		["go", Vector3(-8.0, 0, -7.2), Vector3(-9.5, 0.9, -7.2)],
		["put"],
		["go", Vector3(-0.6, 0, -9.5), Vector3(-12, 2.0, -5.5)],
		["bang"],
		["wait", 0.5],
		["shot", "1"],
		["wait", 1.5],
		["shot", "2"],
		["wait", 5.0],
		["shot", "3"],
		["go", Vector3(-5.0, 0, -9.5), Vector3(-13, 1.0, -5.5)],
		["shot", "4"],
	],
	"close":
	[
		["go", Vector3(-1.5, 0, 24.5), Vector3(-10, 4.0, 11)],
		["shot", "0roof"],
		["go", Vector3(-9.8, 0, -69.5), Vector3(-13.8, 1.0, -64.6)],
		["shot", "1tractor"],
		["go", Vector3(-18.6, 0, -62.0), Vector3(-13.8, 1.0, -64.6)],
		["shot", "2tractor"],
		["go", Vector3(0.6, 0, -8), Vector3(3.6, 6.0, -18)],
		["shot", "3wires"],
	],
	"yards1":
	[
		["go", Vector3(-7.4, 0, 13), Vector3(-18, 2.0, 12)],
		["shot", "0izba"],
		["go", Vector3(-13.6, 0, -1.6), Vector3(-24, 0.6, 6)],
		["shot", "1garden"],
		["go", Vector3(-9.0, 0, -14.2), Vector3(-24, 1.5, -10)],
		["shot", "2yard"],
		["go", Vector3(-7.4, 0, -26), Vector3(-16, 1.8, -24)],
		["shot", "3cottage"],
	],
	"yards2":
	[
		["go", Vector3(6.6, 0, 9.4), Vector3(12, 1.8, 4)],
		["shot", "0veranda"],
		["go", Vector3(4.6, 0, -30), Vector3(18, 3.4, -36)],
		["shot", "1office"],
		["go", Vector3(-10.0, 0, -62), Vector3(-20, 2.0, -74)],
		["shot", "2farm"],
		["go", Vector3(13.5, 0, -48.5), Vector3(20, 1.2, -56)],
		["shot", "3glass"],
	],
	"rooms":
	[
		["go", Vector3(-15.4, 0.6, 5.8), Vector3(-10, 1.5, 11.6)],
		["shot", "0izba"],
		["go", Vector3(-13.6, 0.4, -24.6), Vector3(-10.5, 1.2, -20)],
		["shot", "1cottage"],
		["go", Vector3(18.6, 0.6, -34.0), Vector3(23, 1.6, -30)],
		["shot", "2office"],
		["go", Vector3(-15.5, 0.1, -72.5), Vector3(-22, 1.5, -70)],
		["shot", "3barn"],
	],
	"street":
	[
		["shot", "0start"],
		["go", Vector3(-0.6, 0, 8), Vector3(-4, 1.8, -20)],
		["shot", "1street"],
		["go", Vector3(-1.0, 0, -22), Vector3(12, 3.0, -36)],
		["shot", "2square"],
		["go", Vector3(0.5, 0, -44), Vector3(-10, 2.0, -64)],
		["shot", "3farm"],
	],
	"fab_street":
	[
		["shot", "0start"],
		["go", Vector3(1.4, 0, 17), Vector3(-6, 4.0, -20)],
		["shot", "1street"],
		["go", Vector3(-1.0, 0, -8), Vector3(6, 4.0, -36)],
		["shot", "2halls"],
		["go", Vector3(0.8, 0, -52), Vector3(-1, 3.0, 0)],
		["shot", "3back"],
	],
	"fab_yards":
	[
		["go", Vector3(-5.4, 0, 24.4), Vector3(-20, 4.0, 19)],
		["shot", "0office"],
		["go", Vector3(25.4, 0, 31), Vector3(34, 2.4, 14)],
		["shot", "1bricks"],
		["go", Vector3(38.6, 0, -10), Vector3(41, 2.0, 20)],
		["shot", "2siding"],
		["go", Vector3(-28.5, 0, 14.6), Vector3(-40, 1.6, 26)],
		["shot", "3garage"],
	],
	"fab_north":
	[
		["go", Vector3(22.0, 0, -42.4), Vector3(34, 1.8, -41.4)],
		["shot", "0fuel"],
		["go", Vector3(-27.4, 3.0, -44.6), Vector3(0, 4.0, -18)],
		["shot", "1heap"],
		["go", Vector3(-27.8, 0, 3.4), Vector3(-29, 3.4, -20)],
		["shot", "2silos"],
		["go", Vector3(-40, 0, -40), Vector3(8, 4.0, 0)],
		["shot", "3corner"],
	],
	"fab_rooms":
	[
		["go", Vector3(11.0, 0, -14), Vector3(17, 2.4, -34)],
		["shot", "0kiln"],
		["go", Vector3(-17.0, 0, -2.6), Vector3(-23, 2.4, -16)],
		["shot", "1press"],
		["go", Vector3(20.0, 0, -34), Vector3(13, 2.4, -12)],
		["shot", "2kiln"],
		["go", Vector3(-24.0, 0, -18), Vector3(-17, 2.4, -2)],
		["shot", "3press"],
	],
	"fab_stack":
	[
		["go", Vector3(10.4, 0, -4.0), Vector3(11.6, 1.3, -4.4)],
		["put"],
		["go", Vector3(10.4, 0, -6.2), Vector3(11.6, 1.3, -5.8)],
		["put"],
		["go", Vector3(-2.0, 0, 27), Vector3(5, 9.0, -8)],
		["shot", "0stands"],
		["bang"],
		["wait", 4.8],
		["shot", "1"],
		["wait", 0.8],
		["shot", "2"],
		["wait", 0.7],
		["shot", "3"],
		["wait", 0.8],
		["shot", "4"],
		["wait", 3.0],
		["shot", "5"],
	],
	"fab_fuel":
	[
		["go", Vector3(25.6, 0, -40.4), Vector3(26.4, 0.7, -42.3)],
		["put"],
		["go", Vector3(19.6, 0, -37.8), Vector3(32, 2.8, -42)],
		["shot", "0stands"],
		["bang"],
		["wait", 0.3],
		["shot", "1"],
		["wait", 0.25],
		["shot", "2"],
		["wait", 0.25],
		["shot", "3"],
		["wait", 0.35],
		["shot", "4"],
		["wait", 3.5],
		["shot", "5"],
	],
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
	var place := "gyms/test_ground" if args.size() < 3 else args[2]
	_scene = load("res://scenes/%s.tscn" % place).instantiate()
	root.add_child(_scene)
	root.msaa_3d = Viewport.MSAA_DISABLED  # software rendering is slow enough
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	_player = _scene.get_node("Player")
	(_scene.get_node("Demolition") as Demolition).patient = true
	_scene.get_node("FrameKeeper").process_mode = Node.PROCESS_MODE_DISABLED
	RenderingServer.render_loop_enabled = false
	while not _scene.get("ready_to_play"):
		await process_frame
	print("built in %d ms" % Time.get_ticks_msec())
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


## Keeps the button pressed for so long.
func _do_hold(step: Array) -> void:
	_player.tool().press()
	await _wait(step[1])


func _do_let(_step: Array) -> void:
	_player.tool().release()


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
