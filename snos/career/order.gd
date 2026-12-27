class_name Order
extends RefCounted
## One job of the career: what has to come down, how it is told to the player and what it pays.
## Lines come from a table like VillageOrders; numbers and words are changed there.

## Stands for the job, also in the saved progress: never change the id of one that was released.
var id := &""
## From 1, as it is written on the paper.
var number := 1
## MapCard.id of the place.
var map := &""
## The village it comes from, for work beside the orders, see SideJobs; and the weather there.
var side := ""
var look := ""
var title := ""
## What to do, one or two short sentences.
var task := ""
## A line for the loading screen and the beginning of the work.
var advice := ""
## Why it did not work out, for goals that can be missed.
var missed := ""
## The tool it is made for; `must` when nothing else will do.
var tool := &""
var must := false
var pay := 0
## Roubles for every single target instead: each is paid once and then gone. Of such an order the
## bonuses are the targets.
var each := 0
## It waits for this other order instead of its turn.
var after := &""
## Lines for Check.make(), the goal and the two bonuses. A bonus has `pay` too.
var goal := {}
var bonuses: Array[Dictionary] = []
## What the marker shows: [building, x, z] of the nearest one of this kind. A fourth number is the
## share of this one that has to come down where each is paid for: of some most lies flat already.
var targets: Array = []
## What leans on the targets and goes with them once they are paid for.
var leans: Array = []
## What others have cleared out of the way before the work begins.
var away: Array = []
## Where the player begins, -Z is where they look.
var start := Transform3D.IDENTITY
## On the plan from the air: [x, z, width, depth] of what it is about, and how far off them its
## number stands, in units of the screen.
var spots: Array = []
var pin := Vector2.ZERO
## The marked strip: middle of its near end, direction in degrees, length and width; or empty.
var lane := {}


func _init(line: Dictionary, on_map: StringName, place_in_list: int) -> void:
	map = on_map
	number = place_in_list
	for key: String in line:
		if key == "start":
			var from: Array = line.start
			start = Transform3D(
				Basis(Vector3.UP, deg_to_rad(from[2])), Vector3(from[0], 0.05, from[1])
			)
		elif key == "bonuses":
			bonuses.assign(line.bonuses)
		else:
			set(key, line[key])
	if each:
		for target: Array in targets:
			bonuses.append(
				{
					"kind": &"down",
					"need": target[3] if target.size() > 3 else goal.down,
					"targets": [target],
					"text": goal.text,
					"pay": each
				}
			)


## A picture of the place taken in the game.
func picture() -> Texture2D:
	var path := "res://career/pictures/%s.webp" % id
	return load(path) if ResourceLoader.exists(path) else null


## What is written over its title.
func heading() -> String:
	return "ПОДРАБОТКА · %s" % side.to_upper() if side else "НАРЯД № %d" % number


## Every building that the goal or a bonus is about.
func names() -> Array:
	var list := targets.duplicate()
	for line: Dictionary in [goal] + bonuses:
		list.append_array(line.get("targets", []))
		list.append_array(line.get("spared", []))
	return list


## What the loading screen shows instead of the card of the map.
func card() -> MapCard:
	for one in Atlas.cards():
		if one.id == map:
			var made: MapCard = one.duplicate()
			made.title = "%s. %s" % [side, title] if side else title
			made.picture = picture() if picture() else one.picture
			return made
	return null


## Buildings of the site that are meant by a list of [building, x, z], or [building] for all.
static func find(site: Demolition, names: Array) -> Array[Structure]:
	var found: Array[Structure] = []
	for name: Array in names:
		if name.size() == 1:
			for structure in site.structures:
				if structure.blueprint.name == name[0]:
					found.append(structure)
			continue
		var at := Vector2(name[1], name[2])
		var best: Structure
		var least := INF
		for structure in site.structures:
			if structure.blueprint.name != name[0]:
				continue
			var away := at.distance_to(Vector2(structure.middle.x, structure.middle.z))
			if away < least:
				least = away
				best = structure
		if best and best not in found:
			found.append(best)
	return found
