extends GutTest
## Proves that TEST runs: one pure function — the touch stick vector.

const Touch := preload("res://ui/touch_controls.gd")


func test_stick_vector() -> void:
	assert_eq(
		Touch.stick_vector(Vector2.ZERO, Vector2(5, 0), 90.0, 0.15), Vector2.ZERO, "dead zone"
	)
	assert_almost_eq(
		Touch.stick_vector(Vector2.ZERO, Vector2(300, 0), 90.0, 0.15).length(),
		1.0,
		0.001,
		"clamped to 1"
	)
	assert_almost_eq(
		Touch.stick_vector(Vector2.ZERO, Vector2(0, -45), 90.0, 0.15).y, -0.5, 0.001, "half way up"
	)
