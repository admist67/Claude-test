extends GutTest

const MetricsScript := preload("res://core/metrics.gd")


func test_tilt_to_steer() -> void:
	assert_eq(MetricsScript.tilt_to_steer(Vector3.ZERO, 30.0), 0.0, "no sensor")
	assert_almost_eq(MetricsScript.tilt_to_steer(Vector3(0, -9.8, 0), 30.0), 0.0, 0.001)
	assert_almost_eq(MetricsScript.tilt_to_steer(Vector3(4.9, -8.487, 0), 60.0), 0.5, 0.01)
	assert_eq(MetricsScript.tilt_to_steer(Vector3(-9.8, 0, 0), 30.0), -1.0, "clamped")
