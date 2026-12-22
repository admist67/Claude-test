class_name FrameKeeper
extends Node
## Holds the frame rate: when frames come late it draws the 3D picture a little smaller, and tries
## the full size again later. Buttons and text are not touched.

const STEP := 0.08
const LEAST := 0.68
const PATIENCE := 2.0
## A busy GPU is worth helping; when it is not the one that is late, a smaller picture is no use.
const GPU_BUSY_MS := 9.0

@export var wanted_fps := 60.0

var full_scale := 1.0
var gpu_ms := 0.0
var cpu_ms := 0.0

var _time := 0.0
var _frames := 0
var _late := 0.0
var _calm := 0.0
var _retry := 20.0


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


## Call after the graphics level has changed.
func reset() -> void:
	full_scale = get_viewport().scaling_3d_scale
	_time = 0.0
	_frames = 0
	_late = -2.0
	_calm = 0.0
	_retry = 20.0


func share() -> float:
	return get_viewport().scaling_3d_scale / full_scale


func _process(delta: float) -> void:
	var screen := get_viewport().get_viewport_rid()
	gpu_ms = lerpf(gpu_ms, RenderingServer.viewport_get_measured_render_time_gpu(screen), 0.05)
	cpu_ms = lerpf(cpu_ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.05)
	_time += delta
	_frames += 1
	if _time < 1.0:
		return
	var fps := _frames / _time
	var span := _time
	_time = 0.0
	_frames = 0
	if not Settings.hold_fps or get_tree().paused:
		return
	if fps < wanted_fps * 0.94:
		_calm = 0.0
		_late += span
		if _late >= PATIENCE and (gpu_ms <= 0.0 or gpu_ms > GPU_BUSY_MS):
			_late = 0.0
			_set_share(share() - STEP)
	else:
		_late = minf(_late, 0.0)
		_calm += span
		if _calm > _retry and share() < 0.999:
			_calm = 0.0
			_retry *= 2.0
			_set_share(share() + STEP)


func _set_share(value: float) -> void:
	get_viewport().scaling_3d_scale = clampf(value, LEAST, 1.0) * full_scale
