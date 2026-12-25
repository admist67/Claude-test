class_name SiteLayout
extends RefCounted
## What stands where on the building site. Metres, X to the east and Z to the south; the gate is in
## the south. Things are [building, x, z, degrees, paint]; at 0 degrees a front looks to the south,
## at 90 to the east.

## West, north, east and south fence.
const YARD := Rect2(-45.75, -57, 91.35, 102)
## Half the width of the slab road from the gate to the crane.
const ROAD := 3.0

const PAINTS := {
	"": {},
	"rusty": {"container_blue": "rust", "rust": "steel_dark"},
	"green": {"container_blue": "machine_green"},
	"blue_barrel": {"rust": "paint_blue"},
	"white": {"brick_new": "block", "brick": "block"},
	"cement": {"brick_raw": "concrete"},
}

const BUILDINGS := [
	# Section one: nine storeys were to be, eight were cast.
	["site_tower", -16.0, -24.0, 0, ""],
	["site_hoist", -8.4, -16.15, 0, ""],
	["tower_crane", 8.0, -22.0, 184, ""],
	# Section two: the frame alone.
	["site_frame", 15.0, -45.0, 0, ""],
	# Section three: of brick, for the bricklayers were still paid.
	["site_wing", 33.5, -12.0, -90, ""],
	["scaffold", 27.55, -7.35, -90, ""],
	["scaffold", 27.55, -16.65, -90, ""],
	# Section four: the ground floor was begun.
	["site_base", -28.0, 14.0, 0, ""],
	# By the gate.
	["site_gate", 0.0, 45.0, 0, ""],
	["site_board", -8.4, 33.4, 24, ""],
	["site_office", 11.4, 28.6, -90, ""],
	["hut_green", 11.6, 36.4, -90, ""],
	["hut_blue", 20.6, 41.4, 180, ""],
	["hut_orange", 27.6, 41.2, 180, ""],
	# Cement for the crane's bucket.
	["silo", -40.6, -8.0, 90, ""],
	["silo", -40.6, -3.4, 90, ""],
	["hopper", -35.4, -5.6, 90, ""],
]

const THINGS := [
	# Between the huts: the men ate and washed here.
	["toilet", 32.6, 42.6, 180, ""],
	["toilet", 34.0, 42.7, 174, ""],
	["garden_bench", 20.0, 38.4, 180, ""],
	["cable_drum", 22.3, 37.6, 20, ""],
	["barrel", 17.0, 39.4, 0, ""],
	["crate", 24.6, 38.0, 30, ""],
	["fire_board", 17.6, 33.0, -90, ""],
	["dumpster", 36.4, 38.4, 96, "green"],
	["dumpster", 36.6, 40.8, 84, "rusty"],
	["trestle_sign", 5.4, 40.4, -24, ""],
	["trestle_sign", -4.6, 24.4, 72, ""],
	# Stores.
	["container", 41.6, 32.6, 90, ""],
	["container", 41.4, 25.6, 88, "rusty"],
	["container", 34.0, 33.4, 4, "green"],
	["ring_stack", 19.4, 25.4, 0, ""],
	["ring_stack", 25.6, 25.8, 90, ""],
	["bar_stack", 32.2, 24.4, 0, ""],
	["bar_stack", 32.0, 20.4, 2, ""],
	["plank_stack", 19.8, 19.4, 4, ""],
	["plank_stack", 25.2, 19.2, -3, ""],
	["slab_stack", 9.4, 15.4, 90, ""],
	["slab_stack", 12.2, 15.2, 92, ""],
	["slab_stack", 9.5, 11.2, 88, ""],
	["cable_drum", 16.4, 15.6, 40, ""],
	["cable_drum", 17.6, 13.8, -10, ""],
	["tyres", 39.0, 20.4, 0, ""],
	["tyres", 39.6, 19.8, 50, ""],
	# For the bricklayers of section three.
	["cement_pallet", 22.6, 0.6, 4, ""],
	["cement_pallet", 24.2, 0.5, -6, ""],
	["cement_pallet", 22.8, 2.2, 88, ""],
	["small_mixer", 24.9, 3.2, 200, ""],
	["block_pallet", 36.4, 1.4, 3, ""],
	["block_pallet", 39.0, 1.2, -4, ""],
	["block_pallet", 36.6, 4.2, 0, ""],
	["generator", 22.4, -19.6, 90, ""],
	["fuel_drum", 23.9, -20.6, 0, ""],
	["fuel_drum", 24.6, -20.2, 0, ""],
	["fuel_drum", 24.0, -19.8, 0, ""],
	["gas_rack", 25.6, -22.2, 0, ""],
	["dumpster", 31.4, -23.6, 6, ""],
	["rubble_heap", 41.6, -9.0, 40, ""],
	["rubble_heap", 41.8, -14.0, 120, ""],
	# At the foot of the crane: whoever lights this lays the crane on section one.
	["fuel_drum", 4.5, -22.4, 0, ""],
	["fuel_drum", 4.5, -21.7, 0, ""],
	["gas_rack", 4.45, -23.8, 90, ""],
	["gas_rack", 4.45, -20.3, 90, ""],
	["slab_stack", 12.4, -28.6, 4, ""],
	["form_stack", 17.4, -29.6, 80, ""],
	# Before section one.
	["mixer_truck", -19.6, -11.4, 3, ""],
	["form_stack", -24.4, -5.2, 160, ""],
	["pallet", -12.4, -6.2, 12, ""],
	["pallet", -12.0, -5.0, 80, ""],
	["brick_stack", -9.2, -5.2, 2, ""],
	["brick_stack", -7.8, -5.3, -3, ""],
	["brick_stack", -9.2, -4.0, 0, "white"],
	["brick_stack", -7.8, -4.0, 4, "white"],
	["small_mixer", -5.4, -8.0, 40, ""],
	["cement_pallet", -5.2, -5.2, 82, ""],
	["fuel_drum", -28.0, -17.4, 0, ""],
	["fuel_drum", -28.6, -18.1, 0, ""],
	["fuel_drum", -27.9, -18.4, 0, ""],
	["gas_rack", -28.2, -20.2, 90, ""],
	["dumpster", -28.8, -27.0, 92, ""],
	["rubble_heap", -18.0, -34.6, 0, ""],
	["rubble_heap", -12.2, -33.8, 70, ""],
	["cable_drum", -3.8, -33.4, 60, ""],
	# Section two.
	["fuel_drum", 27.2, -39.4, 0, ""],
	["fuel_drum", 27.8, -40.0, 0, ""],
	["gas_rack", 27.4, -41.6, 90, ""],
	["bar_stack", 32.6, -36.4, 90, ""],
	["ring_stack", 34.4, -47.0, 60, ""],
	["container", 40.4, -44.0, 84, "rusty"],
	["brick_stack", 1.2, -41.2, 90, ""],
	["brick_stack", 1.3, -42.6, 88, ""],
	["brick_stack", 1.1, -45.2, 94, ""],
	# The pit was never dug: the excavator died at its first heap.
	["excavator", -20.6, -45.6, -8, ""],
	["tyres", -16.6, -49.6, 0, ""],
	["barrel", -17.2, -42.0, 0, "blue_barrel"],
	["barrel", -16.6, -42.5, 0, ""],
	# Round section four, where birches have come up since.
	["form_stack", -16.4, 13.0, 90, ""],
	["plank_stack", -28.6, 23.2, 6, ""],
	["cement_pallet", -21.6, 22.4, 12, ""],
	["block_pallet", -34.4, 22.8, 0, ""],
	["block_pallet", -37.0, 23.2, 8, ""],
	["ring_stack", -39.4, 8.6, 90, ""],
	["truck", -16.4, 29.4, 12, ""],
	["crate", -21.4, 26.8, 10, ""],
	["pallet", -12.8, 22.6, 34, ""],
	["cable_drum", -30.6, 32.2, 0, ""],
	["cable_drum", -28.4, 33.8, 70, ""],
	["rubble_heap", -38.6, 35.6, 20, ""],
	# What has sown itself in all those years.
	["birch", -37.6, 17.6, 40, ""],
	["birch", -18.0, 20.8, 120, ""],
	["birch", -39.6, 28.4, 10, ""],
	["birch", -24.6, 38.6, 200, ""],
	["birch", -42.0, -33.0, 70, ""],
	["birch", 41.4, -26.4, 0, ""],
	["birch", 42.2, 12.6, 160, ""],
	["birch", 6.2, 23.6, 90, ""],
	["poplar", -43.0, 41.6, 0, ""],
	["poplar", -39.4, 42.2, 80, ""],
	["poplar", 42.6, -53.6, 0, ""],
	["bush", -13.0, 38.8, 0, ""],
	["bush", -15.4, 40.2, 90, ""],
	["bush", -33.6, 27.8, 30, ""],
	["bush", -41.8, 21.2, 0, ""],
	["bush", -20.2, 8.2, 45, ""],
	["bush", 38.4, -31.2, 0, ""],
	["bush", 40.8, 6.8, 20, ""],
	["bush", 15.6, 21.8, 70, ""],
	["bush", -3.2, -52.6, 0, ""],
	["bush", -7.4, -53.6, 60, ""],
	["bush", 31.4, -52.6, 200, ""],
]

## Under these the ground is dry; weeds grow round them.
const ROOFED: Array[String] = [
	"site_tower", "site_frame", "site_wing", "hut_blue", "hut_orange", "hut_green", "site_office"
]
const WEEDY: Array[String] = [
	"site_base",
	"site_fence",
	"site_fence_loose",
	"site_fence_bare",
	"silo",
	"container",
	"excavator",
	"mixer_truck",
	"truck",
	"ring_stack",
	"bar_stack",
	"plank_stack",
	"form_stack",
	"slab_stack",
	"block_pallet",
	"rubble_heap",
	"site_board",
	"toilet",
]
## One can walk and grass can grow below these.
const OVERHEAD: Array[String] = ["tower_crane", "site_gate", "scaffold"]
const SLIM: Array[String] = []

## The fence goes round with its posts outwards: first corner, degrees and panels of each side.
const FENCE := {
	"west": [-45.75, 45.0, 90, 34],
	"north": [-45.75, -57.0, 0, 30],
	"east": [45.6, -57.0, -90, 34],
	"south_east": [45.6, 45.0, 180, 14],
	"south_west": [-3.75, 45.0, 180, 14],
}
const PANEL := 3.0
## Panels, counted from that corner, that hang loose, and those from which the sheets were taken.
const LOOSE := {
	"west": [5, 13, 24],
	"north": [3, 17, 26],
	"east": [6, 19, 28],
	"south_east": [9],
	"south_west": [4, 11]
}
const BARE := {
	"west": [18, 19], "north": [8, 21], "east": [11, 12, 23], "south_east": [4], "south_west": [8]
}

## Lamps: x, z, degrees. They look at the road; a cable goes along them.
const LAMPS := [
	[4.6, 32.0, -90],
	[4.6, 12.6, -90],
	[4.6, -4.6, -90],
]
const LAMP_WIRES: Array[Vector3] = [Vector3(0, 7.62, -0.27), Vector3(0, 7.17, -0.27)]

## Mounds: x, z, radius, height, surface.
const HEAPS := [
	[-35.4, -46.4, 8.6, 4.0, "clay_heap"],
	[-37.2, -17.0, 5.0, 2.3, "sand_heap"],
	[-37.8, -27.6, 4.4, 1.9, "ballast"],
]

## Places laid with concrete slabs: the road, before section one, before section three, the stores.
const SLABS: Array[Rect2] = [
	Rect2(-ROAD, -33, 2.0 * ROAD, 98),
	Rect2(-27, -15, 24, 6),
	Rect2(3, -12, 22, 6),
	Rect2(15, 6, 12, 12),
]

## Lorries: distance between the wheels, their width, how deep, and the points they went through.
const TRACKS := [
	[
		1.95,
		0.46,
		0.9,
		[
			Vector2(0.3, 78),
			Vector2(0.2, 50),
			Vector2(0.6, 30),
			Vector2(-0.4, 10),
			Vector2(-2.4, -4),
			Vector2(-9, -11.6),
			Vector2(-26, -12.0),
			Vector2(-33, -12.4),
			Vector2(-34, -20),
			Vector2(-31.6, -30),
			Vector2(-27.4, -38),
			Vector2(-17, -39),
			Vector2(-7, -37),
			Vector2(-0.6, -32),
			Vector2(0.4, -16),
			Vector2(0.8, 6)
		]
	],
	[
		1.95,
		0.46,
		0.8,
		[
			Vector2(0.9, 14),
			Vector2(4, 5.6),
			Vector2(13, 3.2),
			Vector2(24, 7.0),
			Vector2(30, 12),
			Vector2(37, 14.6),
			Vector2(38, 24),
			Vector2(37.8, 30)
		]
	],
	[
		1.95,
		0.42,
		0.65,
		[
			Vector2(1.2, 2),
			Vector2(5, -6.8),
			Vector2(14, -9.4),
			Vector2(21, -10.4),
			Vector2(24.4, -17),
			Vector2(24.8, -26),
			Vector2(30, -31),
			Vector2(36, -34),
			Vector2(37, -42)
		]
	],
	[
		2.0,
		0.5,
		0.75,
		[
			Vector2(-1.2, 22),
			Vector2(-6, 27.6),
			Vector2(-14, 26.4),
			Vector2(-24, 27.6),
			Vector2(-35, 30.4),
			Vector2(-36, 38)
		]
	],
	# The excavator on its own feet.
	[
		1.95,
		0.55,
		1.0,
		[Vector2(-1, -34), Vector2(-6, -40.5), Vector2(-14, -44.8), Vector2(-20.6, -45.6)]
	],
	[
		1.8,
		0.36,
		0.55,
		[
			Vector2(1, -28),
			Vector2(-3, -36),
			Vector2(-3.4, -46),
			Vector2(3, -53.6),
			Vector2(20, -54),
			Vector2(29, -49),
			Vector2(30, -36)
		]
	],
]

## Streets and doors that have to stay free: lines a man must be able to walk.
const WAYS := [
	[Vector2(0, 52), Vector2(0, -34)],
	[Vector2(2, 25), Vector2(7.4, 25)],  # to the office
	[Vector2(-3.4, -12.8), Vector2(-14, -13.4)],  # to section one
	[Vector2(3, -8.6), Vector2(25.4, -8.6)],  # to section three
	[Vector2(14, 4), Vector2(38, 9)],
	[Vector2(-6, 27), Vector2(-9.6, 25.4)],
	[Vector2(-31.6, -4), Vector2(-31.6, -36)],  # west of section one
	[Vector2(-10, -36.4), Vector2(2.4, -36.4), Vector2(29.8, -36.8)],
	[Vector2(30, -36), Vector2(30, -50)],
	[Vector2(24.9, -26), Vector2(38.6, -26.6)],
	[Vector2(-14, 4), Vector2(-38, 4)],
]

## What the puddles show upside down and how it looks from afar.
## Alpha is how much of the wall is windows.
const MIRRORED := {
	"site_tower": Color(0.40, 0.37, 0.35, 1.0),
	"site_frame": Color(0.40, 0.37, 0.35, 1.0),
	"site_wing": Color(0.52, 0.47, 0.43, 0.8),
	"site_hoist": Color(0.50, 0.36, 0.10, 0.6),
	"site_office": Color(0.42, 0.24, 0.16, 0.4),
	"site_board": Color(0.22, 0.30, 0.42, 0.0),
	"hut_green": Color(0.20, 0.30, 0.22, 0.3),
	"hut_blue": Color(0.18, 0.28, 0.38, 0.3),
	"silo": Color(0.46, 0.43, 0.40, 0.0),
}

## No woods here: x, z and size. The road to the street.
const CLEARINGS: Array[Rect2] = [Rect2(-8, 44, 16, 60)]

## The ground: [channel of GroundPlan, x, z, x, z, soft edge, value]. Later ones lie on top.
const GROUND := [
	# Trodden clay all over, weeds along the fence and in the corners nobody needed.
	[GroundPlan.TURF, -42, -53, 42, 41, 3.5, 0.10],
	[GroundPlan.TURF, -45, -57, -42, 45, 2.0, 0.85],
	[GroundPlan.TURF, -45, -57, 45, -54.5, 2.0, 0.85],
	[GroundPlan.TURF, 42.6, -57, 45.6, 45, 2.0, 0.85],
	[GroundPlan.TURF, -45, 36, -10, 45, 4.0, 0.85],
	[GroundPlan.TURF, -45, 20, -36, 45, 4.0, 0.75],
	[GroundPlan.TURF, -44, 8, -37, 20, 3.0, 0.70],
	[GroundPlan.TURF, -26, 34, -11, 42, 3.0, 0.80],
	[GroundPlan.TURF, 6, 42.6, 45, 45, 1.2, 0.80],
	[GroundPlan.TURF, 14.6, 28, 30, 35, 3.0, 0.55],
	[GroundPlan.TURF, 36, -36, 45, -20, 4.0, 0.70],
	[GroundPlan.TURF, -14, -56, 0, -48, 4.0, 0.70],
	[GroundPlan.TURF, 5, 18, 14, 23.5, 2.0, 0.60],
	[GroundPlan.TURF, -34, 9, -21, 18, 1.5, 0.62],
	[GroundPlan.TURF, -16, 6, -7, 24, 3.0, 0.48],
	[GroundPlan.TURF, 32, 6, 45, 18, 3.0, 0.52],
	[GroundPlan.TURF, 28, -30, 36, -26, 3.0, 0.5],
	# Crushed stone under the crane, by the mixer and before the huts.
	[GroundPlan.GRAVEL, 4, -27, 13, -17, 2.0, 0.85],
	[GroundPlan.GRAVEL, -41, -30, -31, -1, 4.0, 0.75],
	[GroundPlan.GRAVEL, 7, 23, 10, 42, 1.5, 0.8],
	[GroundPlan.GRAVEL, 14, 35.6, 36, 39.6, 2.0, 0.62],
	[GroundPlan.GRAVEL, 28, 18, 38, 28, 3.0, 0.55],
	# Spilt cement and sand.
	[GroundPlan.STAIN, -42, -12, -33, 0, 2.5, 0.16],
	[GroundPlan.STAIN, -13, -10, -4, -3, 2.0, 0.24],
	[GroundPlan.STAIN, 21, -4, 27, 5, 2.0, 0.22],
	[GroundPlan.STAIN, -27, -17.4, -6, -14, 1.5, 0.30],
	[GroundPlan.STAIN, 24, -20, 28, -4, 1.0, 0.28],
	# Oil.
	[GroundPlan.STAIN, 21, -21.4, 25, -18.4, 1.0, 0.85],
	[GroundPlan.STAIN, -22, -47, -18, -44, 1.5, 0.85],
	[GroundPlan.STAIN, 3.6, -23.4, 5.2, -21, 0.8, 0.8],
	[GroundPlan.STAIN, -29.4, -19, -27.4, -17, 0.8, 0.8],
	# Hollows where water stands.
	[GroundPlan.WATER, -2.6, 28, 2.4, 41, 2.0, 0.66],
	[GroundPlan.WATER, -5, 6, 3, 16, 2.5, 0.68],
	[GroundPlan.WATER, 3, -4, 20, 3, 3.0, 0.68],
	[GroundPlan.WATER, -30, -10, -14, -3, 2.5, 0.66],
	[GroundPlan.WATER, -33, -38, -8, -34, 2.0, 0.70],
	[GroundPlan.WATER, 14, -36, 30, -31, 2.0, 0.70],
	[GroundPlan.WATER, 28, 10, 38, 16, 2.0, 0.66],
	[GroundPlan.WATER, -32, 26, -10, 30, 2.5, 0.66],
	[GroundPlan.WATER, 12, 6, 28, 18, 2.0, 0.60],
	# The way out, and the street it leads to.
	[GroundPlan.TURF, -3.6, 42, 3.6, 80, 1.2, 0.0],
	[GroundPlan.TURF, -80, 63, 80, 74, 1.0, 0.0],
	[GroundPlan.GRAVEL, -80, 63, 80, 74, 1.0, 0.0],
]
