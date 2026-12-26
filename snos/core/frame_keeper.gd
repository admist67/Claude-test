class_name FrameKeeper
extends Node
## Keeps the picture smooth. While a lot is falling the physics ticks half as often, in between
## everything is drawn on its way. When frames still get late fewer pieces may move at once, and
## only if it is the graphics chip that lags the 3D view is drawn coarser, with shadows and small
## detail near the eye only. All of it is taken back when the phone has caught up.
## A phone slows its chip down while the view is light, and after a sharp turn to a heavy one it
## needs a second or two to speed up: then the view gets coarser at once, for that long only.
## All this happens between the finest and the coarsest picture the player's settings allow.

const SCALES: Array[float] = [1.0, 0.9, 0.8, 0.7]
## Metres up to which things throw shadows.
const SHADOWS: Array[float] = [42.0, 38.0, 34.0, 30.0]
## Small detail near the eye is left out from the level after this one.
const DETAILED := 1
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
## So many frames in a row that the chip cannot make in time are a jump of its load.
const JUMP := 3
const TOO_LONG := 17.5
## A finer picture is a small jump of its own; the chip gets this long to follow.
const GRACE := 0.6
## A finer picture that had to be taken back this soon is not tried again for a while.
const HASTY := 5.0
const PATIENCE := 40.0
const TICKS := 60
const FEW_TICKS := 30
## So many moving pieces make the ticks rare, and so few make them frequent again.
const CROWD := 60
const HANDFUL := 30

## None in a view where nothing breaks.
var demolition: Demolition
var sun: DirectionalLight3D
## What grows on it is drawn less far in the thrifty quality.
var map: Node3D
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
var _jump := 0
var _jump_ms := 0.0
var _jump_picture := 0.0
var _shade := 0
var _detail := 1.0
var _clock := 0.0
var _refined_at := -HASTY
var _finest := 0
var _finest_until := 0.0
var _quality: Dictionary = Settings.QUALITY[0]
## How many times longer a frame may take when the player wants 30 pictures a second.
var _slack := 1.0


func _ready() -> void:
	parts = FrameParts.new(get_tree())
	Settings.news.changed.connect(_on_setting)
	take_quality()


func _exit_tree() -> void:
	Settings.news.changed.disconnect(_on_setting)
	parts.stop()
	get_viewport().scaling_3d_scale = 1.0
	Engine.physics_ticks_per_second = TICKS
	RenderingServer.global_shader_parameter_set(&"fineness", 1.0)


func _process(delta: float) -> void:
	_mind_the_ticks()
	# The engine never tells more than two ticks, however long the frame was.
	var passed := maxf(delta / Engine.time_scale, parts.whole / 1000.0)
	_clock += passed
	_show_detail(passed)
	if _load_jumped():
		_start_over()
		return
	_time += passed
	_frames += 1
	_picture += parts.picture
	_busy += parts.busy()
	if _time < JUDGE:
		return
	frame_ms = _time * 1000.0 / _frames
	picture_ms = _picture / _frames
	busy_ms = _busy / _frames
	_start_over()
	var change := 0.1 if frame_ms < LATE * _slack else -0.25
	if demolition:
		demolition.ease = clampf(demolition.ease + change, 0.0, _quality.ease)
	_judge()


func _start_over() -> void:
	_time = 0.0
	_frames = 0
	_picture = 0.0
	_busy = 0.0


## True if the picture has just been made coarser because of a sudden load.
func _load_jumped() -> bool:
	if parts.picture < TOO_LONG * _slack or parts.picture < parts.busy():
		_jump = 0
		_jump_ms = 0.0
		_jump_picture = 0.0
		return false
	_jump += 1
	_jump_ms += parts.whole
	_jump_picture += parts.picture
	# The chip works on several frames at once, so a long time alone does not make them late.
	if _jump < JUMP or _jump_ms < EASY * _slack * _jump or _clock - _refined_at < GRACE:
		return false
	var picture := _jump_picture / _jump
	_jump = 0
	_jump_ms = 0.0
	_jump_picture = 0.0
	if level >= _coarsest():
		return false
	if _clock - _refined_at < HASTY:
		# Mostly the view has changed again; only if it goes on and on the chip is too weak for it.
		_finest = mini(_finest + 1, level + 1)
		_finest_until = _clock + PATIENCE
	_lagging = 0.0
	_calm = 0.0
	use(_fitting(picture), _shade)
	return true


func _judge() -> void:
	if _clock > _finest_until:
		_finest = _quality.finest
	var late := frame_ms > LATE * _slack
	_lagging = _lagging + JUDGE if late and _chip_lags() else 0.0
	if _lagging > LAGS:
		_lagging = 0.0
		_coarser()
	if frame_ms < EASY * _slack and _moving() < CROWD:
		_calm += JUDGE
		if _calm > CALM and level > _finest:
			_calm = 0.0
			_refined_at = _clock
			use(level - 1, _shade)
	else:
		_calm = 0.0


## Late frames alone do not tell whose fault it is, and neither does the chip's time alone.
func _chip_lags() -> bool:
	if picture_ms == 0.0:
		return busy_ms < FITS * _slack
	return picture_ms > HEAVY_PICTURE * _slack and picture_ms > busy_ms


func _coarser() -> void:
	if level >= _coarsest():
		return
	if _clock - _refined_at < HASTY:
		_finest = level + 1
		_finest_until = _clock + PATIENCE
	use(_fitting(picture_ms))


## The level at which the picture should fit in; at once, since every change costs a hitch.
func _fitting(picture: float) -> int:
	var next := level + 1
	var room := FITS * _slack
	var fits := room / maxf(picture, room) * SCALES[level] * SCALES[level]
	while picture > 0.0 and next < _coarsest() and SCALES[next] * SCALES[next] > fits:
		next += 1
	return mini(next, _coarsest())


func _coarsest() -> int:
	return _quality.coarsest


## Comes and goes smoothly: it is right before the eyes.
func _show_detail(passed: float) -> void:
	var wanted := 1.0 if level <= DETAILED else 0.0
	if _detail != wanted:
		_detail = move_toward(_detail, wanted, passed * 2.0)
		RenderingServer.global_shader_parameter_set(&"fineness", _detail)


func _moving() -> int:
	return demolition.moving_count() if demolition else 0


func _mind_the_ticks() -> void:
	var moving := _moving()
	if moving > CROWD:
		Engine.physics_ticks_per_second = FEW_TICKS
	elif moving < HANDFUL:
		Engine.physics_ticks_per_second = TICKS


## The finest picture, and no memory of what was too much.
func start_afresh() -> void:
	_finest = _quality.finest
	_finest_until = 0.0
	_refined_at = _clock - HASTY
	_calm = 0.0
	_lagging = 0.0
	use(_finest)


## Looks up what the player allows. Call it again once the map is there: its plants listen too.
func take_quality() -> void:
	_quality = Settings.quality()
	_slack = TICKS / float(Settings.value("fps"))
	if demolition:
		demolition.ease = _quality.ease
	if map:
		for field: MultiMeshInstance3D in map.find_children(
			"*", "MultiMeshInstance3D", true, false
		):
			if field.visibility_range_end > 0.0:
				if not field.has_meta(&"drawn_to"):
					field.set_meta(&"drawn_to", field.visibility_range_end)
				field.visibility_range_end = field.get_meta(&"drawn_to") * _quality.grass
	start_afresh()


func _on_setting(key: String) -> void:
	if key in ["quality", "fps"]:
		take_quality()


## `shade` is the level for the shadows: for a moment's help they stay as they are.
func use(new_level: int, shade := new_level) -> void:
	level = new_level
	_shade = mini(shade, level)
	get_viewport().scaling_3d_scale = SCALES[level]
	if sun:
		sun.directional_shadow_max_distance = SHADOWS[_shade] * float(_quality.shadows)
