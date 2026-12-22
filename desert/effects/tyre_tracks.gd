class_name TyreTracks
extends MultiMeshInstance3D
## Prints of every wheel as a ring of short strips lying on the ground: the oldest give way to the
## newest. Strip data: colour of the ground and depth; custom x sunlight, y length so far.

const STEP := 0.42
const JUMP := 2.5
const LIFT := 0.028
const FADE_TAIL := 160

@export_range(64, 4096) var length := 1800

var _next := 0
var _from: Dictionary[Wheel, Vector3] = {}
var _side: Dictionary[Wheel, Vector3] = {}
var _run: Dictionary[Wheel, float] = {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var strip := PlaneMesh.new()
	strip.size = Vector2.ONE
	strip.material = ShaderMaterial.new()
	strip.material.shader = preload("res://shaders/tyre_track.gdshader")
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = strip
	multimesh.instance_count = length
	custom_aabb = AABB(Vector3(-4096.0, -100.0, -4096.0), Vector3(8192.0, 300.0, 8192.0))
	clear()


func clear() -> void:
	for i in length:
		multimesh.set_instance_transform(
			i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
		)
	_from.clear()


## Call every physics frame.
func receive_shadow(map: Texture2D) -> void:
	(multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(
		"vehicle_soft", map
	)


func follow(vehicle: Vehicle) -> void:
	for w in vehicle.wheels:
		var is_marking := w.touching and not w.on_rock and w.surface.print_depth > 0.02
		if not is_marking:
			_from.erase(w)
			continue
		if not _from.has(w):
			_from[w] = w.point
			_side[w] = Vector3.ZERO
			continue
		var way := w.point - _from[w]
		if way.length() < STEP:
			continue
		if way.length() < JUMP:
			_press(vehicle, w, way)
		_from[w] = w.point


func _press(vehicle: Vehicle, w: Wheel, way: Vector3) -> void:
	var g := vehicle.ground
	var middle := _from[w] + way * 0.5
	g.sample(middle.x, middle.z)
	var up := g.up
	var along := (way - up * way.dot(up)).normalized()
	var side := along.cross(up)
	# A sliding wheel leaves a trace as wide as its footprint across the way.
	var face := vehicle.global_basis.z.rotated(vehicle.global_basis.y, -w.steer)
	var broad := w.width + absf(face.dot(side)) * w.radius
	var size := Vector3(broad * 1.15, 1.0, way.length() * 1.12)
	var stand := Basis(side, up, -along)
	stand = stand * Basis.from_scale(size)
	var at := Vector3(middle.x, g.y, middle.z) + up * LIFT
	multimesh.set_instance_transform(_next, Transform3D(stand, at))
	var tone := g.color(middle.x, middle.z).srgb_to_linear()
	var load := clampf(w.load / w.static_load, 0.4, 1.3)
	tone.a = clampf(w.surface.print_depth * load * (0.75 + 0.25 * minf(w.slip, 1.5)), 0.0, 1.0)
	multimesh.set_instance_color(_next, tone)
	_run[w] = fmod(_run.get(w, 0.0) + way.length(), 512.0)
	multimesh.set_instance_custom_data(
		_next, Color(g.sunlight(middle.x, middle.z), _run[w], size.z, broad)
	)
	_next = (_next + 1) % length
	(multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("newest", _next)
	(multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("total", length)
