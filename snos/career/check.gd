class_name Check
extends RefCounted
## One thing an order asks for: its goal or a bonus. Looks at the site a few times a second and
## knows how far it has got. The kinds are in career/checks/, numbers come from the order's table.

enum State {
	OPEN,  ## not yet
	HOLDS,  ## true so far, counts when the work is handed over
	MET,  ## earned for good
	LOST,  ## not in this attempt any more
}

## Metres: a marker higher than this would leave the screen of whoever comes near.
const HIGHEST := 5.0

## The line of the table it was made from.
var line := {}
var state := State.OPEN
## 0 … 1 for the bar, and where on the bar the notch of the goal is.
var part := 0.0
var notch := 1.0
## The same in a word or two: "42 %", "6 из 10".
var count := ""

var _foreman: Foreman
var _site: Worksite
var _targets: Array[Structure] = []


## The foreman knows the site, the order and the player; the goal is made before the bonuses.
static func make(from: Dictionary, foreman: Foreman) -> Check:
	var made: Check
	match from.kind:
		&"down":
			made = CheckDown.new()
		&"each":
			made = CheckEach.new()
		&"blow":
			made = CheckBlow.new()
		&"lane":
			made = CheckLane.new()
		&"haul":
			made = CheckHaul.new()
		&"free":
			made = CheckFree.new()
		&"meets":
			made = CheckMeets.new()
		&"outside":
			made = CheckOutside.new()
		&"only":
			made = CheckOnly.new()
		&"scrap":
			made = CheckScrap.new()
	made.line = from
	made._foreman = foreman
	made._site = foreman.site
	made._targets = Order.find(foreman.site, from.get("targets", foreman.order.targets))
	made._begin()
	return made


## What the player reads beside it.
func text() -> String:
	return line.text


## Points in the world for the markers: every target that still stands, also when enough are down.
func marks() -> PackedVector3Array:
	var list := PackedVector3Array()
	if state == State.LOST:
		return list
	for one in _targets:
		if not _is_down(one):
			list.append(above(one.box))
	return list


func met() -> bool:
	return state == State.MET or state == State.HOLDS


## Everything is known, now the numbers of the kind can be set.
func _begin() -> void:
	pass


## A few times a second.
func look() -> void:
	pass


## The player strikes anew: whatever falls from now on is the doing of this blow.
func struck(_by: PlayerTool) -> void:
	pass


func _is_down(one: Structure) -> bool:
	return one.lost_mass >= one.total_mass * line.get("down", 0.5)


func _lost_share() -> float:
	var all := 0.0
	var lost := 0.0
	for one in _targets:
		all += one.total_mass
		lost += one.lost_mass
	return lost / maxf(all, 1.0)


## A little over the roof, or in the middle of what is as high as a tower.
static func above(box: AABB) -> Vector3:
	var middle := box.get_center()
	var over := clampf(box.size.y * 0.15, 0.15, 0.6)
	return Vector3(middle.x, minf(box.end.y + over, HIGHEST), middle.z)


static func percent(share: float) -> String:
	return "%d %%" % floori(share * 100.0 + 0.001)
