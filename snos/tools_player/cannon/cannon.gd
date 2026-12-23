extends Gun
## Hand cannon: a heavy iron ball that punches holes.

const SPEED := 58.0
const FALL := 9.8
const BALL := preload("res://tools_player/cannon/ball.tscn")


func _shoot(from: Vector3, eyes: Transform3D, way: Vector3) -> void:
	var target := _target(eyes, way)
	var flight := minf(from.distance_to(target) / SPEED, 1.2)
	var speed := (target - from).normalized() * SPEED
	speed.y += 0.5 * FALL * flight  # aims a little higher for far targets
	var ball: Projectile = BALL.instantiate()
	ball.gravity = FALL
	ball.launch(demolition, from, speed)
