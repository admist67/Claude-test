class_name VehicleShadow
extends SubViewport
## The shadow of one vehicle: a small picture of it taken from the sun and glued to the vehicle, so
## the edges neither crawl nor show squares. This viewport holds the softened picture for the
## ground, the one inside holds the sharp picture for the vehicle itself.

const LAYER := 1 << 10
const SOFT_SIZE := 384
## Metres across and along the sun; the same numbers stand in the shadow shaders.
const SPAN := 5.4
const DEPTH := 12.0

@export var vehicle: Vehicle
@export var model: VehicleView
@export var middle := Vector3(0.0, 1.1, 0.1)

## Towards the sun.
var sun := Vector3(0.0, 0.6, 0.8)

var _eye := Camera3D.new()
var _sharp := SubViewport.new()


func _ready() -> void:
	process_priority = 5
	size = Vector2i.ONE * SOFT_SIZE
	for picture: SubViewport in [self, _sharp]:
		picture.use_hdr_2d = true
		picture.positional_shadow_atlas_size = 0
		picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sharp)
	var blur := ColorRect.new()
	blur.size = size
	blur.material = ShaderMaterial.new()
	(blur.material as ShaderMaterial).shader = preload("res://shaders/vehicle_shadow_blur.gdshader")
	(blur.material as ShaderMaterial).set_shader_parameter("sharp_map", _sharp.get_texture())
	add_child(blur)
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	_eye.environment = air
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.size = SPAN
	_eye.near = 0.01
	_eye.far = DEPTH
	_eye.cull_mask = LAYER
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sharp.add_child(_eye)
	var materials: Dictionary[int, ShaderMaterial] = {}
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var role := VehicleLook.role_of(part)
		if not materials.has(role):
			materials[role] = ShaderMaterial.new()
			materials[role].shader = preload("res://shaders/vehicle_caster.gdshader")
			materials[role].set_shader_parameter("role", role)
		var twin := MeshInstance3D.new()
		twin.mesh = part.mesh
		twin.layers = LAYER
		twin.material_override = materials[role]
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.add_child(twin)
		model.add_twin(part, twin)


func sharp_texture() -> Texture2D:
	return _sharp.get_texture()


func set_detail(pixels: int) -> void:
	_sharp.size = Vector2i.ONE * pixels


func _process(_delta: float) -> void:
	var body := vehicle.get_global_transform_interpolated()
	_eye.global_transform = Transform3D(Basis.looking_at(-sun), body * middle + sun * DEPTH * 0.5)
	var scaled := Basis.from_scale(Vector3(1.0 / SPAN, -1.0 / SPAN, 1.0 / DEPTH))
	var to_map := (
		Transform3D(scaled, Vector3(0.5, 0.5, 1.0)) * _eye.global_transform.affine_inverse()
	)
	RenderingServer.global_shader_parameter_set(&"vehicle_shadow", Projection(to_map))
	RenderingServer.global_shader_parameter_set(
		&"vehicle_inverse", Projection(body.affine_inverse())
	)
