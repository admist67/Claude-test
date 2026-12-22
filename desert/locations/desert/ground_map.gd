class_name GroundMap
extends Ground
## The baked map read on the CPU: height, slope, hardness and biome weights at a point.

const HALF := 2048.0
const STEP := 2.0
const BASE := -60.0
const UNIT := 0.005

var biomes: Array[Biome] = []

var _height: PackedByteArray
var _surface: Image
var _biomes: Image
var _size := 0


func _init(height: Image, surface: Image, biomes: Image) -> void:
	assert(height.get_format() == Image.FORMAT_RGB8)
	_height = height.get_data()
	_size = height.get_width()
	_surface = surface
	_biomes = biomes


## The same triangles the terrain mesh shows near the eye, so wheels touch what the player sees.
func sample(x: float, z: float) -> void:
	var u := clampf((x + HALF) / STEP, 0.0, _size - 1.001)
	var v := clampf((z + HALF) / STEP, 0.0, _size - 1.001)
	var i := int(u)
	var j := int(v)
	var fu := u - i
	var fv := v - j
	var right := _texel(i + 1, j)
	var below := _texel(i, j + 1)
	var slope_x: float
	var slope_z: float
	if fu + fv < 1.0:
		var corner := _texel(i, j)
		slope_x = right - corner
		slope_z = below - corner
		y = corner + slope_x * fu + slope_z * fv
	else:
		var corner := _texel(i + 1, j + 1)
		slope_x = corner - below
		slope_z = corner - right
		y = corner - slope_x * (1.0 - fu) - slope_z * (1.0 - fv)
	up = Vector3(-slope_x, STEP, -slope_z).normalized()


## Height of a map vertex; past the edge the border repeats. Safe to call from a worker thread.
func vertex(i: int, j: int) -> float:
	return _texel(clampi(i, 0, _size - 1), clampi(j, 0, _size - 1))


func normal(x: float, z: float, reach := 1.5) -> Vector3:
	return (
		Vector3(
			height(x - reach, z) - height(x + reach, z),
			reach * 2.0,
			height(x, z - reach) - height(x, z + reach)
		)
		. normalized()
	)


func hardness(x: float, z: float) -> float:
	return smoothstep(0.30, 0.62, _pixel(_surface, x, z).r)


## 0 in the baked shadow of dunes and rocks … 1 in the sun.
func sunlight(x: float, z: float) -> float:
	return _pixel(_surface, x, z).b


func color(x: float, z: float) -> Color:
	var mixed := weights(x, z)
	var sand: Color = Biome.mix(biomes, mixed, &"sand")
	var clay: Color = Biome.mix(biomes, mixed, &"clay")
	return sand.lerp(clay, hardness(x, z))


## Weights in the order gold, red, haze, dusk; they sum to 1.
func weights(x: float, z: float) -> PackedFloat32Array:
	var c := _pixel(_biomes, x, z)
	var sum := maxf(c.r + c.g + c.b + c.a, 0.001)
	return PackedFloat32Array([c.r / sum, c.g / sum, c.b / sum, c.a / sum])


func _texel(i: int, j: int) -> float:
	var at := (j * _size + i) * 3
	return (_height[at] * 256 + _height[at + 1]) * UNIT + BASE


func _pixel(image: Image, x: float, z: float) -> Color:
	var size := image.get_width()
	var u := clampf((x + HALF) / (HALF * 2.0) * size - 0.5, 0.0, size - 1.001)
	var v := clampf((z + HALF) / (HALF * 2.0) * size - 0.5, 0.0, size - 1.001)
	var i := int(u)
	var j := int(v)
	var top := image.get_pixel(i, j).lerp(image.get_pixel(i + 1, j), u - i)
	var bottom := image.get_pixel(i, j + 1).lerp(image.get_pixel(i + 1, j + 1), u - i)
	return top.lerp(bottom, v - j)
