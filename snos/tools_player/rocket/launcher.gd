extends Gun
## Rocket launcher: explosives that reach the far side of the yard.

const START_SPEED := 18.0
const ROCKET := preload("res://tools_player/rocket/flying_rocket.tscn")


func _shoot(from: Vector3, eyes: Transform3D, way: Vector3) -> void:
	var rocket: Projectile = ROCKET.instantiate()
	var to := _target(eyes, way)
	rocket.launch(demolition, from, (to - from).normalized() * START_SPEED)
