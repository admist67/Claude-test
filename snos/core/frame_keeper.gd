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
const CALM := 1.5
## Milliseconds of the graphics chip per frame that fit in, and from which it may be to blame.
const FITS := 13.0
const HEAVY_PICTURE := 16.0
## It is to blame only if it lags this long: a phone needs a moment to speed the chip up.
const LAGS := 0.9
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
var parts: FrameParts
var level := 0
## Averages of the last quarter of a second, milliseconds.
var frame_ms := 0.0
var picture_ms := 0.0
var busy_ms := 0.0

var _time := 0.0
var _frames := 0
var _picture := 0.0
var _busy := 0.0
var _lagging := 0.0
var _calm := 0.0
var _clock := 0.0
var _refined_at := -HASTY
var _finest := 0
var _finest_until := 0.0


func _ready() -> void:
	parts = FrameParts.new(get_tree())
	use(0)


func _exit_tree() -> void:
	Engine.physics_ticks_per_second = TICKS
	RenderingServer.global_shader_parameter_set(&"fineness", 1.0)


func _process(delta: float) -> void:
	_mind_the_ticks()
	# The engine never tells more than two ticks, however long the frame was.
	_time += maxf(delta / Engine.time_scale, parts.whole / 1000.0)
	_frames += 1
	_picture += parts.picture
	_busy += parts.busy()
	if _time < JUDGE:
		return
	frame_ms = _time * 1000.0 / _frames
	picture_ms = _picture / _frames
	busy_ms = _busy / _frames
	_clock += _time
	_time = 0.0
	_frames = 0
	_picture = 0.0
	_busy = 0.0
	demolition.ease = clampf(demolition.ease + (0.1 if frame_ms < LATE else -0.25), 0.0, 1.0)
	_judge()


func _judge() -> void:
	if _clock > _finest_until:
		_finest = 0
	var late := frame_ms > LATE
	_lagging = _lagging + JUDGE if late and _chip_lags() else 0.0
	if _lagging > LAGS:
		_lagging = 0.0
		_coarser()
	if frame_ms < EASY and demolition.moving_count() < CROWD:
		_calm += JUDGE
		if _calm > CALM and level > _finest:
			_calm = 0.0
			_refined_at = _clock
			use(level - 1)
	else:
		_calm = 0.0


## Late frames alone do not tell whose fault it is, and neither does the chip's time alone.
func _chip_lags() -> bool:
	if picture_ms == 0.0:
		return busy_ms < FITS
	return picture_ms > HEAVY_PICTURE and picture_ms > busy_ms


## Goes at once to where the picture should fit in: every change costs a hitch of its own.
func _coarser() -> void:
	var last := SCALES.size() - 1
	if level >= last:
		return
	var next := level + 1
	var fits := FITS / maxf(picture_ms, FITS) * SCALES[level] * SCALES[level]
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
