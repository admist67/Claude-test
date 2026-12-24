extends SceneTree
## Plays the packed game like a thumb would: menu, maps, the map named as the argument, and then
## looks where the labels and panels of the game stand. The export writes scenes anew, and once it
## moved all of them into the corner. Without an argument it only names the maps.

const MENU := "res://scenes/menu.tscn"
const PHONE := Vector2i(1206, 540)
const PATIENCE := 100000

var _fine := true


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		for card in Atlas.cards():
			print("map: ", card.id)
	else:
		Settings.file = "user://check_%s.cfg" % args[0]
		root.size = PHONE
		await _start(args[0])
		await _look_at_the_labels()
		print("%s: %s" % [args[0], "all in place" if _fine else "SCRIPT ERROR: see above"])
	quit()


func _start(id: String) -> void:
	change_scene_to_file(MENU)
	await scene_changed
	var pages: ScreenStack = (current_scene as Menu).pages
	await _wait(5)
	(pages.top().find_child("Play", true, false) as Button).pressed.emit()
	await _wait(5)
	var maps: MapsScreen = pages.top()
	for i in Atlas.cards().size():
		if String(Atlas.cards()[i].id) == id:
			maps.row_of_maps.choose(i)
	_expect(String(maps.chosen().id) == id, "the menu has no card for %s" % id)
	(maps.find_child("Start", true, false) as Button).pressed.emit()
	while not (current_scene is Game and (current_scene as Game).ready_to_play):
		await process_frame
		if Time.get_ticks_msec() > PATIENCE:
			_expect(false, "%s does not get ready to play" % id)
			return


func _look_at_the_labels() -> void:
	await _wait(5)
	var game := current_scene as Game
	if game == null:
		return
	_expect(game.player.tools.size() == ToolCards.ALL.size(), "all tools come along")
	var screen := root.get_visible_rect()
	var counters: Control = game.get_node("Hud/Safe/Counters")
	var destroyed: Control = game.get_node("Hud/Safe/Destroyed")
	_expect(
		not counters.get_global_rect().intersects(destroyed.get_global_rect()),
		"the counters lie on the percentage"
	)
	_expect(counters.position.x > 0.0 and counters.position.y > 0.0, "the counters left the corner")
	for path: String in ["Destroyed", "Panel", "SpeedTest/Panel"]:
		var place := (game.get_node("Hud/Safe/" + path) as Control).get_global_rect()
		_expect(
			absf(place.get_center().x - screen.get_center().x) <= 1.0 and place.position.y > 0.0,
			"%s stands at %s of %s" % [path, place, screen]
		)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _expect(right: bool, otherwise: String) -> void:
	if not right:
		_fine = false
		print("SCRIPT ERROR: ", otherwise)
