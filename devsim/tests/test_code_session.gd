extends GutTest
## M01: the score formula and determinism break silently, so they are tested; the rest is CAPTURE.

const ORDER := "res://content/orders/ashot_site.json"


func _tuning() -> CodeSessionTuning:
	return load("res://data/tuning/code_session.tres").duplicate()


func test_stars_bugs_and_unfinished_cost_stars() -> void:
	var t := _tuning()
	assert_eq(CodeSession.stars_for(33, 33, 0, 0, 0, t), 5.0, "clean and done")
	assert_eq(CodeSession.stars_for(33, 33, 0, 1, 0, t), 4.0, "hidden bug -1")
	assert_eq(CodeSession.stars_for(33, 33, 0, 0, 1, t), 4.0, "known bug -1")
	assert_eq(CodeSession.stars_for(30, 33, 1, 0, 0, t), 3.5, "one feature short")
	assert_eq(CodeSession.stars_for(5, 33, 4, 3, 2, t), 0.0, "never below zero")


func test_pay_scales_with_stars_and_early_hours() -> void:
	var t := _tuning()
	assert_eq(CodeSession.pay_for(12000, 5.0, 0, t), 13800)
	assert_eq(CodeSession.pay_for(12000, 5.0, 2, t), 15200)
	assert_eq(CodeSession.pay_for(12000, 0.0, 0, t), 3600)


func test_kept_card_costs_one_less_next_hour() -> void:
	var s := CodeSession.new(
		CodeSession.load_json(ORDER), CodeSession.load_json(CodeSession.CARDS_PATH), _tuning(), 3
	)
	s.start()
	var slot := -1
	for i in s.hand.size():
		if s.cost(i) > 0:
			slot = i
	var id := s.hand[slot]
	var base := s.cost(slot)
	s.end_turn(slot)
	assert_eq(s.hand[0], id, "the kept card stays in hand")
	assert_eq(s.hand.size(), s.tuning.hand_size, "the hand is refilled to its size")
	assert_eq(s.cost(0), base - 1, "and costs one focus less")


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


## The tutorial's script must stay playable: a card or number change can leave the player stuck.
func test_tutorial_order_plays_as_scripted() -> void:
	var s := CodeSession.new(
		CodeSession.load_json("res://content/orders/ashot_card.json"),
		CodeSession.load_json(CodeSession.CARDS_PATH),
		_tuning(),
		1
	)
	s.start()
	assert_eq(s.hand, ["layout", "function", "copypaste", "query", "layout"] as Array[String])
	s.play(0)  # Вёрстка → Меню 2/4
	s.play(0, 2)  # Функция → Отзывы 4/4
	s.play(0)  # Копипаста → Кнопка 3/3, hides a bug
	assert_eq(s.focus, 0)
	assert_eq(s.block_reason(1), "мало фокуса")
	s.end_turn(1)  # keep the second Вёрстка
	assert_eq(s.cost(0), 0, "the kept Вёрстка is free")
	s.play(0)  # Меню 4/4
	assert_true(s.can_submit())
	assert_eq(s.totals()["hidden"], 1)
	assert_eq(s.hand[0], "test")
	s.play(0)  # Тест finds the bug
	s.play(0)  # Отладка fixes it
	s.submit()
	assert_eq(s.result["stars"], 5.0)
	assert_eq(s.result["money"], 3600)
