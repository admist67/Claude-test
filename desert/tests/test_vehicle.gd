extends GutTest
## Driving on a flat floor: what a wrong sign or a changed number would break without a word.


class Floor:
	extends Ground
	var hard_share := 1.0
	var tilt := 0.0

	func sample(x: float, _z: float) -> void:
		y = x * tilt
		up = Vector3(-tilt, 1.0, 0.0).normalized()

	func hardness(_x: float, _z: float) -> float:
		return hard_share


func _car(hard_share: float, tilt := 0.0) -> Vehicle:
	var car: Vehicle = preload("res://vehicles/buggy/buggy.tscn").instantiate()
	var ground := Floor.new()
	ground.hard_share = hard_share
	ground.tilt = tilt
	car.ground = ground
	add_child_autofree(car)
	car.place(Vector3.ZERO, 0.0)
	return car


func test_parked_car_stays_on_a_slope() -> void:
	var car := _car(1.0, 0.3)
	await wait_physics_frames(180)
	var from := car.global_position
	await wait_physics_frames(120)
	assert_eq(car.grounded_wheels(), 4)
	assert_lt(car.global_position.distance_to(from), 0.05)


func test_gas_goes_forward_and_clay_is_faster_than_sand() -> void:
	var on_clay := _car(1.0)
	var on_sand := _car(0.0)
	on_sand.global_position.x = 50.0
	on_clay.throttle = 1.0
	on_sand.throttle = 1.0
	await wait_physics_frames(480)
	assert_gt(on_clay.speed, 13.0)
	assert_gt(on_sand.speed, 9.0)
	assert_gt(on_clay.speed, on_sand.speed)
	assert_lt(on_clay.global_position.z, -10.0)


func test_right_turns_right_and_brake_reverses() -> void:
	var car := _car(1.0)
	car.throttle = 0.5
	car.steering = 1.0
	await wait_physics_frames(150)
	assert_lt(car.angular_velocity.y, -0.2)
	car.throttle = 0.0
	car.steering = 0.0
	car.brake = 1.0
	await wait_physics_frames(420)
	assert_lt(car.speed, -2.0)
