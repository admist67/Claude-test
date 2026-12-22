class_name WheelDust
extends Node3D
## Dust behind every wheel: a hanging cloud and heavy sand thrown by spinning tyres.

const PUFF := preload("res://vehicles/common/puff.png")
const REACH := Vector3(60.0, 20.0, 60.0)

static var density := 1.0

@export var vehicle: Vehicle
@export_range(0, 128) var cloud_amount := 56
@export_range(0, 128) var spray_amount := 26

var _clouds: Array[GPUParticles3D] = []
var _sprays: Array[GPUParticles3D] = []
var _draw: Array[ShaderMaterial] = []


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 4:
		_clouds.append(_emitter(cloud_amount, 2.4, false))
		_sprays.append(_emitter(spray_amount, 0.75, true))


func _process(_delta: float) -> void:
	var g := vehicle.ground
	if g == null:
		return
	var here := vehicle.global_position
	var sun := lerpf(0.35, 1.0, g.sunlight(here.x, here.z))
	var tone := g.color(here.x, here.z)
	for m in _draw:
		m.set_shader_parameter("lit_color", (tone * 1.5 * sun).lerp(Color.WHITE * sun, 0.1))
		m.set_shader_parameter("shade_color", tone.darkened(0.35))
	for i in mini(vehicle.wheels.size(), 4):
		var w := vehicle.wheels[i]
		var pace := w.velocity.length()
		var rate := 0.0
		var throw := 0.0
		if w.touching and not w.on_rock:
			rate = clampf((pace - 2.0) / 11.0, 0.0, 1.0) * 0.85
			rate += clampf((w.scrub - 1.0) / 9.0, 0.0, 1.0) * 0.8
			rate *= w.surface.dust
			throw = clampf((w.scrub - 2.0) / 8.0, 0.0, 1.0) * w.surface.print_depth
		var back := -w.force.normalized() * minf(w.scrub, 12.0)
		_feed(_clouds[i], w, minf(rate, 1.0) * density, w.velocity * 0.22 + back * 0.12)
		_feed(_sprays[i], w, throw * density, w.velocity * 0.45 + back * 0.55)


func _feed(emitter: GPUParticles3D, w: Wheel, rate: float, push: Vector3) -> void:
	emitter.emitting = rate > 0.03
	emitter.amount_ratio = clampf(rate, 0.05, 1.0)
	if not emitter.emitting:
		return
	emitter.global_position = w.point
	var m := emitter.process_material as ShaderMaterial
	m.set_shader_parameter("push", push)
	m.set_shader_parameter("strength", clampf(rate + 0.25, 0.0, 1.0))
	m.set_shader_parameter("ground_height", w.point.y)


func _emitter(amount: int, life: float, is_spray: bool) -> GPUParticles3D:
	var process := ShaderMaterial.new()
	process.shader = preload("res://shaders/dust_particles.gdshader")
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/dust.gdshader")
	look.set_shader_parameter("puff_map", PUFF)
	look.render_priority = 1
	if is_spray:
		process.set_shader_parameter("size_from", 0.10)
		process.set_shader_parameter("size_to", 0.55)
		process.set_shader_parameter("rise", 2.6)
		process.set_shader_parameter("fall", 8.0)
		process.set_shader_parameter("drag", 0.8)
		process.set_shader_parameter("opacity", 0.85)
	_draw.append(look)
	var quad := QuadMesh.new()
	quad.material = look
	var emitter := GPUParticles3D.new()
	emitter.amount = maxi(amount, 1)
	emitter.lifetime = life
	emitter.local_coords = false
	emitter.process_material = process
	emitter.draw_pass_1 = quad
	emitter.visibility_aabb = AABB(-REACH, REACH * 2.0)
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.interpolate = true
	emitter.fixed_fps = 30
	emitter.emitting = false
	add_child(emitter)
	return emitter
