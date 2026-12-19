extends Label
## FPS, renderer, GPU and screen size in the corner: what the phone really runs.

var _wait := 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	var s := DisplayServer.window_get_size()
	text = (
		"%d FPS · %s · %s · %d×%d"
		% [
			roundi(Engine.get_frames_per_second()),
			RenderingServer.get_current_rendering_method(),
			RenderingServer.get_video_adapter_name(),
			s.x,
			s.y,
		]
	)
