class_name FactoryLayout
extends RefCounted
## What stands where in the brickworks. Metres, X to the east and Z to the south; the gate is in the
## south. Things are [building, x, z, degrees, paint]; at 0 degrees a front looks to the south, at
## 90 to the east. Long pieces start at their left end and run along their own X.

## West, north, east and south fence.
const YARD := Rect2(-48, -60, 96, 104)
## Half the width of the slab road from the gate to the north end.
const ROAD := 3.0
const ROAD_END := -55.0
const TRACK_X := 42.0

const PAINTS := {
	"": {},
	"red": {"container_blue": "container_red", "paint_blue": "paint_red", "oxide": "machine_green"},
	"rusty": {"container_blue": "rust", "rust": "steel_dark"},
	"green": {"container_blue": "machine_green"},
	"blue_barrel": {"rust": "paint_blue"},
	"grey": {"cab_blue": "paint_grey"},
	"dust": {"brick_raw": "clay_heap"},
	# Pressed and dried, but not fired yet.
	"raw": {"brick": "brick_raw", "brick_new": "brick_raw"},
}

## What a brick passes on its way: clay, press, kiln, yard, rails.
const HALLS := [
	["office", -17.0, 17.0, 0, ""],
	["kiln_hall", 15.5, -23.2, -90, ""],
	["press_shop", -20.5, -10.0, 90, ""],
	["stack", 13.4, -5.0, 0, ""],
	["hopper", -20.5, -40.9, -90, ""],
	["gallery", -20.5, -38.1, -90, ""],
	["silo", -31.0, -16.2, 0, ""],
	["silo", -31.0, -11.6, 0, ""],
	["silo", -31.0, -7.0, 0, ""],
	["gantry", 32.9, 18.0, 0, ""],
	["garage", -37.0, 24.0, 90, ""],
	["substation", -39.0, 6.0, 90, ""],
	["tower", -41.5, -52.5, 0, ""],
	["checkpoint", -7.5, 35.0, 90, ""],
	["gate_steel", 0.0, 44.0, 0, ""],
	["barrier", 0.0, 34.0, 0, ""],
	# Steam from the kiln to the dryers of the press shop, over the road.
	["pipe_rack", -14.9, -15.6, 0, ""],
	["pipe_rack", -8.9, -15.6, 0, ""],
	["pipe_rack", -2.9, -15.6, 0, ""],
	["pipe_rack", 3.1, -15.6, 0, ""],
	# Oil from the tanks to the kiln.
	["pipe_rack", 25.2, -26.0, 90, ""],
	["pipe_rack", 25.2, -32.0, 90, ""],
	["pipe_rack", 25.2, -38.0, 90, ""],
	["fuel_tank", 30.2, -39.8, 0, ""],
	["fuel_tank", 30.2, -44.0, 0, ""],
	["pylon", -44.5, -14.0, 0, ""],
	["pylon", -44.5, -38.0, 0, ""],
]

const THINGS := [
	# In front of the office: wages were waited for here.
	["honor_board", -26.6, 27.6, 90, ""],
	["garden_bench", -21.6, 24.6, 0, ""],
	["garden_bench", -12.4, 24.6, 0, ""],
	["linden", -28.6, 34.5, 40, ""],
	["birch", -19.0, 39.6, 0, ""],
	["birch", -14.2, 40.4, 130, ""],
	["bush", -20.6, 28.0, 0, ""],
	["bush", -13.6, 29.4, 70, ""],
	["bush", -8.0, 27.0, 200, ""],
	["dumpster", -11.6, 10.8, 4, ""],
	["dumpster", -14.2, 11.0, -6, "rusty"],
	# The gate.
	["birch", 9.4, 35.4, 60, ""],
	["bush", 7.4, 39.6, 20, ""],
	["container", 17.2, 40.6, 3, "red"],
	["container", 24.4, 40.2, -4, ""],
	["bus_stop", 10.2, 50.6, -90, ""],
	# The garages.
	["container", -36.8, 13.6, 0, "green"],
	["tyres", -31.9, 18.6, 0, ""],
	["tyres", -31.2, 19.2, 40, ""],
	["tyres", -32.0, 19.6, 80, ""],
	["barrel", -32.4, 29.4, 0, ""],
	["barrel", -31.7, 30.0, 40, "blue_barrel"],
	["gas_rack", -36.4, 31.2, 0, ""],
	["pallet", -33.4, 32.6, 14, ""],
	["dumpster", -29.0, 13.2, 88, "red"],
	# Cable for the substation, scrap behind the silos.
	["cable_drum", -35.4, 0.4, 10, ""],
	["cable_drum", -36.9, -0.8, 64, ""],
	["cable_drum", -34.7, -1.6, -20, ""],
	["cable_drum", -39.6, -2.2, 35, ""],
	["slab_stack", -40.2, -12.4, 86, ""],
	["container", -39.2, -20.2, 84, "rusty"],
	["pallet", -36.0, -10.2, 20, ""],
	["pallet", -35.4, -8.6, -35, ""],
	["barrel", -34.6, -14.2, 0, ""],
	["tyres", -37.8, -15.4, 0, ""],
	["birch", -42.4, -25.2, 20, ""],
	["bush", -36.2, -26.4, 0, ""],
	["bush", -44.6, -30.6, 90, ""],
	["birch", -35.6, -54.4, 200, ""],
	["bush", -37.4, -49.0, 40, ""],
	["ladder", -38.4, 17.05, 180, ""],
	# Between the press shop and the road.
	["pallet", -12.6, -3.6, 8, ""],
	["pallet", -12.9, -5.2, 95, ""],
	["brick_stack", -11.0, -17.2, 4, "raw"],
	["brick_stack", -11.0, -18.6, -3, "raw"],
	["brick_stack", -12.6, -17.6, 2, "raw"],
	["rubble_heap", -12.9, -22.4, 30, "dust"],
	["rubble_heap", -27.6, -22.6, 110, "dust"],
	# The kiln gate: the last load.
	["brick_stack", 6.9, -16.4, 5, ""],
	["brick_stack", 7.0, -17.8, -4, ""],
	["brick_stack", 7.6, -24.6, 12, ""],
	# At the foot of the stack.
	["dumpster", 8.8, -8.2, 8, ""],
	["rubble_heap", 18.4, -4.6, 70, "dust"],
	["bush", 16.6, -8.4, 0, ""],
	["barrel", 9.6, -3.4, 0, ""],
	# Behind the hall.
	["pallet", 23.4, -15.4, 86, ""],
	["pallet", 23.6, -16.8, 92, ""],
	["fuel_drum", 22.7, -30.0, 0, ""],
	["fuel_drum", 23.3, -30.5, 0, ""],
	["fuel_drum", 22.7, -31.0, 0, ""],
	["crate", 22.7, -11.4, 14, ""],
	["crate", 22.8, -12.8, 40, ""],
	["cable_drum", 26.6, -16.4, 15, ""],
	# Fired and sorted here: good bricks to the rails, bad ones on the heap.
	["truck", 32.6, -1.4, 168, "grey"],
	["rubble_heap", 35.8, -15.4, 10, "dust"],
	["rubble_heap", 32.0, -17.6, 130, "dust"],
	["dumpster", 36.0, -12.2, 84, "rusty"],
	["pallet", 31.4, -13.4, 12, ""],
	["pallet", 30.0, -13.9, 70, ""],
	# Fuel. One spark is enough for all of it, up to the wagon.
	["fuel_drum", 27.3, -41.5, 0, ""],
	["fuel_drum", 26.5, -42.1, 0, ""],
	["fuel_drum", 27.3, -42.4, 0, ""],
	["fuel_drum", 26.6, -42.9, 0, ""],
	["fuel_drum", 35.6, -41.6, 0, ""],
	["fuel_drum", 36.4, -42.0, 0, ""],
	["fuel_drum", 35.7, -42.6, 0, ""],
	["fuel_drum", 36.6, -42.9, 0, ""],
	["fuel_drum", 38.2, -37.2, 0, ""],
	["fuel_drum", 38.3, -38.1, 0, ""],
	["fuel_drum", 26.6, -36.8, 0, ""],
	["fuel_drum", 27.4, -36.5, 0, ""],
	["gas_rack", 30.4, -36.4, 0, ""],
	["container", 22.6, -47.6, 80, ""],
	["container", 29.0, -51.0, 4, "red"],
	["container", 36.0, -51.6, -8, "rusty"],
	# The end of the road.
	["slab_stack", -1.4, -56.6, 3, ""],
	["slab_stack", 2.3, -56.9, -7, ""],
	["birch", 7.6, -55.0, 0, ""],
	["bush", 4.8, -57.6, 0, ""],
	["bush", -5.4, -57.2, 60, ""],
	["cable_drum", 6.0, -46.6, 25, ""],
	["container", 11.4, -47.4, 62, "green"],
	# Loading: everything stopped in the middle of the work.
	["truck", 6.3, 21.4, 84, ""],
	["forklift", 9.6, 28.2, 28, ""],
	["slab_stack", 19.6, 15.6, 0, ""],
	["slab_stack", 19.4, 17.8, 3, ""],
	["slab_stack", 23.4, 15.9, -4, ""],
	["pallet", 12.2, 29.6, 24, ""],
	["pallet", 13.8, 29.2, -8, ""],
	["buffer_stop", TRACK_X, 36.2, -90, ""],
	["flatcar", TRACK_X, 19.6, 90, ""],
	["wagon", TRACK_X, 9.6, 90, ""],
	["loco", TRACK_X, -25.0, 90, ""],
	["wagon", TRACK_X, -40.0, 90, "red"],
]

## Rows of brick stacks: [x, z of the first, step in x, step in z, columns, rows], and the places
## from which a stack has already been taken, counted row by row.
const BRICK_ROWS := [
	[10.6, 14.6, 1.34, 1.18, 4, 7, [3, 7, 12, 15, 19, 22, 23, 26, 27]],
	[29.6, 24.6, 1.34, 1.18, 2, 6, [1, 9, 11]],
	[35.0, 24.6, 1.34, 1.18, 2, 6, [8, 10, 11]],
	[29.6, 11.0, 1.34, 1.18, 3, 3, [2, 5, 7]],
	[28.4, -10.8, 1.34, 1.18, 3, 5, [2, 6, 9, 11, 12, 14]],
]

## Under these the ground is dry; weeds grow round them.
const ROOFED: Array[String] = [
	"office", "kiln_hall", "press_shop", "garage", "substation", "checkpoint", "bus_stop"
]
const WEEDY: Array[String] = [
	"stack",
	"hopper",
	"silo",
	"tower",
	"container",
	"fuel_tank",
	"fence_panel",
	"fence_broken",
	"rubble_heap",
	"slab_stack",
	"honor_board",
	"wagon",
	"flatcar",
	"loco",
	"buffer_stop"
]
## One can walk and grass can grow below these.
const OVERHEAD: Array[String] = ["gallery", "gantry", "pipe_rack", "gate_steel", "barrier", "pylon"]
## Things whose top is narrower than their foot.
const SLIM: Array[String] = ["stack"]

const TRACK_FROM := 35.4
const TRACK_PIECE := 6.0
## Joints of the slab road that grass comes out of.
const LANES: Array[float] = [-3.0, -1.0, 1.0, 3.0]
## No woods here: x, z and size. The road, the rails, the power line, the works on the horizon.
const CLEARINGS: Array[Rect2] = [
	Rect2(-7, 40, 14, 60), Rect2(34, -160, 16, 110), Rect2(-84, -160, 40, 100)
]

## Lamps: x, z, degrees. They look at the road; the first six carry the line along it.
const LAMPS := [
	[-4.5, 30.0, 90],
	[-4.5, 12.6, 90],
	[-4.5, -4.8, 90],
	[-4.5, -22.2, 90],
	[-4.5, -39.6, 90],
	[-27.4, 22.0, 0],
	[25.0, 10.4, 180],
	[39.6, -12.0, -90],
]
const ROAD_LAMPS := 5

## The fence goes round with its pattern inwards: first corner and degrees of each side.
const FENCE := {
	"west": [-48.0, 44.0, 90, 26],
	"north": [-48.0, -60.0, 0, 24],
	"east": [48.0, -60.0, -90, 26],
	"south": [48.0, 44.0, 180, 24],
}
const PANEL := 4.0
## Panels, counted from that corner, that are cracked, and those left out for the road and the rails.
const BROKEN := {"west": [6, 15, 20], "north": [4, 13, 18], "east": [8, 17], "south": [5, 16]}
const GONE := {"west": [], "north": [22], "east": [], "south": [11, 12]}

## Mounds: x, z, radius, height, surface.
const HEAPS := [[-31.4, -44.6, 8.0, 3.4, "clay_heap"], [-9.6, -46.4, 5.2, 2.3, "sand_heap"]]

## Streets and doors that have to stay free: lines a man must be able to walk.
const WAYS := [
	[Vector2(0, 52), Vector2(0, 36.5)],  # through the gate to the barrier and past it
	[Vector2(0, 32.5), Vector2(0, -54)],
	[Vector2(-3.6, 23), Vector2(-26, 23)],  # to the office door and along its front
	[Vector2(-17, 23), Vector2(-17, 22)],
	[Vector2(-33, 8), Vector2(38.6, 8)],  # the southern street
	[Vector2(-27.6, 9), Vector2(-27.6, -20)],  # behind the press shop
	[Vector2(-2, -7.6), Vector2(-14, -7.6)],  # its gate
	[Vector2(2, -28.3), Vector2(8, -28.3)],  # the kiln's gate
	[Vector2(24, -1), Vector2(24, -36.5)],  # behind the kiln
	[Vector2(23, -37.6), Vector2(-15, -37.6)],  # the northern street
	[Vector2(33.1, 36), Vector2(33.1, 21)],  # among the bricks
	[Vector2(38.4, 13), Vector2(38.4, -34)],  # along the siding
	[Vector2(-29.6, 15.4), Vector2(-29.6, 33)],  # before the garages
	[Vector2(-43, 20), Vector2(-43, 34)],  # round them
]

## Where wires are fixed, in the space of the building.
const PYLON_WIRES: Array[Vector3] = [
	Vector3(-1.25, 7.91, 0),
	Vector3(1.25, 7.91, 0),
	Vector3(-0.95, 9.31, 0),
	Vector3(0.95, 9.31, 0),
	Vector3(0, 10.74, 0)
]
## Which of them go down to which insulator on the roof of the substation.
const SUBSTATION_WIRES: Dictionary[int, Vector3] = {
	0: Vector3(-0.9, 4.52, 0.04), 4: Vector3(0, 4.52, 0.04), 1: Vector3(0.9, 4.52, 0.04)
}
const LAMP_WIRES: Array[Vector3] = [Vector3(0, 7.62, -0.27), Vector3(0, 7.17, -0.27)]

## What the puddles show upside down: the biggest things of HALLS and how they look from afar.
## Alpha is how much of the wall is windows.
const MIRRORED := {
	"office": Color(0.62, 0.59, 0.53, 0.9),
	"kiln_hall": Color(0.37, 0.31, 0.28, 0.8),
	"press_shop": Color(0.54, 0.52, 0.48, 1.0),
	"stack": Color(0.39, 0.32, 0.28, 0.0),
	"garage": Color(0.44, 0.31, 0.25, 0.3),
	"silo": Color(0.50, 0.48, 0.45, 0.0),
	"tower": Color(0.42, 0.40, 0.36, 0.0),
	"substation": Color(0.56, 0.52, 0.50, 0.0),
	"checkpoint": Color(0.45, 0.44, 0.42, 0.5),
}

## Places laid with concrete slabs: the road, and in front of the two big gates.
const SLABS: Array[Rect2] = [
	Rect2(-ROAD, ROAD_END, 2.0 * ROAD, 119), Rect2(3, -32, 6, 17), Rect2(-15, -18, 12, 18)
]

## The ground: [channel of GroundPlan, x, z, x, z, soft edge, value]. Later ones lie on top.
const GROUND := [
	# Asphalt all over the yard, turf along the fence and in the corners nobody needed.
	[GroundPlan.TURF, -45, -57, 45, 41, 3.0, 0.08],
	[GroundPlan.TURF, -48, -60, -36, -22, 5.0, 0.85],
	[GroundPlan.TURF, -48, -20, -43, 44, 2.5, 0.8],
	[GroundPlan.TURF, -36, -60, 48, -57, 2.5, 0.8],
	[GroundPlan.TURF, -34, 35, -11, 43, 2.5, 0.85],
	[GroundPlan.TURF, 7, 38, 40, 44, 2.0, 0.75],
	[GroundPlan.TURF, 45, -60, 48, 44, 1.0, 0.8],
	[GroundPlan.TURF, 8, -56, 21, -41, 4.0, 0.6],
	[GroundPlan.TURF, 27, -30, 38, -18, 3.0, 0.5],
	[GroundPlan.TURF, 24, 27, 27, 38, 2.0, 0.6],
	# Lawns before the office, with the way to its door between them.
	[GroundPlan.TURF, -25, 25.5, -18.6, 32, 0.8, 0.85],
	[GroundPlan.TURF, -15.4, 25.5, -9, 32, 0.8, 0.85],
	# Clay everywhere the dumpers went, brick dust round the kiln and the brick yard.
	[GroundPlan.STAIN, -36, -50, -6, -38, 5.0, 0.05],
	[GroundPlan.TURF, -34, -50, -7, -36, 3.0, 0.2],
	[GroundPlan.STAIN, -27, -36, -5, -24, 6.0, 0.32],
	[GroundPlan.STAIN, 4, -30, 9, -14, 3.0, 0.30],
	[GroundPlan.STAIN, 9, 13, 17, 26, 3.0, 0.24],
	[GroundPlan.STAIN, 27, 5, 39, 33, 3.0, 0.28],
	[GroundPlan.STAIN, 26, -18, 38, -4, 3.0, 0.22],
	# Ballast; the rails go on through the hole in the fence.
	[GroundPlan.GRAVEL, 40.4, -80, 43.8, 38, 0.8, 1.0],
	[GroundPlan.TURF, 40.6, -80, 43.4, 38, 0.8, 0.0],
	[GroundPlan.GRAVEL, 24, -48, 40, -34, 3.0, 0.7],
	[GroundPlan.GRAVEL, 26, 22, 40, 34, 2.0, 0.6],
	# Oil.
	[GroundPlan.STAIN, -33, 19, -29, 29, 2.5, 0.92],
	[GroundPlan.STAIN, 25, -45, 37, -38, 2.0, 0.85],
	[GroundPlan.STAIN, 41, -29, 43, -21, 1.0, 0.9],
	[GroundPlan.STAIN, 5.4, 18, 7.4, 25, 1.5, 0.85],
	[GroundPlan.STAIN, -37, 5, -35, 7, 1.5, 0.8],
	# Hollows where water stands: wheel tracks, gutters, corners.
	[GroundPlan.WATER, 0.6, 32.6, 2.6, 38.4, 1.4, 0.80],
	[GroundPlan.WATER, -2.4, 14, 0.4, 29, 2.0, 0.66],
	[GroundPlan.WATER, 0.6, -12, 2.4, 4, 1.6, 0.68],
	[GroundPlan.WATER, 4, -9, 10, 3, 2.5, 0.64],
	[GroundPlan.WATER, 25, -4, 38, 5, 3.0, 0.64],
	[GroundPlan.WATER, -2.6, -46, 1, -26, 2.0, 0.66],
	[GroundPlan.WATER, 3.4, 6, 24, 11, 2.5, 0.62],
	[GroundPlan.WATER, -30, 7, -8, 11, 2.5, 0.63],
	[GroundPlan.WATER, -28.4, -18, -27, -4, 1.0, 0.72],
	[GroundPlan.WATER, 25, 14, 27, 34, 1.5, 0.66],
	[GroundPlan.WATER, 14, -44, 22, -38.5, 2.0, 0.66],
	[GroundPlan.WATER, -26, -37, -23.5, -24, 1.5, 0.70],
	[GroundPlan.WATER, -31, 20, -28, 32, 2.0, 0.64],
	# The road goes on to the south.
	[GroundPlan.TURF, -3.6, 42, 3.6, 80, 1.2, 0.0],
	[GroundPlan.TURF, 4, 46, 9, 56, 1.5, 0.2],
]
