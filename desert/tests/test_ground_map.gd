extends GutTest
## The baked map read by physics must match what the ground shader draws.

const DATA := "res://locations/desert/data/"

var _map: GroundMap


func before_all() -> void:
	var images: Array[Image] = []
	for file: String in ["height", "surface", "biomes"]:
		images.append((load(DATA + file + ".png") as Texture2D).get_image())
	_map = GroundMap.new(images[0], images[1], images[2])


func test_height_is_exact_on_texels_and_linear_between() -> void:
	var image := (load(DATA + "height.png") as Texture2D).get_image()
	var c := image.get_pixel(700, 1300)
	var expected := (c.r8 * 256 + c.g8) * 0.005 - 60.0
	assert_almost_eq(_map.height(-648.0, 552.0), expected, 0.001)
	var middle := (_map.height(-648.0, 552.0) + _map.height(-646.0, 552.0)) * 0.5
	assert_almost_eq(_map.height(-647.0, 552.0), middle, 0.001)


func test_biomes_sit_where_the_map_says() -> void:
	assert_gt(_map.weights(-1000.0, 1000.0)[0], 0.95, "gold south-west")
	assert_gt(_map.weights(-1400.0, -1200.0)[1], 0.95, "red north-west")
	assert_gt(_map.weights(1000.0, 1000.0)[2], 0.95, "haze south-east")
	assert_gt(_map.weights(1000.0, -1200.0)[3], 0.95, "dusk north-east")
	assert_gt(_map.hardness(1000.0, 1136.0), 0.9, "clay pan is hard")


func test_leaving_the_map_is_safe() -> void:
	assert_false(is_nan(_map.height(9999.0, -9999.0)))
