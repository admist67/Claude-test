class_name VillageLayout
extends RefCounted
## What stands where in Lipovka. Every lot has its own space: X along the street, Z = 0 at the
## front fence, the yard goes to -Z. Things are [building, x, z, degrees, paint].

## West lots lie at the left hand of the one who comes in.
const WEST := -6.2
const EAST := 4.9
const LOT := 19.2
const DEEP := 24.0

const PAINTS := {
	"": {},
	"green": {"paint_blue": "paint_green"},
	"yellow": {"paint_blue": "paint_yellow"},
	"red": {"paint_blue": "paint_red"},
	"white": {"paint_blue": "paint_white"},
	"grey": {"paint_blue": "paint_grey"},
	"brown_house": {"paint_blue": "paint_red", "log": "log_dark"},
	"green_house": {"paint_blue": "paint_green", "log": "log_red"},
	"old_house": {"paint_blue": "paint_grey", "log": "log_dark"},
	"yellow_house": {"paint_blue": "paint_yellow", "log": "log_dark"},
	"pink_house": {"brick_white": "plaster_pink", "paint_red": "paint_brown"},
	"red_brick": {"brick_white": "brick", "paint_red": "paint_blue"},
	"dark_logs": {"log": "log_dark"},
	"blue_barrel": {"rust": "paint_blue"},
	"blue_hive": {"paint_yellow": "paint_blue"},
	"white_hive": {"paint_yellow": "paint_white"},
	"red_tractor": {"paint_blue": "paint_red", "paint_red": "paint_yellow"},
}

## Front fences: pieces from left to right with the place where each one starts.
const FRONT_MIDDLE := [
	["fence_picket", -9.6],
	["fence_picket", -4.8],
	["gate_small", 0.0],
	["gate_wide", 1.2],
	["fence_picket", 4.8]
]
const FRONT_LEFT := [
	["fence_picket", -9.6],
	["gate_small", -4.8],
	["gate_wide", -3.6],
	["fence_picket", 0.0],
	["fence_picket", 4.8]
]

const LOTS := [
	{
		"side": "west",
		"at": 10.0,
		"front": FRONT_MIDDLE,
		"fence": "grey",
		"things":
		[
			["izba", -4.5, -7.0, 0, "old_house"],
			["shed", 6.4, -15.5, 0, ""],
			["outhouse", 8.0, -21.5, -12, "grey"],
			["well", 5.6, -7.0, 20, ""],
			["woodpile", 3.0, -15.8, 0, ""],
			["stump", 2.6, -12.4, 40, ""],
			["ladder", 5.4, -12.9, 0, ""],
			["cart", 3.2, -4.6, 28, ""],
			["rain_barrel", 0.0, -5.2, 0, ""],
			["garden_bench", -4.2, 0.8, 0, ""],
			["scarecrow", -5.0, -18.0, 15, ""],
			["apple", 8.0, -3.6, 0, ""],
			["apple", -8.4, -12.8, 130, ""],
			["bush", -8.6, -1.6, 0, ""],
			["bush", 2.2, -21.8, 0, ""],
			["buckets", 4.6, -8.4, 50, ""],
		],
		"paths":
		[
			[0.6, 1.5, 0.7, -6.0, 0.9],
			[0.7, -6.0, 0.7, -9.0, 1.2],
			[3.0, 1.5, 3.0, -6.0, 1.9],
			[1.0, -9.0, 6.0, -13.5, 1.2],
			[6.4, -13.0, 8.0, -20.0, 0.8],
			[2.0, -7.5, 5.6, -7.5, 1.6]
		],
		"beds": [[-8.8, 0.4, -22.4, -14.4, ["potato", "potato", "cabbage", "potato"]]],
		"flowers": [[-7.2, -1.8, -2.5]],
	},
	{
		"side": "west",
		"at": -9.2,
		"front": FRONT_MIDDLE,
		"fence": "",
		"things":
		[
			["izba", -4.5, -7.0, 0, ""],
			["banya", 5.6, -18.2, 0, ""],
			["woodpile", 1.4, -19.6, 0, ""],
			["yard_table", 5.6, -7.6, 15, ""],
			["linden", 7.6, -5.2, 0, ""],
			["doghouse", 4.9, -2.0, -30, ""],
			["clothesline", 2.6, -11.6, 0, ""],
			["water_tank", -8.2, -13.0, 0, ""],
			["trellis", -1.6, -12.4, 0, ""],
			["trellis", -4.6, -12.4, 0, ""],
			["garden_bench", -4.4, 0.8, 0, ""],
			["mailbox", -0.35, 0.25, 0, ""],
			["buckets", 2.4, -15.0, 0, ""],
			["bush", 9.0, -12.6, 0, ""],
			["apple", 8.6, -10.8, 70, ""],
		],
		"paths":
		[
			[0.6, 1.5, 0.7, -6.0, 0.9],
			[0.7, -6.0, 0.9, -9.0, 1.2],
			[3.0, 1.5, 3.2, -8.0, 1.7],
			[1.2, -9.0, 4.6, -15.6, 1.0]
		],
		"beds":
		[
			[-8.6, 0.2, -23.0, -14.6, ["cabbage", "potato", "tomato", "cabbage", "corn"]],
		],
		"flowers": [[-7.2, -1.8, -2.5], [1.4, 4.4, -13.0]],
	},
	{
		"side": "west",
		"at": -28.4,
		"front": FRONT_LEFT,
		"fence": "white",
		"things":
		[
			["cottage", -4.4, -7.8, 0, ""],
			["greenhouse", 5.0, -16.6, 90, ""],
			["shed", -6.6, -18.6, 0, "red"],
			["outhouse", -2.6, -21.4, 8, "white"],
			["swing", 5.4, -5.4, 25, ""],
			["tyres", 2.4, -3.4, 0, ""],
			["barrel", 0.6, -4.8, 0, "blue_barrel"],
			["barrel", 1.9, -13.9, 0, ""],
			["pallet", -4.0, -14.4, 20, ""],
			["crate", -4.2, -17.6, 12, ""],
			["crate", -3.4, -18.2, 50, ""],
			["doghouse", 1.6, -10.4, -70, ""],
			["garden_bench", 4.6, 0.8, 0, ""],
			["birch", 8.4, -2.4, 0, ""],
			["apple", 8.4, -11.0, 200, ""],
			["bush", -9.0, -2.0, 0, ""],
		],
		"paths":
		[
			[-4.2, 1.5, -4.4, -2.8, 1.1],
			[-1.8, 1.5, -1.2, -2.6, 1.7],
			[-1.2, -2.8, 1.2, -9.0, 1.2],
			[1.2, -9.0, 3.0, -13.4, 1.0],
			[1.2, -11.5, -5.6, -16.2, 1.0],
			[5.4, -5.4, 5.4, -5.0, 2.0]
		],
		"beds": [[-0.8, 2.6, -22.6, -15.6, ["cabbage", "potato", "tomato", "potato"]]],
		"flowers": [[-8.2, -6.0, -3.9], [-2.6, -0.6, -3.9], [2.4, 8.0, -1.2]],
	},
	{
		"side": "west",
		"at": -47.6,
		"front": FRONT_MIDDLE,
		"fence": "green",
		"things":
		[
			["izba_veranda", -4.9, -6.9, 0, "green_house"],
			["shed", 6.6, -17.6, 0, ""],
			["water_tank", 2.2, -17.0, 0, ""],
			["beehive", 5.2, -4.2, 0, ""],
			["beehive", 6.6, -4.6, 6, "blue_hive"],
			["beehive", 8.0, -4.2, -5, "white_hive"],
			["beehive", 5.8, -6.4, 0, "white_hive"],
			["beehive", 7.3, -6.7, 8, ""],
			["apple", 4.4, -9.8, 20, ""],
			["apple", 8.0, -9.4, 100, ""],
			["apple", 6.4, -12.8, 240, ""],
			["yard_table", 1.9, -11.4, 80, ""],
			["ladder", 6.9, -14.9, 0, ""],
			["barrel", 4.6, -15.9, 0, ""],
			["garden_bench", -4.8, 0.8, 0, ""],
			["scarecrow", -4.6, -18.4, -10, ""],
			["bush", -9.0, -1.4, 0, ""],
			["bush", 9.0, -20.0, 0, ""],
		],
		"paths":
		[
			[0.6, 1.5, 0.2, -3.6, 1.0],
			[0.2, -3.6, -0.6, -4.9, 1.0],
			[3.0, 1.5, 2.6, -4.0, 1.7],
			[1.4, -4.0, 1.9, -12.0, 1.1],
			[1.9, -12.0, 6.4, -15.4, 1.0]
		],
		"beds": [[-8.8, 0.2, -22.6, -13.4, ["potato", "corn", "cabbage", "tomato", "potato"]]],
		"flowers": [[-8.0, -2.4, -2.5]],
	},
	{
		"side": "west",
		"at": -71.6,
		"wide": 28.8,
		"front":
		[
			["fence_rails", -14.4],
			["fence_rails", -9.6],
			["gate_wide", -4.8],
			["fence_rails", -1.2],
			["fence_rails", 3.6],
			["fence_rails", 8.4]
		],
		"fence": "grey",
		"things":
		[
			["barn", 1.5, -13.0, 0, ""],
			["tractor", -7.0, -7.6, 28, ""],
			["cart", 9.6, -8.4, -62, ""],
			["haystack", 11.0, -14.6, 0, ""],
			["haystack", 11.6, -18.6, 50, ""],
			["bale", -10.6, -14.0, 10, ""],
			["bale", -10.5, -15.8, -8, ""],
			["bale", -8.6, -14.8, 82, ""],
			["trough", 6.6, -4.4, 8, ""],
			["pallet", -4.4, -17.6, 0, ""],
			["pallet", -4.3, -4.4, 40, ""],
			["crate", -4.7, -11.0, 0, ""],
			["crate", -5.5, -11.4, 25, ""],
			["crate", -4.9, -12.1, 70, ""],
			["barrel", -4.5, -9.6, 0, ""],
			["barrel", -5.2, -9.9, 0, "blue_barrel"],
			["barrel", -4.6, -8.9, 0, ""],
			["tyres", -9.8, -5.0, 0, ""],
			["tyres", -8.9, -4.3, 40, ""],
			["ladder", 4.4, -9.0, 0, ""],
			["poplar", -13.4, -20.0, 0, ""],
			["poplar", -10.0, -22.6, 90, ""],
			["poplar", -6.4, -22.0, 200, ""],
			["bush", 13.4, -3.0, 0, ""],
		],
		"paths":
		[
			[-3.0, 1.5, -2.4, -4.0, 2.4],
			[-2.4, -4.0, 1.5, -9.8, 2.6],
			[-2.4, -4.0, -7.0, -8.0, 2.4],
			[1.5, -8.0, 9.0, -10.0, 1.8],
			[2.0, -5.0, 6.6, -5.0, 1.8]
		],
		"beds": [],
		"flowers": [],
	},
	{
		"side": "east",
		"at": 10.0,
		"front": FRONT_MIDDLE,
		"fence": "yellow",
		"things":
		[
			["izba_veranda", -4.9, -6.9, 0, "yellow_house"],
			["shed", 6.6, -16.6, 0, "yellow"],
			["outhouse", 8.4, -21.2, 5, "yellow"],
			["well", 6.0, -6.6, -15, ""],
			["clothesline", 2.6, -12.2, 0, ""],
			["woodpile", 2.8, -17.0, 0, ""],
			["stump", 3.0, -14.6, 10, ""],
			["rain_barrel", -0.4, -10.2, 0, ""],
			["garden_bench", -5.0, 0.8, 0, ""],
			["mailbox", -0.35, 0.25, 0, "red"],
			["apple", 8.2, -10.6, 0, ""],
			["birch", 8.6, -2.6, 60, ""],
			["trellis", -6.6, -12.4, 0, ""],
			["bush", 5.4, -1.6, 0, ""],
		],
		"paths":
		[
			[0.6, 1.5, 0.2, -3.6, 1.0],
			[0.2, -3.6, -0.6, -4.9, 1.0],
			[3.0, 1.5, 2.8, -5.0, 1.7],
			[2.0, -5.0, 2.6, -13.0, 1.1],
			[2.6, -13.0, 6.6, -14.4, 1.0],
			[6.8, -14.4, 8.4, -19.6, 0.7]
		],
		"beds": [[-8.8, 0.6, -22.8, -13.8, ["corn", "potato", "cabbage", "tomato"]]],
		"flowers": [[-8.0, -2.4, -2.5]],
	},
	{
		"side": "east",
		"at": -9.2,
		"front": FRONT_MIDDLE,
		"fence": "red",
		"things":
		[
			["izba", -4.5, -7.0, 0, "brown_house"],
			["banya", 5.4, -17.4, 0, "dark_logs"],
			["yard_table", 5.0, -8.6, -20, ""],
			["linden", 7.8, -7.4, 120, ""],
			["water_tank", 1.4, -18.6, 0, ""],
			["woodpile", 8.8, -13.6, 90, ""],
			["doghouse", 5.0, -2.2, 20, ""],
			["rain_barrel", -0.2, -5.4, 0, ""],
			["barrel", 2.6, -13.6, 0, ""],
			["garden_bench", -4.2, 0.8, 0, ""],
			["apple", -8.2, -13.0, 0, ""],
			["scarecrow", -3.8, -17.6, 0, ""],
			["bush", -8.8, -1.8, 0, ""],
			["bush", 9.0, -21.8, 0, ""],
		],
		"paths":
		[
			[0.6, 1.5, 0.7, -6.0, 0.9],
			[0.7, -6.0, 0.9, -9.0, 1.2],
			[3.0, 1.5, 3.2, -8.0, 1.7],
			[1.2, -9.0, 4.4, -15.0, 1.0]
		],
		"beds": [[-7.0, 0.0, -23.0, -14.4, ["tomato", "cabbage", "potato", "corn"]]],
		"flowers": [[-7.2, -1.8, -2.5]],
	},
	{
		"side": "east",
		"at": -33.2,
		"wide": 28.8,
		"front": [],
		"fence": "white",
		"things":
		[
			["two_storey", -2.0, -14.0, 0, ""],
			["bus_stop", 9.6, -1.6, 0, ""],
			["notice_board", 3.4, -6.6, 0, ""],
			["garden_bench", -7.6, -7.4, 0, ""],
			["garden_bench", 1.6, -7.4, 0, ""],
			["mailbox", 1.2, -9.4, 0, ""],
			["linden", -6.4, -4.4, 0, ""],
			["linden", 1.4, -4.2, 80, ""],
			["linden", 5.4, -11.0, 200, ""],
			["tower", 9.4, -13.4, 0, ""],
			["swing", -11.4, -6.6, 90, ""],
			["swing", -11.4, -11.0, 90, ""],
			["tyres", -8.8, -4.6, 0, ""],
			["barrel", 6.8, -17.8, 0, ""],
			["barrel", 6.1, -18.2, 0, "blue_barrel"],
			["shed", -10.6, -18.6, 0, ""],
			["bush", -13.2, -1.6, 0, ""],
			["bush", 13.4, -2.2, 0, ""],
			["bush", 13.0, -6.0, 0, ""],
		],
		"paths":
		[
			[-2.0, 1.5, -2.0, -9.0, 2.2],
			[-9.0, -7.6, 5.0, -7.6, 2.2],
			[9.6, 1.5, 9.6, -2.5, 3.0],
			[5.0, -7.6, 9.4, -10.4, 1.5],
			[9.4, -13.4, 9.4, -13.0, 3.6],
			[-11.4, -11.0, -11.4, -6.6, 2.0],
			[7.6, -4.0, 5.0, -7.6, 1.4]
		],
		"beds": [],
		"flowers": [[-7.0, -3.4, -8.6], [-0.6, 1.0, -8.6], [-4.0, -4.0, -2.6], [0.0, 0.0, -2.6]],
	},
	{
		"side": "east",
		"at": -57.2,
		"front": FRONT_LEFT,
		"fence": "green",
		"things":
		[
			["cottage", -4.4, -7.8, 0, "red_brick"],
			["greenhouse", 5.2, -15.8, 0, ""],
			["shed", -6.4, -18.4, 0, "green"],
			["outhouse", -2.4, -21.0, -6, ""],
			["clothesline", 2.0, -11.4, 0, ""],
			["yard_table", 5.0, -5.6, 10, ""],
			["linden", 7.8, -6.2, 40, ""],
			["barrel", 2.0, -14.4, 0, ""],
			["rain_barrel", 0.6, -4.6, 0, ""],
			["woodpile", -3.0, -13.2, 0, ""],
			["garden_bench", 3.6, 0.8, 0, ""],
			["mailbox", -5.1, 0.25, 0, "green"],
			["bush", 8.8, -1.6, 0, ""],
			["bush", -9.0, -13.6, 0, ""],
		],
		"paths":
		[
			[-4.2, 1.5, -4.4, -2.8, 1.1],
			[-1.8, 1.5, -1.2, -2.6, 1.7],
			[-1.2, -2.8, 1.2, -9.0, 1.2],
			[1.2, -9.0, 3.0, -13.4, 1.0],
			[1.2, -12.0, -5.6, -16.0, 1.0]
		],
		"beds": [[-0.8, 8.6, -23.0, -18.0, ["potato", "cabbage", "potato"]]],
		"flowers": [[-8.2, -6.0, -3.9], [-2.6, -0.6, -3.9]],
	},
	{
		"side": "east",
		"at": -76.4,
		"front": FRONT_MIDDLE,
		"fence": "",
		"things":
		[
			["izba", -4.5, -7.0, 0, "green_house"],
			["banya", 5.8, -18.0, 0, ""],
			["cart", 5.4, -5.0, 100, ""],
			["well", 6.4, -11.0, 30, ""],
			["stump", 2.4, -12.6, 0, ""],
			["woodpile", 1.6, -19.4, 0, ""],
			["doghouse", 0.6, -12.0, 60, ""],
			["beehive", -8.4, -13.0, 0, ""],
			["beehive", -7.0, -13.2, 0, "blue_hive"],
			["garden_bench", -4.4, 0.8, 0, ""],
			["apple", 8.4, -8.0, 0, ""],
			["birch", 8.6, -2.2, 0, ""],
			["bush", -8.8, -1.8, 0, ""],
		],
		"paths":
		[
			[0.6, 1.5, 0.7, -6.0, 0.9],
			[0.7, -6.0, 0.9, -9.0, 1.2],
			[3.0, 1.5, 3.2, -8.0, 1.7],
			[1.2, -9.0, 5.0, -15.4, 1.0],
			[3.0, -9.0, 6.4, -10.0, 1.2]
		],
		"beds": [[-8.8, 0.0, -23.0, -15.0, ["corn", "corn", "potato", "cabbage"]]],
		"flowers": [[-7.2, -1.8, -2.5]],
	},
]

## Along the road, in the space of the map: [building, x, z, degrees, paint].
const ROADSIDE := [
	["sign_board", 3.0, 15.8, 0, ""],
	["birch", -9.4, 24.0, 0, ""],
	["birch", -6.6, 26.4, 140, ""],
	["birch", 7.0, 25.0, 60, ""],
	["birch", 9.8, 22.6, 250, ""],
	["linden", -4.7, -18.9, 0, ""],
	["birch", -4.8, -57.6, 30, ""],
	["birch", 4.0, -47.6, 90, ""],
	["poplar", -6.0, -89.0, 0, ""],
	["poplar", 5.4, -89.4, 70, ""],
	["poplar", 9.0, -90.4, 160, ""],
	["poplar", -9.6, -90.2, 260, ""],
	["bale", 12.0, 24.6, 30, ""],
	["haystack", 16.5, 26.0, 0, ""],
]

const POLE_X := 3.6
const POLES: Array[float] = [19.6, 0.4, -18.8, -33.6, -47.6, -66.8, -86.0]
## Insulators of a pole, in its own space.
const INSULATORS: Array[Vector3] = [
	Vector3(-0.65, 6.98, 0.14), Vector3(0.22, 6.98, 0.14), Vector3(0.65, 6.98, 0.14)
]
## Wire to a house: number of the pole, number of the lot, point on the house in the lot's space.
const TO_HOUSES := [
	[0, 0, Vector3(-4.5, 4.7, -3.3)],
	[1, 1, Vector3(-4.5, 4.7, -3.3)],
	[0, 5, Vector3(-4.9, 4.7, -3.4)],
	[1, 6, Vector3(-4.5, 4.7, -3.3)],
	[3, 7, Vector3(-2.0, 6.0, -10.2)],
	[5, 3, Vector3(-4.9, 4.7, -3.4)],
	[6, 9, Vector3(-4.5, 4.7, -3.3)],
]


static func frame(lot: Dictionary) -> Transform3D:
	if lot.side == "west":
		return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(WEST, 0, lot.at))
	return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(EAST, 0, lot.at))


## Where everything of one kind stands, x and z; fences between the yards and behind them not.
static func places(kind: String) -> PackedVector2Array:
	var found := PackedVector2Array()
	for lot: Dictionary in LOTS:
		var space := frame(lot)
		for thing: Array in lot.things:
			if thing[0] == kind:
				var at := space * Vector3(thing[1], 0, thing[2])
				found.append(Vector2(at.x, at.z))
	for thing: Array in ROADSIDE:
		if thing[0] == kind:
			found.append(Vector2(thing[1], thing[2]))
	for i in POLES.size():
		if kind == ("pole_lamp" if i % 2 else "pole"):
			found.append(Vector2(POLE_X, POLES[i]))
	return found


## The lot around a point as x, z, width and depth, or nothing if that is on no lot.
static func lot_at(at: Vector2) -> Rect2:
	for lot: Dictionary in LOTS:
		var wide: float = lot.get("wide", LOT)
		var box := Rect2(EAST, lot.at - wide * 0.5, DEEP, wide)
		if lot.side == "west":
			box.position.x = WEST - DEEP
		if box.has_point(at):
			return box
	return Rect2()
