extends GutTest
## M01: the score formula and determinism break silently, so they are tested; the rest is CAPTURE.

const ORDER := "res://content/orders/ashot_site.json"


func _tuning() -> CodeSessionTuning:
	return load("res://data/tuning/code_session.tres").duplicate()


func test_stars_bugs_and_unfinished_cost_stars() -> void:
	var t := _tuning()
	assert_eq(CodeSession.stars_for(33, 33, 0, 0, 0, t), 5.0, "clean and done")
	assert_eq(CodeSession.stars_for(33, 33, 0, 1, 0, t), 4.0, "hidden bug -1")
	assert_eq(CodeSession.stars_for(33, 33, 0, 0, 1, t), 4.5, "known bug -0.5")
	assert_eq(CodeSession.stars_for(30, 33, 1, 0, 0, t), 3.5, "one feature short")
	assert_eq(CodeSession.stars_for(5, 33, 4, 3, 2, t), 0.0, "never below zero")


func test_pay_scales_with_stars_and_early_hours() -> void:
	var t := _tuning()
	assert_eq(CodeSession.pay_for(12000, 5.0, 0, t), 13800)
	assert_eq(CodeSession.pay_for(12000, 5.0, 2, t), 15200)
	assert_eq(CodeSession.pay_for(12000, 0.0, 0, t), 3600)


func test_same_seed_same_order() -> void:
	var order := CodeSession.load_json(ORDER)
	var cards := CodeSession.load_json(CodeSession.CARDS_PATH)
	var runs: Array[String] = []
	for _i in 2:
		var s := CodeSession.new(order, cards, _tuning(), 42)
		s.start()
		while not s.over:
			var played := false
			for i in s.hand.size():
				if s.block_reason(i) == "":
					s.play(i)
					played = true
					break
			if not played:
				s.end_turn()
		runs.append(JSON.stringify(s.result))
	assert_eq(runs[0], runs[1], "a seed replays the same order")
