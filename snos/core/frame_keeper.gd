class_name FrameKeeper
extends Node
## Keeps the picture smooth: when frames get late it draws the 3D view coarser and lets fewer
## pieces move at once, and takes that back when the phone has caught up.

signal changed(scale: float)

const SCALES: Array[float] = [0.9, 0.75, 0.6]
## Milliseconds per frame that are too slow, and that leave room for a better picture.
const LATE := 20.5
const EASY := 17.4
const JUDGE := 0.25
const CALM := 3.0

var demolition: Demolition
var level := 0

var _time := 0.0
var _frames := 0
var _calm := 0.0


func _ready() -> void:
	_use(0)


func _process(delta: float) -> void:
	_time += delta / Engine.time_scale
	_frames += 1
	if _time < JUDGE:
		return
	var spent := _time * 1000.0 / _frames
	_time = 0.0
	_frames = 0
	demolition.ease = clampf(demolition.ease + (0.1 if spent < LATE else -0.25), 0.0, 1.0)
	if spent > LATE:
		_calm = 0.0
		if level < SCALES.size() - 1:
			_use(level + 1)
	elif spent < EASY and demolition.moving_count() < 20:
		_calm += JUDGE
		if _calm > CALM and level > 0:
			_calm = 0.0
			_use(level - 1)


func _use(new_level: int) -> void:
	level = new_level
	get_viewport().scaling_3d_scale = SCALES[level]
	changed.emit(SCALES[level])
