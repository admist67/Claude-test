class_name Foreman
extends Node
## Watches the work of one order: asks the goal and the bonuses how far they are and tells who
## listens. Without an order it sleeps.

signal changed
signal goal_met
signal goal_missed
signal bonus_met(which: int)

## Seconds between two looks at the site.
const LOOKS := 0.2

var order: Order
var site: Worksite
var player: Player
var goal: Check
var bonuses: Array[Check] = []

var _since := 0.0
## Kilograms that were gone before the work began.
var _gone := 0.0


func _ready() -> void:
	set_physics_process(false)


## The site has to be whole again, only finished lots may be empty.
func begin(job: Order) -> void:
	order = job
	_gone = _lost()
	goal = Check.make(job.goal, self)
	bonuses.clear()
	for line in job.bonuses:
		bonuses.append(Check.make(line, self))
	_since = 0.0
	set_physics_process(true)
	changed.emit()


func stop() -> void:
	order = null
	goal = null
	bonuses.clear()
	set_physics_process(false)


func is_done() -> bool:
	return goal != null and goal.state == Check.State.MET


## A new blow of the player begins, with this tool.
func struck(by: PlayerTool) -> void:
	for check in _all():
		check.struck(by)


func tonnes() -> float:
	return maxf(_lost() - _gone, 0.0) / 1000.0


## What the work is worth if it is handed over now.
func bill() -> Career.Bill:
	var met: Array[bool] = []
	for check in bonuses:
		met.append(is_done() and check.met())
	var made := Career.bill(order, met, tonnes())
	if goal is CheckBlow:
		made.chain = (goal as CheckBlow).best()
	if order.each:
		made.things = (goal as CheckEach).done
	return made


func _all() -> Array[Check]:
	var list := bonuses.duplicate()
	if goal:
		list.append(goal)
	return list


func _physics_process(delta: float) -> void:
	_since += delta
	if _since < LOOKS:
		return
	_since = 0.0
	if goal.state == Check.State.LOST:
		return
	for i in bonuses.size():
		var check := bonuses[i]
		if check.state == Check.State.MET or check.state == Check.State.LOST:
			continue
		check.look()
		if check.state == Check.State.MET:
			bonus_met.emit(i)
	# Once it is met it goes on counting whatever else comes down, but nothing takes it back.
	var was := goal.state
	goal.look()
	if was == Check.State.MET:
		goal.state = was
	if goal.state != was:
		if goal.state == Check.State.MET:
			goal_met.emit()
		elif goal.state == Check.State.LOST:
			goal_missed.emit()
	changed.emit()


func _lost() -> float:
	var lost := 0.0
	for structure in site.structures:
		lost += structure.lost_mass
	return lost
