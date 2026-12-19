extends Node3D
## The night city behind the window: tells the house shader where the city stands (street
## lamps are in city space) and drives the cars along the street, wrapping at the ends.

const ROAD_HALF_LEN := 85.0


func _ready() -> void:
	var near := $Near as MeshInstance3D
	(near.material_override as ShaderMaterial).set_shader_parameter("city_origin", global_position)


func _process(delta: float) -> void:
	for car: Node3D in $Cars.get_children():
		# the car models face +z, so their own z axis is the way they drive
		car.position += car.basis.z * float(car.get_meta("speed")) * delta
		if absf(car.position.x) > ROAD_HALF_LEN:
			car.position.x = -signf(car.position.x) * ROAD_HALF_LEN
