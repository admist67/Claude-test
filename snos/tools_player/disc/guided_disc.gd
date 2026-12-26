class_name GuidedDisc
extends FlyingDisc
## A blade on a lead: as long as the launcher tells it where to, it bends its way there and leaves a
## glowing line behind. Let go, it flies on straight like any other.

const CRUISE := 23.0
## In a tight turn it is slower, so that it gets round the corner of a house.
const TURNING := 12.0
const SLOWEST := 7.0
const PICKS_UP := 34.0
## Radians a second, at most.
const TURN := deg_to_rad(140.0)
## Seconds the lead holds.
const LEASH := 5.0
## Radians a second in which the blade rolls to stand square to the grain of what it flies at.
const ROLLS := 4.0
## The glowing line: seconds after which it has faded, and how wide it is.
const GLOWS := 0.75
const WIDE := 0.06
const GLOW := Color(0.16, 1.0, 0.1)

## Where it is led to, and what its blade shall be square to there.
var target := Vector3.ZERO
var grain := Vector3.UP
## Seconds; nothing leads it any more at 0.
var leash := LEASH

var _line := PackedVector3Array()
var _strip := ImmediateMesh.new()

@onready var _trail: MeshInstance3D = $Trail


func _ready() -> void:
	super()
	_trail.mesh = _strip
	# Something to draw at once: the shader is warmed up with it.
	_line.append_array([Vector3.ZERO, Vector3.BACK * 0.3])
	_draw_line(Vector3.BACK * 0.3)
	_line.clear()


func launch(site: Worksite, from: Vector3, speed: Vector3) -> void:
	super(site, from, speed)
	_slowest = SLOWEST
	_streak.visible = false  # straight behind it, but the line shows the bend
	set_process(true)


func _physics_process(delta: float) -> void:
	leash = maxf(leash - delta, 0.0)
	if leash > 0.0:
		_steer(delta)
	_line.append(global_position)
	if _line.size() > int(GLOWS * Engine.physics_ticks_per_second):
		_line.remove_at(0)
	super(delta)


## On its own it picks up what it needs to fly on.
func let_go() -> void:
	leash = 0.0
	velocity = velocity.normalized() * maxf(velocity.length(), CRUISE)


func _steer(delta: float) -> void:
	var way := velocity.normalized()
	var to := (target - global_position).normalized()
	if to == Vector3.ZERO:
		return
	var angle := way.angle_to(to)
	if angle > 0.002:
		var axis := way.cross(to)
		if axis.length() < 0.001:  # straight behind it: round to the side
			axis = up
		way = way.rotated(axis.normalized(), minf(angle, TURN * delta))
	var fast := lerpf(CRUISE, TURNING, smoothstep(0.1, 0.9, angle))
	velocity = way * move_toward(velocity.length(), fast, PICKS_UP * delta)
	velocity.y += gravity * delta  # the lead carries it
	var square := grain - way * grain.dot(way)
	if square.length() > 0.35:
		square = square.normalized()
		if square.dot(up) < 0.0:  # the blade has two sides
			square = -square
		var off := up.angle_to(square)
		if off > 0.001:
			up = up.slerp(square, minf(ROLLS * delta / off, 1.0)).normalized()
	_face()


func _process(delta: float) -> void:
	if is_physics_processing():
		_draw_line(get_global_transform_interpolated().origin)
	else:
		super(delta)


func _draw_line(end: Vector3) -> void:
	_strip.clear_surfaces()
	if _line.size() < 2:
		return
	var eye := get_viewport().get_camera_3d()
	var from := eye.global_position if eye else end + Vector3.UP
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var count := _line.size()
	for i in count:
		var at := _line[i] if i < count - 1 else end
		var way := (end - _line[i - 1]) if i == count - 1 else (_line[i + 1] - at)
		var side := way.cross(from - at).normalized() * WIDE * (0.25 + 0.75 * i / count)
		_strip.surface_set_color(Color(GLOW, pow(i / float(count), 1.5)))
		_strip.surface_add_vertex(at - side)
		_strip.surface_add_vertex(at + side)
	_strip.surface_end()


func _stick(hit: Dictionary, blow: float) -> bool:
	_end_line()
	return super(hit, blow)


func _drop() -> RigidBody3D:
	_end_line()
	return super()


func _end_line() -> void:
	leash = 0.0
	_strip.clear_surfaces()
