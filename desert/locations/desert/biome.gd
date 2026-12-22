class_name Biome
extends Resource
## One sub-biome: ground colours, air and plants. The world mixes four of them by weight.

@export var title := ""

@export_group("Ground")
@export var sand := Color.WHITE
@export var sand_deep := Color.WHITE
@export var clay := Color.WHITE
@export var rock := Color.WHITE
@export var rock_light := Color.WHITE
@export var rock_dark := Color.WHITE

@export_group("Air")
@export var haze := Color.WHITE
@export var haze_sun := Color.WHITE
@export var haze_density := 0.001
@export var haze_height := 60.0
@export var haze_band := 0.16
@export var zenith := Color.WHITE
@export var middle := Color.WHITE
@export var clouds := 0.5
@export var cloud_stretch := 3.0
@export var cloud_light := Color.WHITE
@export var cloud_dark := Color.WHITE
@export var stars := 0.0

@export_group("Light")
@export var sun := Color.WHITE
@export var sun_energy := 2.0
@export var disc := Color.WHITE
@export var sun_glow := 0.5
@export var ambient := 1.0
@export var exposure := 1.0
@export var contrast := 1.0
@export var saturation := 1.0

@export_group("Scatter per 64 m cell")
@export var grass := 40.0
@export var bushes := 6.0
@export var stones := 3.0


## Weighted mix of one property over all biomes.
static func mix(biomes: Array[Biome], weights: PackedFloat32Array, property: StringName) -> Variant:
	var sum: Variant = biomes[0].get(property) * weights[0]
	for i in range(1, biomes.size()):
		sum += biomes[i].get(property) * weights[i]
	return sum


static func colors(biomes: Array[Biome], property: StringName) -> PackedColorArray:
	var out := PackedColorArray()
	for biome in biomes:
		out.append(biome.get(property))
	return out
