class_name BaseLayout
extends RefCounted
## What stands where in the yard of the brigade, for the map and for the view behind the menu alike.
## Metres, X to the east and Z to the south; the gate is in the south, the range along the north.
## Things are [building, x, z, degrees, paint]; at 0 degrees a front looks to the south, at 90 to
## the east.

## West, north, east and south fence.
const YARD := Rect2(-25.5, -26, 52.35, 47)

const PAINTS := {
	"": {},
	"rusty": {"container_blue": "rust", "rust": "steel_dark"},
	"green": {"container_blue": "machine_green"},
	"blue_barrel": {"rust": "paint_blue"},
	"white": {"brick_new": "block", "brick": "block"},
	"red": {"paint_blue": "paint_red"},
}

## Seen in the view behind the menu too.
const YARD_THINGS := [
	["base_workshop", -12.6, -1.6, 24, ""],
	["site_office", -9.0, -9.6, 12, ""],
	["hut_orange", -20.4, 7.4, 90, ""],
	["hut_blue", -12.4, 17.0, 176, ""],
	["container", 24.3, 5.6, 86, "green"],
	["container", 24.4, 12.2, 92, "rusty"],
	["toilet", -4.6, -8.4, 14, ""],
	["toilet", -3.2, -8.2, 4, ""],
	["base_range", 1.2, -9.4, 0, ""],
	["trestle_sign", 5.2, -10.6, 6, ""],
	["dumpster", -18.4, 12.4, 98, "green"],
	# Stores on the right: pipes, rings, boards.
	["ring_stack", 11.6, 17.4, 14, ""],
	["ring_stack", 20.0, 14.1, -30, ""],
	["plank_stack", 14.6, 14.6, -12, ""],
	["block_pallet", 16.6, 12.0, 12, ""],
	["brick_stack", 18.6, 10.8, -8, ""],
	["bar_stack", 18.8, 17.8, 4, ""],
	["cable_drum", 21.6, 9.8, 40, ""],
	["pallet", 16.4, 16.6, 30, ""],
	# By the workshop.
	["cable_drum", -7.6, -5.4, 70, ""],
	["fuel_drum", -16.0, 3.2, 0, ""],
	["fuel_drum", -16.6, 3.8, 0, ""],
	["barrel", -15.9, 4.0, 0, "blue_barrel"],
	["gas_rack", -17.6, 1.4, 100, ""],
	["tyres", -8.6, 2.6, 0, ""],
	["tyres", -9.4, 3.2, 40, ""],
	["crate", -14.8, 6.0, 20, ""],
	["pallet", -12.4, 7.6, -14, ""],
	["generator", -17.4, -6.4, 100, ""],
	["garden_bench", 16.2, 8.6, -120, ""],
	["fire_board", -18.4, 4.6, 80, ""],
	["lamp_mast", -5.6, -4.8, 0, ""],
	["lamp_mast", 12.6, -13.6, 150, ""],
	["birch", -22.6, -2.8, 40, ""],
	["birch", 22.4, -8.4, 120, ""],
	["poplar", 24.2, -4.4, 0, ""],
	["poplar", -23.4, 1.2, 80, ""],
	["linden", -22.4, 17.4, 0, ""],
	["bush", 24.0, 15.6, 0, ""],
	["bush", -23.6, 12.2, 90, ""],
	["bush", -16.4, -10.0, 30, ""],
]

## The stands of the range in a wide bow round the place where one tries a tool, each with its board.
const RANGE := [
	["birch", -21.4, -14.4, 200, ""],
	["base_label_tree", -19.8, -12.8, 40, ""],
	["test_log_wall", -17.6, -17.4, 28, ""],
	["base_label_logs", -15.9, -16.2, 26, ""],
	["test_brick_wall", -13.2, -19.4, 20, ""],
	["base_label_brick", -11.6, -18.0, 20, ""],
	["test_concrete", -8.4, -20.8, 12, ""],
	["base_label_concrete", -6.4, -19.0, 12, ""],
	["test_glass", -3.6, -21.4, 6, ""],
	["base_label_glass", -2.4, -20.4, 6, ""],
	["test_metal", 0.7, -21.6, 0, ""],
	["base_label_steel", 1.8, -20.6, 0, ""],
	["base_booth", 5.2, -21.8, -6, ""],
	["base_label_booth", 7.0, -20.0, -8, ""],
	["test_house", 11.4, -21.0, -12, ""],
	["base_label_house", 13.9, -17.8, -16, ""],
	["base_posts", 17.6, -18.2, -26, ""],
	["base_label_posts", 19.4, -16.0, -30, ""],
	["fence_board", 20.6, -14.6, -58, ""],
	["base_label_fence", 21.8, -10.2, -60, ""],
	# What keeps stray lumps out of the yard.
	["tyres", -2.3, -10.2, 0, ""],
	["tyres", -3.1, -10.5, 50, ""],
	["tyres", -3.9, -10.7, 20, ""],
	["tyres", 7.8, -10.4, 70, ""],
	["tyres", 8.6, -10.6, 10, ""],
	["tyres", 9.4, -10.4, 30, ""],
	["pallet", -12.6, -14.0, 24, ""],
	["brick_stack", 8.8, -14.6, 20, "white"],
]

## Under these the ground is dry; weeds grow round them.
const ROOFED: Array[String] = ["base_workshop", "hut_blue", "hut_orange", "site_office"]
const WEEDY: Array[String] = [
	"site_fence",
	"site_fence_loose",
	"site_fence_bare",
	"container",
	"ring_stack",
	"bar_stack",
	"plank_stack",
	"block_pallet",
	"toilet",
	"dumpster",
	"generator",
	"cable_drum",
	"test_brick_wall",
	"test_log_wall",
	"base_booth",
	"test_house",
]
## One can walk and grass can grow below these.
const OVERHEAD: Array[String] = ["site_gate", "base_range"]

## First corner, degrees and panels of each side, posts outwards.
const FENCE := {
	"west": [-25.5, 21.0, 90, 15],
	"north": [-25.5, -26.0, 0, 17],
	"north_end": [23.85, -26.07, 0, 1],
	"east": [26.85, -26.0, -90, 15],
	"south_east": [26.85, 21.0, 180, 7],
	"south_west": [-1.5, 21.0, 180, 8],
}
const PANEL := 3.0
const GATE := ["site_gate", 2.25, 21.0, 0, ""]
const LOOSE := {"west": [9], "north": [5, 12], "east": [6], "south_east": [3], "south_west": [5]}
const BARE := {"north": [9]}

## Surfaces that nobody can tell apart in the menu, see Still.alike: each brings pictures that would
## be there for it alone.
const ALIKE: Dictionary[String, String] = {
	"wood_end": "wood_old",
	"wood_fresh_end": "fence",
	"wood_raw": "fence",
	"brick_new": "brick",
	"brick_core": "brick",
	"block": "concrete",
	"plaster": "concrete",
}

## A box throws the same shadow as these.
const BLOCKS: Array[String] = [
	"site_fence",
	"site_fence_loose",
	"site_fence_bare",
	"container",
	"toilet",
	"test_house",
	"base_booth",
	"brick_stack",
	"block_pallet",
]

## Lamps of a kind of thing, in its own space: [how, place, degrees, …]. A window has its size; a
## mast how bright the ground below is; a lamp how bright it is and how far it reaches, the ground
## below, and whether it shines on what does not break too.
const LIGHTS := {
	"site_office":
	[
		["window", Vector3(-1.75, 1.68, 1.20), 0, Vector2(0.98, 0.90)],
		["window", Vector3(0.15, 1.68, 1.20), 0, Vector2(0.98, 0.90)],
		["window", Vector3(-1.75, 4.25, 1.20), 0, Vector2(0.98, 0.90)],
		["window", Vector3(0.15, 4.25, 1.20), 0, Vector2(0.98, 0.90)],
		["lamp", Vector3(1.1, 5.0, 1.75), 0, Vector2(2.2, 7.0), 1.4, false],
	],
	"hut_blue": [["window", Vector3(0.15, 1.68, 1.20), 0, Vector2(0.98, 0.90)]],
	"hut_orange":
	[
		["window", Vector3(-1.75, 1.68, 1.20), 0, Vector2(0.98, 0.90)],
		["window", Vector3(0.15, 1.68, 1.20), 0, Vector2(0.98, 0.90)],
	],
	"base_workshop": [["lamp", Vector3(0, 2.42, -0.1), 0, Vector2(4.4, 7.5), 2.4, true]],
	"lamp_mast": [["mast", Vector3(0, 7.80, 1.36), 0, 9.0]],
}
## Before each wall and over the tea table: how bright and how far, and the ground below.
const WALL_LIGHT := Vector2(9.0, 10.0)
const WALL_LIGHT_AT := Vector3(0, 3.2, 3.0)
const WALL_POOL := 2.6
const NOOK_LIGHT := Vector2(4.0, 6.5)
const NOOK_POOL := 2.6
## Strings of bulbs: [number of the thing, place on it, number, place, how far it sags].
const TO_NOOK := -1
const GARLAND := [
	[1, Vector3(-2.9, 3.86, 2.18), 33, Vector3(0, 6.2, 0.1), 0.5],
	[33, Vector3(0, 6.2, 0.1), 0, Vector3(3.4, 3.1, 1.95), 0.9],
	[TO_NOOK, Vector3(-2.2, 2.72, 1.45), TO_NOOK, Vector3(2.2, 2.72, 1.45), 0.22],
]

## The ground: [channel of GroundPlan, x, z, x, z, soft edge, value]. Later ones lie on top.
const GROUND := [
	[GroundPlan.TURF, -23, -24, 24, 19, 3.0, 0.12],
	[GroundPlan.TURF, -25.5, -26, -22.4, 21, 1.6, 0.85],
	[GroundPlan.TURF, 24, -26, 27, 21, 1.6, 0.85],
	[GroundPlan.TURF, -25.5, -26, 27, -23.6, 1.6, 0.85],
	[GroundPlan.TURF, -25.5, 14, -9, 21, 3.0, 0.80],
	[GroundPlan.TURF, 13, 14.4, 27, 21, 3.0, 0.75],
	[GroundPlan.TURF, -20, -25, 22, -16, 3.0, 0.62],
	[GroundPlan.TURF, -21, -13, -15, -3, 2.0, 0.72],
	[GroundPlan.TURF, 13, -12, 24, -7, 2.0, 0.60],
	[GroundPlan.TURF, -7.4, 6.6, -1.6, 13, 2.4, 0.46],
	# Crushed stone under the excavator and before the wall of the brickworks.
	[GroundPlan.GRAVEL, -8, -3.4, 3.4, 4.6, 2.2, 0.85],
	[GroundPlan.GRAVEL, 10, -2, 17, 4, 2.0, 0.72],
	[GroundPlan.GRAVEL, -3, -14, 7, -9, 2.4, 0.7],
	# Oil.
	[GroundPlan.STAIN, -5.4, -0.6, 0.6, 3.0, 1.2, 0.80],
	[GroundPlan.STAIN, -17.2, 2.6, -15.2, 4.6, 0.8, 0.85],
	[GroundPlan.STAIN, -14, -1, -11, 1.4, 1.0, 0.72],
	# Hollows where water stands.
	[GroundPlan.WATER, -3.6, 7.0, 3.6, 13.8, 2.0, 0.70],
	[GroundPlan.WATER, -9.6, 5.4, -3.8, 8.4, 1.6, 0.66],
	[GroundPlan.WATER, 4.4, -1.8, 9.0, 1.4, 1.6, 0.66],
	[GroundPlan.WATER, -12, -15, -5, -12.4, 1.6, 0.68],
	# The way out, and the street it leads to.
	[GroundPlan.TURF, -1.4, 17, 5.8, 60, 1.2, 0.0],
	[GroundPlan.TURF, -60, 40, 70, 50, 1.0, 0.0],
	[GroundPlan.GRAVEL, -60, 40, 70, 50, 1.0, 0.0],
]
## Laid with concrete slabs: before the walls of the village and of the building site.
const SLABS: Array[Rect2] = [Rect2(2, -8, 12, 6), Rect2(14, -2, 6, 10)]
const TRACKS := [
	[
		1.95,
		0.46,
		0.8,
		[
			Vector2(2.4, 58),
			Vector2(2.2, 30),
			Vector2(2.6, 18),
			Vector2(4.4, 9),
			Vector2(8.6, 3.4),
			Vector2(13, 2.2)
		]
	],
	[
		1.75,
		0.40,
		0.65,
		[
			Vector2(1.6, 40),
			Vector2(1.0, 19),
			Vector2(-3.4, 11.4),
			Vector2(-9.6, 5.0),
			Vector2(-12, 1)
		]
	],
	[2.0, 0.5, 0.95, [Vector2(3.4, 14), Vector2(3.0, 5.4), Vector2(1.4, 1.6), Vector2(-1.0, 1.0)]],
]

## What the puddles show upside down, see WorksMap.mirrored.
const MIRRORED := {
	"site_office": Color(0.27, 0.17, 0.14, 0.4),
	"hut_blue": Color(0.18, 0.28, 0.38, 0.3),
	"hut_orange": Color(0.42, 0.20, 0.10, 0.3),
	"base_workshop": Color(0.22, 0.17, 0.13, 0.0),
	"base_booth": Color(0.36, 0.20, 0.14, 0.2),
	"test_house": Color(0.34, 0.20, 0.15, 0.2),
}
## It stands askew: a box round it is much wider than itself.
const SLIM: Array[String] = ["site_office"]

## Blocks of flats round the yard, see CityView.
const TOWN := [
	[-92, -96, 26, 30, 4, 9],
	[-22, -128, 4, 34, 4, 9],
	[36, -136, -4, 9, 5, 16],
	[66, -128, -10, 9, 5, 14],
	[128, -86, -30, 34, 4, 9],
	[14, -196, 6, 40, 4, 16],
	[-86, -178, 16, 34, 4, 16],
	[-148, -118, 34, 10, 6, 17],
	[134, -156, -24, 34, 4, 12],
	[104, 4, 88, 26, 4, 5],
	[150, -20, 80, 30, 4, 9],
	[96, 68, 104, 24, 4, 5],
	[-74, 92, 170, 30, 4, 5],
	[10, 104, 180, 24, 4, 9],
	[-100, -10, 84, 26, 4, 5],
	[-146, 4, 88, 9, 6, 16],
	[-132, 44, 96, 34, 4, 9],
]
const TOWN_CRANES := [[4, -150, 50.0, 200.0, 32.0], [-54, -140, 46.0, 30.0, 30.0]]
const STREET := 45.0
## No trees on the way out.
const ROAD := Rect2(-4, 18, 13, 50)

## The walls by the map their trophies come from; degrees like above, as for the tea table, the rack
## in the workshop and the excavator below.
const WALLS: Dictionary[StringName, Array] = {
	&"village": [7.2, -6.9, -12],
	&"factory": [17.3, -2.6, -50],
	&"site": [20.4, 4.8, -88],
}
## The roof with the tea table, and the ground it takes with the big things round it.
const NOOK := [8.9, 9.4, -62]
const NOOK_FOOT := Rect2(-4.0, -1.5, 8.4, 5.6)
const RACK_IN_WORKSHOP := Vector3(0, 0, -1.68)
const DIGGER := [-1.6, 1.0, 107]
## The one on hire, for everybody, stands before the walls of the range.
const HIRED := [5.6, -13.2, 0]

## Where one looks in at the gate, and where the tools are tried.
const START := [2.2, 17.6, 4]
const TRIAL := [1.2, -11.2, 0]

## How the menu looks at the yard: eyes, target, and the point past which the camera comes and goes,
## so that it walks round the excavator and through the gate of the range. The camera keeps the
## width of its view: on any phone the same things stand at the left and the right edge.
const WIDE := 80.0
const VIEWS: Dictionary[StringName, Array] = {
	&"": [Vector3(-4, 5.2, 23.5), Vector3(1.7, 2.0, 0), Vector3(1.0, 3.4, 11.0)],
	&"tools": [Vector3(-10.9, 1.75, 2.0), Vector3(-13.1, 1.62, -2.9), Vector3(-3.6, 2.8, 13.0)],
	&"excavator": [Vector3(-2.8, 2.5, 12.9), Vector3(-6.8, 2.1, 0.6), Vector3(-2.4, 3.0, 15.0)],
	&"finds": [Vector3(0.2, 1.9, 11.2), Vector3(7.8, 1.0, 7.2), Vector3(1.0, 2.8, 15.0)],
	&"village": [Vector3(2.0, 2.1, 5.6), Vector3(3.9, 1.4, -7.3), Vector3(2.0, 2.8, 8.0)],
	&"factory": [Vector3(8.3, 2.0, 0.7), Vector3(15.2, 1.5, -5.1), Vector3(4.0, 2.8, 8.0)],
	&"site": [Vector3(11.7, 2.0, 2.0), Vector3(20.3, 1.5, 1.7), Vector3(5.0, 2.8, 6.0)],
	&"orders": [Vector3(-6.0, 2.6, -1.0), Vector3(-9.2, 2.6, -9.0), Vector3(-3.6, 2.9, 9.0)],
	&"range": [Vector3(-0.4, 2.6, -10.6), Vector3(2.6, 1.8, -21), Vector3(6.0, 2.9, 3.0)],
}
## What a label in the menu points at.
const SPOTS: Dictionary[StringName, Vector3] = {
	&"tools": Vector3(-12.6, 2.9, -1.4),
	&"excavator": Vector3(-0.2, 2.3, 1.3),
	&"trophies": Vector3(14.8, 3.0, -5.6),
	&"finds": Vector3(8.6, 2.6, 9.6),
	&"orders": Vector3(-8.2, 4.6, -8.6),
	&"range": Vector3(1.2, 3.7, -9.4),
}

## Free for a man to walk, see tests/works_test.gd.
const WAYS := [
	[
		Vector2(2.2, 40),
		Vector2(2.2, 17.6),
		Vector2(2.6, 6.0),
		Vector2(1.4, -6.0),
		Vector2(1.2, -14)
	],
	[Vector2(2.2, 17.6), Vector2(-9.6, 6.4), Vector2(-11.7, 0.6)],  # to the rack
	[
		Vector2(2.6, 6.0),
		Vector2(6.4, -4.2),
		Vector2(10.6, -2.4),
		Vector2(14.8, -0.4),
		Vector2(17.2, 4.8)
	],  # along the trophies
	[Vector2(2.6, 6.0), Vector2(4.0, 8.4), Vector2(6.8, 9.2), Vector2(7.5, 8.8)],  # to the tea
	[Vector2(1.4, -6.0), Vector2(-5.2, -6.9), Vector2(-9.2, -6.6)],  # to the office
	[
		Vector2(-15.4, -14.6),
		Vector2(-6, -17.4),
		Vector2(1.2, -18),
		Vector2(8, -16.4),
		Vector2(15, -15)
	],
	[Vector2(-15.4, -14.6), Vector2(-19.6, -8.0), Vector2(-20.6, -1.0)],  # behind the workshop
]
