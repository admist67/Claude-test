class_name FrameKeeper
extends Node
## Keeps the picture smooth. While a lot is falling the physics ticks half as often, in between
## everything is drawn on its way. When frames still get late fewer pieces may move at once, and
## only if it is the graphics chip that lags the 3D view is drawn coarser, with shadows and small
## detail near the eye only. All of it is taken back when the phone has caught up.

const SCALES: Array[float] = [1.0, 0.9, 0.8, 0.7]
## Metres up to which things throw shadows.
const SHADOWS: Array[float] = [48.0, 42.0, 36.0, 30.0]
## Milliseconds per frame that are too slow, and that leave room for a better picture.
const LATE := 20.5
const EASY := 17.6
const JUDGE := 0.25
const CALM := 1.0
## Milliseconds of the graphics chip per frame from which it is the one to blame.
const HEAVY_PICTURE := 12.5
## A finer picture that had to be taken back this soon is not tried again for a while.
const HASTY := 5.0
const PATIENCE := 40.0
const TICKS := 60
const FEW_TICKS := 30
## So many moving pieces make the ticks rare, and so few make them frequent again.
const CROWD := 60
const HANDFUL := 30

var demolition: Demolition
var sun: DirectionalLight3D
var level := 0
## Averages of the last quarter of a second, milliseconds. The chip's is 0 if the phone hides it.
var frame_ms := 0.0
var picture_ms := 0.0

var _time := 0.0
var _frames := 0
var _picture := 0.0
var _calm := 0.0
var _clock := 0.0
var _refined_at := -HASTY
var _finest := 0
var _finest_until := 0.0
var _view: RID


func _ready() -> void:
	_view = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_view, true)
	use(0)


func _exit_tree() -> void:
	Engine.physics_ticks_per_second = TICKS
	RenderingServer.global_shader_parameter_set(&"fineness", 1.0)


func _process(delta: float) -> void:
	_mind_the_ticks()
	_time += delta / Engine.time_scale
	_frames += 1
	_picture += RenderingServer.viewport_get_measured_render_time_gpu(_view)
	if _time < JUDGE:
		return
	frame_ms = _time * 1000.0 / _frames
	picture_ms = _picture / _frames
	_clock += _time
	_time = 0.0
	_frames = 0
	_picture = 0.0
	demolition.ease = clampf(demolition.ease + (0.1 if frame_ms < LATE else -0.25), 0.0, 1.0)
	if _clock > _finest_until:
		_finest = 0
	if frame_ms > LATE:
		_calm = 0.0
		if picture_ms == 0.0 or picture_ms > HEAVY_PICTURE:
			_coarser()
	elif frame_ms < EASY and _has_room():
		_calm += JUDGE
		if _calm > CALM and level > _finest:
			_calm = 0.0
			_refined_at = _clock
			use(level - 1)
	else:
		_calm = 0.0


func _has_room() -> bool:
	return picture_ms < HEAVY_PICTURE if picture_ms > 0.0 else demolition.moving_count() < CROWD


## Goes at once to where the picture should fit in: every change costs a hitch of its own.
func _coarser() -> void:
	var last := SCALES.size() - 1
	if level >= last:
		return
	var next := level + 1
	var fits := HEAVY_PICTURE / maxf(picture_ms, HEAVY_PICTURE) * SCALES[level] * SCALES[level]
	while picture_ms > 0.0 and next < last and SCALES[next] * SCALES[next] > fits:
		next += 1
	if _clock - _refined_at < HASTY:
		_finest = level + 1
		_finest_until = _clock + PATIENCE
	use(next)


func _mind_the_ticks() -> void:
	var moving := demolition.moving_count()
	if moving > CROWD:
		Engine.physics_ticks_per_second = FEW_TICKS
	elif moving < HANDFUL:
		Engine.physics_ticks_per_second = TICKS


func use(new_level: int) -> void:
	level = new_level
	get_viewport().scaling_3d_scale = SCALES[level]
	RenderingServer.global_shader_parameter_set(&"fineness", 1.0 if level == 0 else 0.0)
	if sun:
		sun.directional_shadow_max_distance = SHADOWS[level]
