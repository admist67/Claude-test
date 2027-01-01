extends SceneTree
## Every order of the village: that it can be done, that it can be spoiled, and all pages between
## one order and the next:
## godot --headless --fixed-fps 60 --path . -s res://tests/test_brigade.gd

const FILE := "user://test_brigade.cfg"
const SETTINGS := "user://test_brigade_settings.cfg"
const GAME := "res://scenes/game.tscn"
## What the charge in the player's hands does, and a blow that leaves nothing.
const CHARGE := 42000.0
const REACH := 2.5
const PUSH := 11.0
const HUGE := 400000.0
const PATIENCE := 26.0
## Any charge of a chain follows the last one so quickly.
const NEXT := 0.09

var _failed := 0
var _game: Game
var _site: Worksite


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	# Another number is another round: -- 12
	var given := OS.get_cmdline_user_args()
	seed(int(given[0]) if given else 9)
	Settings.file = SETTINGS
	Settings.read()
	Settings.change("loud_effects", 0.0)  # hours pass in minutes here, too fast for the mixer
	Career.file = FILE
	Career.forget()
	_finish([&"shed"])
	await _test_from_another_map()
	_test_names()
	await _test_birches()
	await _test_pages()
	await _test_izba()
	await _test_tractor()
	await _test_fences()
	await _test_barn()
	await _test_chain()
	await _test_tower()
	await _test_houses()
	await _test_side_job()
	await _test_open_game()
	await _test_trial()
	await _test_first_order()
	_game.queue_free()
	await process_frame
	for path: String in [FILE, FILE + ".new", FILE + ".old", SETTINGS]:
		DirAccess.remove_absolute(path)
	print("brigade: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


## These have been handed in, without their bonuses.
func _finish(ids: Array[StringName]) -> void:
	for id in ids:
		Career.settle(Career.bill(Career.find(id), [], 0.0))


## From the open game somewhere else over the plan into the village.
func _test_from_another_map() -> void:
	for card in Atlas.cards():
		if card.id == &"test_ground":
			Game.chosen = card
	change_scene_to_file(GAME)
	await _arrive()
	_check(_game._job == null, "the open game has no job")
	_game._act(&"pause")
	await _frames(20)
	await _press("Brigade")
	var go: Button = _pages().top().find_child("Go", true, false)
	go.pressed.emit()
	await _arrive()
	_check(Game.order.id == &"birches", "the order that waits begins")
	_check(_game.map.scene_file_path == Game.order.card().scene, "on its own map")


func _arrive() -> void:
	await scene_changed
	_game = current_scene
	while not _game.ready_to_play:
		await process_frame
	_site = _game.demolition
	_site.patient = true


## The next order in the running game, as from the page of the brigade.
func _start(id: StringName) -> void:
	_check(Career.is_open(Career.find(id)), "%s can be started" % id)
	_game._start_order(Career.find(id))
	await _settled()
	_check(_foreman().order.id == id, "%s has begun" % id)
	_check(_foreman().goal.state == Check.State.OPEN, "%s is not done at once" % id)
	_check(not paused and _pages().top() == null, "%s: the game goes on" % id)
	print("%s: %.1f s" % [id, Time.get_ticks_msec() / 1000.0])


func _foreman() -> Foreman:
	return _game._job.foreman


func _goal() -> Check:
	return _foreman().goal


func _pages() -> ScreenStack:
	return _game._hud.pages


func _press(path: String) -> void:
	var button: Button = _pages().top().find_child(path, true, false)
	_check(button != null and button.is_visible_in_tree(), "there is a button %s" % path)
	if button:
		button.pressed.emit()
	await _frames(30)
	await _settled()


## On this map or on another one.
func _settled() -> void:
	while not (current_scene is Game and (current_scene as Game).ready_to_play):
		await process_frame
	_game = current_scene
	_site = _game.demolition
	_site.patient = true


## One press of the red button.
func _blow(places: Array, joules := CHARGE) -> void:
	_game._on_struck(_game.player.tool())
	for at: Vector3 in places:
		_site.explode(at, joules, REACH if joules == CHARGE else 3.6, PUSH)
		await _wait(NEXT)


## Charges on the walls round a building, as high as a hand reaches.
func _round(one: Structure, count: int, height := 1.0) -> Array[Vector3]:
	var list: Array[Vector3] = []
	var half := one.box.size * 0.5
	for i in count:
		var way := Vector3.RIGHT.rotated(Vector3.UP, -PI * 0.25 - i * TAU / count)
		var from := one.box.get_center() + way * Vector3(half.x + 2.0, 0, half.z + 2.0) * 1.2
		from.y = height
		var best := INF
		var spot := from
		for shard in one.center.size():
			var at := one.center[shard]
			if absf(at.y - height) < 0.6 and at.distance_to(from) < best:
				best = at.distance_to(from)
				spot = at + (from - at).normalized() * 0.25
		list.append(spot)
	return list


## Until the goal is met or lost.
func _judged(longest := PATIENCE) -> void:
	for i in int(longest * 4.0):
		if _goal().state in [Check.State.MET, Check.State.LOST]:
			break
		await _wait(0.25)
	await _wait(0.25)


func _expect(met: bool, what: String) -> void:
	await _judged()
	var want := Check.State.MET if met else Check.State.LOST
	_check(_goal().state == want, "%s, it says %s" % [what, _goal().count])
	var offered: Dictionary = _game._hud.touch._buttons[&"hand_in" if met else &"again"]
	_check(offered.shown, "%s, and a button says what to do" % what)


## What the tables name really stands there.
func _test_names() -> void:
	for order in District.of(&"village").orders:
		var lines: Array = order.targets.duplicate()
		lines += order.leans + order.away
		for bonus in order.bonuses:
			lines.append_array(bonus.get("targets", []))
		for name: Array in lines:
			var found := Order.find(_site, [name])
			_check(found.size() > 0, "%s: there is a %s" % [order.id, name[0]])
			if name.size() == 3 and found.size() == 1:
				var away := Vector2(found[0].middle.x - name[1], found[0].middle.z - name[2])
				_check(away.length() < 1.5, "%s: %s is where it should be" % [order.id, name])


func _test_birches() -> void:
	var trees := Order.find(_site, Game.order.targets)
	_check(trees.size() == 4 and _goal().count == "0 из 4", "four birches wait")
	for tree in trees:
		var foot := tree.box.get_center() * Vector3(1, 0, 1)
		await _blow([foot + Vector3(-signf(foot.x) * 0.5, 0.9, 0)])
		await _wait(0.6)
	await _expect(true, "four birches are down")
	_check(_foreman().tonnes() > 0.1, "and weigh something")

	Career.read()
	var kept := Career.take_kept()
	_check(kept != null and kept.order == Game.order, "if the phone dies now it is not lost")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _frames(10)
	Career.read()
	kept = Career.take_kept()
	_check(kept != null and kept.order == Game.order, "nor if it closes the game")
	Career.forget()
	_finish([&"shed"])
	_pages().back()
	await _frames(20)


## Done, paid, a tool bought, on to the next one; and what the pause can do.
func _test_pages() -> void:
	var money := Career.money()
	_game._act(&"pause")
	await _frames(20)
	_check(_pages().top() is PauseScreen, "the pause opens")
	await _press("HandIn")
	_check(_pages().top() is BillScreen, "the bill comes")
	_check(Career.is_done(Game.order) and Career.money() > money, "the work is paid at once")
	money = Career.money()
	await _frames(240)
	var start := InputEventAction.new()
	start.action = &"pause"
	start.pressed = true
	_pages()._input(start)
	await _frames(20)
	_check(_pages().top() is BrigadeScreen, "then the plan with the orders")
	_check(_pages().depth() == 1, "with nothing under it")
	_check((_pages().top() as BrigadeScreen).leads_home, "and the menu behind it")
	var next := (_pages().top() as BrigadeScreen).chosen()
	_check(next.id == &"izba", "with the next one chosen")
	_pages().top().find_child("Buy", true, false).pressed.emit()
	_check(Career.owns(&"charge") and Career.money() < money, "its tool can be bought there")
	_pages().top().find_child("Go", true, false).pressed.emit()
	await _frames(40)
	_check(_foreman().order.id != &"izba", "a second tap in the same moment starts nothing")
	await _press("Shop")
	_check(_pages().top() is ShopScreen, "the shop opens")
	await _press("Rocket")
	_check(_pages().top().find_child("Buy", true, false) == null, "what is too dear stays there")
	_pages().back()
	await _frames(20)
	await _press("Go")
	_check(_foreman().order.id == &"izba", "and the next order begins")
	_check(_game.player.tools.size() == 2, "with what the brigade owns")
	_check(_game.player.tool().scene_file_path.contains("charge"), "the new tool in the hand")
	for id: StringName in [&"birches", &"shed"]:
		for one in Order.find(_site, Career.find(id).targets):
			_check(one.lost_mass >= one.total_mass * 0.99, "%s stay away" % id)


func _test_izba() -> void:
	var house := Order.find(_site, Game.order.targets)[0]
	await _blow(_round(house, 6))
	await _expect(true, "six charges bring the hut down")
	await _wait(3.0)
	_check(_foreman().bonuses[0].state == Check.State.MET, "with one blow")
	_check(_foreman().bonuses[1].state != Check.State.MET, "but the cart stands")
	var had := _goal().part
	await _blow(_round(house, 6), HUGE)
	await _wait(1.0)
	_check(_goal().part > had, "the share goes on: %.2f, %.2f" % [had, _goal().part])
	_check(_goal().state == Check.State.MET, "and it stays done")
	_game._act(&"again")
	_check(house.lost_mass == 0.0, "all over again it stands")
	await _wait(0.5)
	_check(_goal().state == Check.State.OPEN, "and nothing is done")
	for at in _round(house, 6):
		await _blow([at])
		await _wait(1.0)
	await _judged()
	_check(_foreman().bonuses[0].state != Check.State.MET, "six blows are not one")
	_finish([&"izba"])


func _test_tractor() -> void:
	await _start(&"tractor")
	var tractor := Order.find(_site, Game.order.targets)[0]
	for i in 6:
		await _pull(tractor, Vector3(3.4, 1.6, -65.0), 14.0)
	await _expect(true, "the winch gets the tractor on the square")
	_game._act(&"again")
	await _wait(0.3)
	await _blow([tractor.box.end], CHARGE * 0.5)
	await _wait(1.0)
	_check(tractor.lost_mass > 0.0, "something has come off")
	_check(_goal().state == Check.State.OPEN, "and the rest is still worth a rope")
	for i in 6:
		await _blow([tractor.box.get_center()], HUGE)
		await _wait(0.6)
	await _wait(3.0)
	await _expect(false, "in pieces nobody needs it")
	_finish([&"tractor"])


## As the winch does it, from where a man stands with it; lets go when the thing is on the square.
func _pull(one: Structure, hand: Vector3, longest: float) -> void:
	var strip := Lane.Strip.new(Game.order.lane)
	var spent := 0.0
	while spent < longest and _goal().state == Check.State.OPEN:
		var at := _middle_of(one)
		if Vector2(at.x - hand.x, at.z - hand.z).length() < 3.2:
			return
		await physics_frame
		var ask := PhysicsRayQueryParameters3D.create(hand, hand + (at - hand) * 1.5, 15)
		var hit := root.world_3d.direct_space_state.intersect_ray(ask)
		var rider := _site.ride(hit) if hit else {}
		if rider.is_empty():
			return
		for i in 600:
			await physics_frame
			spent += 1.0 / 60.0
			var rope := _site.haul(rider, hand, 4200.0, 1.0 / 60.0)
			if rope == Worksite.SLACK or spent > longest or strip.has(_middle_of(one)):
				break
		await _wait(0.6)
		spent += 0.6


func _middle_of(one: Structure) -> Vector3:
	var biggest: Debris
	for debris in _site.pieces_of(one):
		if biggest == null or debris.mass > biggest.mass:
			biggest = debris
	return biggest.now.origin if biggest else one.middle


func _test_fences() -> void:
	await _start(&"fences")
	var spans := Order.find(_site, Game.order.targets)
	_check(spans.size() > 12, "there are more spans than needed")
	for i in 13:
		await _blow([spans[i].box.get_center()])
	await _expect(true, "any twelve spans will do")
	var said := "%d из %d" % [13, spans.size()]
	_check(_goal().count == said, "it goes on counting: %s" % _goal().count)
	await _look_round(spans.size() - 13)
	_finish([&"fences"])


## Whatever stands has its sign, from whatever side one looks at it.
func _look_round(there: int) -> void:
	var markers: Markers = _game._hud.order._markers
	_check(_goal().marks().size() == there, "%d marks" % _goal().marks().size())
	var shown := {}
	for step in 24:
		_game.player.turn(TAU / 24.0)
		await _frames(3)
		var camera := root.get_camera_3d()
		for one in markers._kinds[0].signs:
			var spot := camera.unproject_position(one.at)
			var room := Rect2(Vector2.ZERO, markers.size)
			var ahead := not camera.is_position_behind(one.at)
			_check(one.visible or not ahead or not room.has_point(spot), "a sign is missing")
			if one.visible:
				shown[one] = true
	_check(shown.size() == there, "%d of %d signs were seen" % [shown.size(), there])


func _test_barn() -> void:
	await _start(&"barn")
	var barn := Order.find(_site, Game.order.targets)[0]
	await _wait(0.4)
	_check(_foreman().bonuses[0].state == Check.State.HOLDS, "nobody was at the farm yet")
	_game.player.stand_at(Transform3D(Basis.IDENTITY, Vector3(-10, 0.05, -66)))
	await _wait(0.4)
	_check(_foreman().bonuses[0].state == Check.State.LOST, "now somebody is")
	_game._act(&"again")
	await _wait(0.4)
	_check(_foreman().bonuses[0].state == Check.State.HOLDS, "a new attempt, a new chance")
	for i in 4:
		await _blow(_round(barn, 8))
		await _wait(1.0)
	await _expect(true, "the barn comes down")
	_check(_foreman().bonuses[0].state == Check.State.MET, "from outside")
	_finish([&"barn"])


func _test_chain() -> void:
	await _start(&"chain")
	var house := Order.find(_site, Game.order.targets)[0]
	await _blow([_round(house, 6)[0]])
	await _wait(3.0)
	_check(_goal().state == Check.State.OPEN, "one charge is not a chain")
	await _blow(_round(house, 6))
	await _expect(true, "six are")
	await _wait(1.0)
	var bill := _foreman().bill()
	_check(bill.chain >= 1500, "and the best chain is written down, %d" % bill.chain)
	var shed := Order.find(_site, Game.order.bonuses[0].targets)[0]
	await _blow(_round(shed, 4), HUGE)
	await _wait(3.0)
	_check(shed.lost_mass > shed.total_mass * 0.5, "the shed is down, too")
	_check(_foreman().bonuses[0].state != Check.State.MET, "but not by the same blow")
	_finish([&"chain"])


func _test_tower() -> void:
	await _start(&"tower")
	var tower := Order.find(_site, Game.order.targets)[0]
	var strip := Lane.Strip.new(Game.order.lane)
	var way := -strip.place.basis.z
	for along: bool in [true, false]:
		var legs: Array[Vector3] = []
		await physics_frame
		for turn: float in [-0.35, 0.35]:
			var out := way.rotated(Vector3.UP, turn) * (6.0 if along else -6.0)
			var foot := Vector3(tower.middle.x, 1.8, tower.middle.z)
			var ask := PhysicsRayQueryParameters3D.create(foot + out, foot)
			var hit := root.world_3d.direct_space_state.intersect_ray(ask)
			legs.append(hit.position + hit.normal * 0.06)
		# Knocking at the other side leaves no mark, so it does not count.
		var back := tower.middle * Vector3(1, 0, 1) + Vector3.UP * 1.2
		var knock := PhysicsRayQueryParameters3D.create(back - way * 6.0, back)
		for i in 4 if along else 0:
			var spot := root.world_3d.direct_space_state.intersect_ray(knock)
			_site.strike(spot, way, 900.0, 0.4, 1.0)
			await _wait(0.2)
		await _blow(legs)
		await _expect(
			along, "blown up %s the tower falls there" % ("in front" if along else "behind")
		)
		_game._act(&"again")
		await _wait(0.3)
	_finish([&"tower"])


## They are paid one by one, and those that are paid stay away.
func _test_houses() -> void:
	await _start(&"houses")
	var houses := Order.find(_site, Game.order.targets)
	var there := houses.size()
	await _blow(_round(houses[3], 6), HUGE)
	await _expect(true, "one house is enough")
	await _look_round(there - 1)
	var money := Career.money()
	_game._act(&"hand_in")
	await _frames(20)
	_check(Career.money() >= money + Game.order.each, "a house is paid")
	await _press("Restart")
	await _wait(0.5)
	_check(houses[3].lost_mass > 0.0, "and gone for good")
	_check(_goal().count == "0 из %d" % (there - 1), "one less to do, it says %s" % _goal().count)


## Work from another village: everything stands there, the weather is another one, and when it is
## paid the next request is on the board.
func _test_side_job() -> void:
	var order := _side_job(["Изба", "Каменный дом"], "")
	_game._start_order(order)
	await _settled()
	_check(_foreman().order == order and Game.order == order, "work beside the orders begins")
	var sun := (_game.get_node("Daylight/Sun") as DirectionalLight3D).light_color
	_check(sun.is_equal_approx(StyleVariants.named(order.look).sun), "in its own weather")
	_check(_game._hud._lesson.is_empty(), "nobody has to learn there")
	_game._act(&"pause")
	await _frames(20)
	await _press("Brigade")
	var board := _pages().top() as BrigadeScreen
	board._plan.choose(order)
	await _frames(4)
	_check(board.chosen() == order, "the board shows what is being worked on")
	_check(board.find_child("Another", true, false) == null, "that is not swapped for another")
	for i in 2:
		_pages().back()
		await _frames(20)
	for done in Career.orders():
		for one in Order.find(_site, done.targets):
			_check(one.lost_mass == 0.0, "%s stands there" % done.id)
	await _blow(_round(Order.find(_site, order.targets)[0], 6), HUGE)
	await _expect(true, "%s comes down" % order.title)
	var money := Career.money()
	_game._act(&"hand_in")
	await _frames(20)
	_check(Career.money() >= money + order.pay, "it is paid")
	_check(_pages().top().find_child("Restart", true, false) == null, "and over")
	for i in 2:  # the first one only ends the counting
		await _press("Next")
	var plan := _pages().top() as BrigadeScreen
	_check(plan.chosen().side != "" and plan.chosen() != order, "more of it is offered at once")
	await _test_wishes()


## A request with one of these titles, and with a wish like this one if it is given.
func _side_job(titles: Array, wish: String) -> Order:
	while true:
		for order in SideJobs.board():
			var is_wished := wish == ""
			for bonus in order.bonuses:
				is_wished = is_wished or bonus.kind == wish
			if order.title in titles and is_wished:
				return order
		for order in SideJobs.board().duplicate():
			SideJobs.replace(order, false)
	return null


## Only with one tool, or without blasting: what strikes with something else spoils the wish.
func _test_wishes() -> void:
	var order := _side_job(["Изба", "Каменный дом", "Амбар"], "only")
	_game._start_order(order)
	await _settled()
	for i in order.bonuses.size():
		var line := order.bonuses[i]
		if line.kind != "only":
			continue
		var by := PlayerTool.new()
		by.id = line.get("tool", &"saw")
		by.mod = line.get("mod", &"")
		_foreman().struck(by)
		_check(_foreman().bonuses[i].state == Check.State.HOLDS, "%s is allowed" % by.id)
		by.id = &"charge"
		by.mod = &"none"
		if line.get("tool") != &"charge":
			_foreman().struck(by)
			_check(_foreman().bonuses[i].state == Check.State.LOST, "a charge spoils %s" % line)
		by.free()


func _test_open_game() -> void:
	_game._act(&"pause")
	await _frames(20)
	await _press("Open")
	_check(Game.order == null and _game._job == null, "the open game knows no order")
	_check(_game.player.tools.size() == ToolCards.ALL.size(), "and has all tools")
	_check(_site.destroyed() == 0.0, "and the whole village")
	_check(_game._card.id == &"village", "and knows where it is")
	_game._act(&"pause")
	await _frames(20)
	await _press("Brigade")
	await _press("Go")
	_check(Game.order != null and _game.player.tools.size() == 2, "and back in the brigade")


## From the shop to the walls at home with something that is not bought yet, and bought there.
func _test_trial() -> void:
	_check(not _game._can_try(), "an order that is not finished is not left for a trial")
	_game._act(&"pause")
	await _frames(20)
	await _press("Open")
	Career.forget()
	Career._owned = [&"hammer", &"saw"] as Array[StringName]
	Career._money = Career.price(&"diamond") + 100
	_game._open_mods(&"saw")
	await _frames(20)
	_pages().top()._touched = &"diamond"
	_game._on_asked(&"try")
	await _arrive()
	_check(Game.is_at_base() and _game._job == null, "it is tried at home")
	_check(_ids() == [&"hammer", &"saw"], "with what the brigade has, %s" % [_ids()])
	_check(_game.player.tool().id == &"saw", "the saw is in the hand")
	_check(_game.player.tool().mod == &"diamond", "with what is on trial")
	var buy: Dictionary = _game._hud.touch._buttons[&"buy"]
	_check(buy.shown, "and a button to buy it")
	_game._act(&"buy")
	_check(Career.owns(&"diamond") and Career.money() == 100, "it is bought there")
	_check(not buy.shown and _game.player.tool().mod == &"diamond", "and stays fitted")
	_game._fit(0)
	_game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _frames(20)
	Career.read()
	_check(
		Career.owns(&"diamond") and Mods.fitted(&"saw") == &"", "what was taken off is written down"
	)
	_pages().back()
	await _frames(20)
	_game._act(&"pause")
	await _frames(20)
	await _press("Shop")
	await _press("Cannon")
	await _press("Try")
	_check(_game.ready_to_play and not paused, "the next trial begins on the same map")
	_check(_ids() == [&"hammer", &"cannon", &"saw"], "now with a cannon, %s" % [_ids()])
	_check(_game.player.tool().id == &"cannon" and not Career.owns(&"cannon"), "in the hand")
	_check(not _game._hud.touch._buttons[&"buy"].shown, "there is no money for it")
	_check(_game._hud._lesson != "", "but it is told how much is missing")
	Career._money = 90_000
	_game._act(&"pause")
	await _frames(20)
	_pages().back()
	await _frames(20)
	_check(_game._hud.touch._buttons[&"buy"].shown, "with the money the button comes")
	_check(_game._hud._lesson == "", "and the words go")
	_game._act(&"pause")
	await _frames(20)
	Career._owned.append(&"cannon")
	_pages().back()
	await _frames(20)
	_check(
		not _game._hud.touch._buttons[&"buy"].shown, "what was bought on a page is not sold again"
	)
	Career._owned.erase(&"cannon")
	Career._money = 100
	Mods.trial = &"cannon"
	_check(_site.destroyed() == 0.0, "the walls stand again")
	_game._act(&"pause")
	await _frames(20)
	await _press("Restart")
	_check(_ids().has(&"cannon"), "it is still there when the walls are up again")
	_check(Career.tools() == [&"hammer", &"saw"], "and nothing is given away")


func _ids() -> Array:
	return _game.player.tools.map(func(tool: PlayerTool) -> StringName: return tool.id)


## The very first order, as somebody new gets it.
func _test_first_order() -> void:
	Career.forget()
	await _start(&"shed")
	await _wait(0.3)
	var lesson := _game._hud._lesson
	_check(not lesson.is_empty(), "it begins with a lesson")
	_game._act(&"again")
	await _wait(0.3)
	_check(_game._hud._lesson == lesson, "all over again also the lesson")
	_game._act(&"pause")
	await _frames(20)
	await _press("Brigade")
	_check(_pages().top() is BrigadeScreen, "the orders can be looked at")
	_pages().back()
	_pages().back()
	await _frames(20)
	await _blow(_round(Order.find(_site, Game.order.targets)[0], 4), HUGE)
	await _expect(true, "the shed comes down")
	_check(_game._hud._lesson.is_empty(), "and the lessons are over")
