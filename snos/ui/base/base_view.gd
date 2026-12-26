class_name BaseView
extends Node3D
## The yard of the brigade behind the pages of the menu: the map BaseMap, only to be looked at.
## What the career has brought is up to date after refresh().

## Everything stands and the camera has begun to drift.
signal ready_to_show

## The camera drifts this far to both sides, and a whole swing takes so many seconds.
const DRIFT := Vector3(0.45, 0.08, 0.0)
const SWING := 38.0
const NEAR_DRIFT := 0.35
## Seconds from one view to another.
const WALK := 1.25

## False while the menu covers the picture: then nothing is drawn.
var shown := true:
	set(value):
		shown = value
		get_viewport().disable_3d = not value

var _map: BaseMap
var _time := 0.0
var _leaning := 0.0
var _drifts := false
var _looks_at := &""
var _from := BaseLayout.VIEWS[&""]
var _to := BaseLayout.VIEWS[&""]
var _part := 1.0
var _calm := 1.0
var _walk: Tween

@onready var _camera: Camera3D = $Camera
@onready var _keeper: FrameKeeper = $FrameKeeper


func _ready() -> void:
	_map = (load("res://maps/base/base.tscn") as PackedScene).instantiate()
	_map.is_view = true
	add_child(_map)
	var ground := _map.ground()
	($Daylight as Daylight).apply(StyleVariants.named(_map.look), ground)
	($Ground as MeshInstance3D).material_override = ground
	_camera.fov = BaseLayout.WIDE
	_keeper.sun = $Daylight/Sun
	_move()
	await _map.build(null)
	_keeper.map = _map
	_keeper.take_quality()
	_drifts = true
	ready_to_show.emit()


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func _process(delta: float) -> void:
	if _drifts:
		_time += delta
	_move()


## Another screen has come in: the view steps aside a little.
func lean(to: float) -> void:
	Look.motion(self).tween_property(self, "_leaning", to, 0.7)


## Tools, trophies and the excavator as they are in the career now.
func refresh() -> void:
	await _map.earned.refresh()


## What the label of &"tools", &"excavator", &"trophies", &"orders" or &"range" points at.
func spot(what: StringName) -> Vector3:
	return BaseLayout.SPOTS[what]


func camera() -> Camera3D:
	return _camera


## Walks up to one of these things, with &"" back to where one sees them all.
func look_to(what: StringName) -> void:
	if what == _looks_at:
		return
	_from = _view()
	_looks_at = what
	_to = BaseLayout.VIEWS[what]
	_part = 0.0
	if _walk:
		_walk.kill()
	_walk = Look.motion(self).set_parallel()
	_walk.tween_property(self, "_part", 1.0, WALK).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_IN_OUT
	)
	_walk.tween_property(self, "_calm", 1.0 if what == &"" else NEAR_DRIFT, WALK)


## Eyes and target now, and where to turn off if another view is asked for on the way.
func _view() -> Array:
	var target: Vector3 = (_from[1] as Vector3).lerp(_to[1], _part)
	return [way(_from, _to, _part), target, (_from[2] as Vector3).lerp(_to[2], _part)]


static func way(from: Array, to: Array, part: float) -> Vector3:
	return (from[0] as Vector3).bezier_interpolate(from[2], to[2], to[0], part)


func _move() -> void:
	var view := _view()
	var eyes: Vector3 = view[0]
	var target: Vector3 = view[1]
	var swing := sin(_time * TAU / SWING) * DRIFT.x * _calm + _leaning
	var aside := (target - eyes).cross(Vector3.UP).normalized() * swing
	eyes += aside + Vector3.UP * sin(_time * 0.21) * DRIFT.y * _calm
	_camera.look_at_from_position(eyes, target)
