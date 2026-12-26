class_name StoneCut
extends Scars
## The line that a diamond chain leaves in stone.

const LONG := 0.18
const WIDE := 0.05
const STEP := 0.06
## What is farther from the last mark than this is a new cut.
const NEW := 0.5

var _end := Vector3.INF
var _normal := Vector3.ZERO


func _init() -> void:
	var look := ShaderMaterial.new()
	look.shader = preload("res://tools_player/saw/cut.gdshader")
	var line := PlaneMesh.new()
	line.orientation = PlaneMesh.FACE_Z
	line.size = Vector2.ONE
	super(line, look, 160)


## The next touch begins another line.
func lift() -> void:
	_end = Vector3.INF


## How far a point is from the end of the line; nothing if it begins a new one.
func moved(to: Vector3) -> Vector3:
	return to - _end if to.distance_to(_end) < NEW else Vector3.ZERO


## The blade is at `at` now, square to `across`.
func draw(spot: Dictionary, at: Vector3, normal: Vector3, across: Vector3) -> void:
	var from := _end
	var to := at
	var went := at.distance_to(_end)
	if went < STEP:
		return
	if went > NEW or normal.dot(_normal) < 0.95:
		var along := normal.cross(across).normalized() * LONG * 0.5
		from = at - along
		to = at + along
	_end = at
	_normal = normal
	var way := to - from
	var turned := Basis(way, normal.cross(way).normalized() * WIDE, normal)
	put(spot, Transform3D(turned, (from + to) * 0.5 + normal * 0.006))
