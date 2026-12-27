class_name Job
extends Node3D
## The order that is being worked on in the running game: clears the lots of finished ones, marks
## out the strip, hides the finds, lets a foreman watch and tells the screen. In the open game there
## is none.

var foreman := Foreman.new()
var search: Search
## The work of this attempt has been handed in.
var paid := false

var _site: Worksite
var _player: Player
var _hud: Hud
var _lane: Lane
var _coach: Coach


func _init(site: Worksite, player: Player, hud: Hud) -> void:
	_site = site
	_player = player
	foreman.site = site
	foreman.player = player
	_hud = hud
	name = "Job"
	add_child(foreman)
	search = Search.new(site, player, hud.order.find)
	add_child(search)
	foreman.changed.connect(func() -> void: _hud.order.tell(foreman))
	foreman.goal_met.connect(_on_goal_met)
	foreman.goal_missed.connect(_on_goal_missed)
	foreman.bonus_met.connect(_on_bonus_met)


## The site is whole; from here on everything counts. Also when it is done all over again.
func begin(order: Order) -> void:
	paid = false
	_clear_lots(order)
	if _lane and foreman.order == order:
		_lane.stand_up()
	else:
		_mark_out(order.lane)
	foreman.begin(order)
	_hud.show_order(foreman)
	search.begin(order)
	if _coach:
		_coach.set_physics_process(false)
		_coach.queue_free()
		_coach = null
		_hud.say("")
	if order.number == 1 and order.side == "" and Career.done_count() == 0:
		_coach = Coach.new(_player, foreman, _hud)
		add_child(_coach)


## The goal is reached, but nobody has been paid for it yet.
func is_due() -> bool:
	return foreman.is_done() and not paid


func _mark_out(lane: Dictionary) -> void:
	if _lane:
		_lane.queue_free()
		_lane = null
	if lane:
		_lane = Lane.new(lane)
		add_child(_lane)


## The player goes over to the open game, everything stays as it lies.
func drop() -> void:
	foreman.stop()
	_hud.show_order(null)
	queue_free()


## Where things stood that have been paid for there is nothing now; only what this order is about
## is there again when it is done once more. Of the last houses each one goes for good.
func _clear_lots(order: Order) -> void:
	var gone := order.away.duplicate()
	# Another village, where the brigade has never been.
	for other in [] if order.side else Career.orders():
		if other.map != order.map or (other == order and Career.is_done(order)):
			continue
		if Career.is_done(other):
			gone.append_array(other.targets + other.leans + other.away)
		for i in other.bonuses.size():
			if Career.has_bonus(other, i):
				gone.append_array(other.bonuses[i].get("targets", []).filter(_is_spare.bind(other)))
	var wanted := Order.find(_site, order.names())
	for structure in Order.find(_site, gone):
		if structure not in wanted or order.each:
			_site.clear_away(structure)


## Paid for, and no other order still to be done is about it.
func _is_spare(target: Array, paid: Order) -> bool:
	return not Career.orders().any(
		func(one: Order) -> bool:
			return one != paid and target in one.targets and not Career.is_done(one)
	)


## Whatever happens to the phone now, this much is earned.
func _keep() -> void:
	if is_due():
		Career.keep(foreman.bill())


func _on_bonus_met(_which: int) -> void:
	_hud.order.praise()
	_keep()


func _on_goal_met() -> void:
	_keep()
	_hud.order.win()
	_hud.offer(&"hand_in")


func _on_goal_missed() -> void:
	_hud.order.lose(foreman.order.missed)
	_hud.offer(&"again")
