extends Label
## FPS, draw calls, triangles, renderer, GPU and screen size: what the phone really runs.

var _wait := 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	var s := DisplayServer.window_get_size()
	text = (
		"%d FPS · %d dc · %dk tri · %s · %s · %d×%d"
		% [
			roundi(Engine.get_frames_per_second()),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			roundi(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
			RenderingServer.get_current_rendering_method(),
			RenderingServer.get_video_adapter_name(),
			s.x,
			s.y,
		]
	)
