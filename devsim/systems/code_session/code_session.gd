class_name CodeSession
extends RefCounted
## M01 rules: one order worked hour by hour with a deck of snippet cards. No rendering: every
## action returns a list of events ({"type": ...}) that the view plays back in order.

const CARDS_PATH := "res://content/cards.json"

var tuning: CodeSessionTuning
var order: Dictionary
var cards: Dictionary  # id -> card definition
var features: Array[Dictionary] = []
var deck: Array[String] = []
var hand: Array[String] = []
var discard: Array[String] = []
var focus := 0
var turn := 0
var played_this_turn := 0
var over := false
var result: Dictionary = {}
var rng := RandomNumberGenerator.new()
var prepared := -1  # hand slot of the card kept from last hour: costs 1 less
var _intent_focus := 0
var _code_i := {}  # pool id -> next snippet index


static func load_json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## Stars for a finished order: readiness minus unfinished features and bugs, rounded to half a
## star (pure: tested).
static func stars_for(
	done: int, need: int, unfinished: int, hidden: int, known: int, t: CodeSessionTuning
) -> float:
	var ready := clampf(float(done) / maxf(1.0, float(need)), 0.0, 1.0)
	var raw := 5.0 * ready - t.unfinished_feature_penalty * unfinished
	raw -= t.hidden_bug_penalty * hidden + t.known_bug_penalty * known
	return clampf(roundf(raw * 2.0) * 0.5, 0.0, 5.0)


static func pay_for(price: int, stars: float, early_hours: int, t: CodeSessionTuning) -> int:
	var mult := lerpf(t.pay_at_0_stars, t.pay_at_5_stars, stars / 5.0)
	mult *= 1.0 + t.early_bonus_per_hour * early_hours
	return roundi(price * mult / 50.0) * 50


func _init(
	order_def: Dictionary, card_db: Dictionary, t: CodeSessionTuning, seed_value: int
) -> void:
	order = order_def
	cards = card_db["cards"]
	tuning = t
	if order.has("tuning"):  # a scripted order (the tutorial) bends the odds
		tuning = t.duplicate()
		for key: String in order["tuning"]:
			tuning.set(key, order["tuning"][key])
	rng.seed = seed_value
	for f: Dictionary in order["features"]:
		var need := maxi(1, roundi(float(f["need"]) * t.need_scale))
		(
			features
			. append(
				{
					"id": f["id"],
					"name": f["name"],
					"type": f["type"],
					"file": f["file"],
					"into": f.get("into", "в " + String(f["name"])),
					"need": need,
					"progress": 0,
					"hidden": 0,
					"known": 0,
					"suspect": false,
					"risk": 0,
				}
			)
		)
	if order.has("deck"):  # scripted draw order, first card on top
		for id: String in order["deck"]:
			deck.push_front(id)
		return
	for id: String in card_db["start_deck"]:
		deck.append(id)
	_shuffle(deck)


func hours() -> int:
	return int(order["hours"])


func clock(t: int = turn) -> String:
	return "%02d:00" % ((int(order["start_hour"]) + t - 1) % 24)


func card(i: int) -> Dictionary:
	return cards[hand[i]]


func start() -> Array[Dictionary]:
	return _begin_turn()


# ------------------------------------------------------------------ queries for the view
func cost(i: int) -> int:
	var c := int(card(i)["cost"])
	if i == prepared and c > 0:
		c -= 1
	return c


## Why the card in hand slot i can't be played now ("" — it can).
func block_reason(i: int) -> String:
	var c := card(i)
	var why := ""
	if over:
		why = "заказ сдан"
	elif int(c["cost"]) < 0:
		why = "не играется"
	elif cost(i) > focus:
		why = "мало фокуса"
	elif c.get("target", "") != "" and targets(i).is_empty():
		var by_target := {
			"type": "%s готово" % _type_name(c["type"]),
			"bugs": "нет найденных багов",
			"started": "сначала напиши код",
		}
		why = by_target.get(c["target"], "некуда")
	return why


func targets(i: int) -> Array[int]:
	var c := card(i)
	var out: Array[int] = []
	for k in features.size():
		var f := features[k]
		var open: bool = f["progress"] < f["need"]
		match c.get("target", ""):
			"type":
				if f["type"] == c["type"] and open:
					out.append(k)
			"any":
				if open:
					out.append(k)
			"started":
				if f["progress"] > 0:
					out.append(k)
			"bugs":
				if f["known"] > 0:
					out.append(k)
	return out


func default_target(i: int) -> int:
	var ts := targets(i)
	if ts.is_empty():
		return -1
	var best := ts[0]
	for k in ts:
		if _target_score(i, k) > _target_score(i, best):
			best = k
	return best


func _target_score(i: int, k: int) -> float:
	var f := features[k]
	match card(i).get("target", ""):
		"started":
			return f["risk"] * 10.0 + (5.0 if f["suspect"] else 0.0) + f["progress"] * 0.01
		"bugs":
			return f["known"]
		"any":
			return f["need"] - f["progress"]
	return -k


## Points the card would add to feature k (for the preview and for play).
func points(i: int, k: int) -> int:
	var c := card(i)
	var p := int(c.get("points", 0)) + int(c.get("combo", 0)) * played_this_turn
	var f := features[k]
	return mini(p, f["need"] - f["progress"])


func can_submit() -> bool:
	if over:
		return false
	for f in features:
		if f["progress"] < f["need"]:
			return false
	return true


func totals() -> Dictionary:
	var d := {"done": 0, "need": 0, "unfinished": 0, "hidden": 0, "known": 0, "suspect": false}
	for f in features:
		d["done"] += mini(f["progress"], f["need"])
		d["unfinished"] += 1 if f["progress"] < f["need"] else 0
		d["need"] += f["need"]
		d["hidden"] += f["hidden"]
		d["known"] += f["known"]
		d["suspect"] = d["suspect"] or f["suspect"]
	return d


## What the player can know: hidden bugs are not counted, the view adds "?".
func predicted_stars() -> float:
	var t := totals()
	return stars_for(t["done"], t["need"], t["unfinished"], 0, t["known"], tuning)


func count_in_deck(id: String) -> int:
	return deck.count(id) + discard.count(id) + hand.count(id)


## Upcoming intents within `ahead` hours, nearest first.
func upcoming(ahead: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it: Dictionary in order["intents"]:
		var h := int(it["hour"])
		if h > turn and h - turn <= ahead:
			out.append(it)
	return out


# ------------------------------------------------------------------ actions
func play(i: int, k: int = -1) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	if block_reason(i) != "":
		return ev
	var c := card(i)
	var id := hand[i]
	if c.get("target", "") != "":
		if k < 0:
			k = default_target(i)
		if not targets(i).has(k):
			return ev
	focus -= cost(i)
	ev.append({"type": "play", "slot": i, "card": id, "feature": k})
	ev.append({"type": "focus", "focus": focus})
	hand.remove_at(i)
	if i == prepared:
		prepared = -1
	elif i < prepared:
		prepared -= 1
	var code := _code_for(c, k)
	if not code.is_empty():
		ev.append({"type": "code", "lines": code, "feature": k, "tone": c.get("tone", "")})
	if c.has("points") and k >= 0:
		var f := features[k]
		var add := mini(
			int(c["points"]) + int(c.get("combo", 0)) * played_this_turn, f["need"] - f["progress"]
		)
		var before: int = f["progress"]
		f["progress"] += add
		(
			ev
			. append(
				{
					"type": "progress",
					"feature": k,
					"from": before,
					"to": f["progress"],
					"done": f["progress"] >= f["need"],
				}
			)
		)
	if c.get("risk", false) and k >= 0:
		var f := features[k]
		f["risk"] += 1
		f["suspect"] = true
		if rng.randf() < tuning.risk_bug_chance:
			f["hidden"] += 1
		ev.append({"type": "suspect", "feature": k})
	if c.get("reveal", false) and k >= 0:
		var f := features[k]
		var n: int = f["hidden"]
		f["known"] += n
		f["hidden"] = 0
		f["suspect"] = false
		f["risk"] = 0
		ev.append({"type": "reveal", "feature": k, "count": n, "known": f["known"], "by": "test"})
	if c.has("fix") and k >= 0:
		var f := features[k]
		var n := mini(int(c["fix"]), f["known"])
		f["known"] -= n
		ev.append({"type": "fix", "feature": k, "count": n, "known": f["known"]})
	if c.has("focus"):
		focus += int(c["focus"])
		ev.append({"type": "focus", "focus": focus, "gain": int(c["focus"])})
	if c.has("adds"):
		discard.append(c["adds"])
		ev.append({"type": "add_card", "card": c["adds"]})
	if c.get("exhaust", false):
		ev.append({"type": "exhaust", "card": id})
	else:
		discard.append(id)
	if c.has("draw"):
		ev.append({"type": "draw", "cards": _draw(int(c["draw"]))})
	played_this_turn += 1
	ev.append({"type": "piles"})
	return ev


## Ends the hour; the card in slot `keep` (if any) stays in hand and costs 1 less next hour.
func end_turn(keep: int = -1) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	if over:
		return ev
	# debt left in hand rots into a bug somewhere already written
	for id in hand:
		if cards[id].get("rots", false) and rng.randf() < tuning.debt_bug_chance:
			var started: Array[int] = []
			for k in features.size():
				if features[k]["progress"] > 0:
					started.append(k)
			if not started.is_empty():
				var k := started[rng.randi() % started.size()]
				features[k]["hidden"] += 1
				features[k]["suspect"] = true
				ev.append({"type": "suspect", "feature": k, "by": "debt"})
	var kept: Array[String] = []
	prepared = -1
	if keep >= 0 and keep < hand.size() and turn < hours() and cards[hand[keep]]["cost"] >= 0:
		kept.append(hand[keep])
		hand.remove_at(keep)
		prepared = 0
	ev.append({"type": "discard", "cards": hand.duplicate(), "keep": keep if kept.size() else -1})
	discard.append_array(hand)
	hand = kept
	# the build of this hour: every hidden bug may crash it
	var crashed: Array[Dictionary] = []
	for k in features.size():
		var f := features[k]
		var n := 0
		for b in f["hidden"]:
			if rng.randf() < tuning.build_reveal_chance:
				n += 1
		if n > 0:
			f["hidden"] -= n
			f["known"] += n
			crashed.append({"feature": k, "count": n, "known": f["known"]})
	ev.append({"type": "build", "crashed": crashed})
	if turn >= hours():
		ev.append_array(submit(true))
		return ev
	ev.append_array(_begin_turn())
	return ev


func submit(deadline := false) -> Array[Dictionary]:
	if over or (not deadline and not can_submit()):
		return []
	over = true
	var t := totals()
	var early := 0 if deadline else hours() - turn
	var stars := stars_for(t["done"], t["need"], t["unfinished"], t["hidden"], t["known"], tuning)
	var reviews: Array = order["reviews"]
	result = {
		"type": "result",
		"deadline": deadline,
		"stars": stars,
		"money": pay_for(int(order["price"]), stars, early, tuning),
		"early": early,
		"done": t["done"],
		"need": t["need"],
		"hidden": t["hidden"],
		"known": t["known"],
		"turns": turn,
		"review": reviews[clampi(floori(stars), 0, reviews.size() - 1)],
	}
	return [result]


# ------------------------------------------------------------------ internals
func _begin_turn() -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	turn += 1
	played_this_turn = 0
	_intent_focus = 0
	var fired: Array[Dictionary] = []
	for it: Dictionary in order["intents"]:
		if int(it["hour"]) == turn:
			fired.append(it)
			match it["kind"]:
				"need":
					for f in features:
						if f["id"] == it["feature"]:
							f["need"] += maxi(1, roundi(float(it["amount"]) * tuning.need_scale))
				"focus":
					_intent_focus += int(it["amount"])
	focus = maxi(0, tuning.focus_per_turn + _intent_focus)
	ev.append({"type": "turn", "turn": turn, "focus": focus})
	for it in fired:
		ev.append({"type": "intent", "intent": it})
	ev.append({"type": "draw", "cards": _draw(tuning.hand_size - hand.size())})
	# fatigue in hand drains this hour's focus
	var drain := 0
	for id in hand:
		drain += int(cards[id].get("drain", 0))
	if drain > 0:
		focus = maxi(0, focus - drain)
		ev.append({"type": "focus", "focus": focus, "gain": -drain})
	ev.append({"type": "piles"})
	return ev


func _draw(n: int) -> Array[String]:
	var got: Array[String] = []
	for _i in n:
		if deck.is_empty():
			if discard.is_empty():
				break
			deck = discard.duplicate()
			discard.clear()
			_shuffle(deck)
		var id: String = deck.pop_back()
		hand.append(id)
		got.append(id)
	return got


func _shuffle(a: Array[String]) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := a[i]
		a[i] = a[j]
		a[j] = tmp


## Snippet lines for this play: the card's own pool, else the target feature's code.
func _code_for(c: Dictionary, k: int) -> Array:
	var pool: Array = []
	var key := ""
	if c.has("code"):
		pool = c["code"]
		key = c["name"]
	elif k >= 0:
		for f: Dictionary in order["features"]:
			if f["id"] == features[k]["id"]:
				pool = f["code"]
		key = features[k]["id"]
	if pool.is_empty():
		return []
	var n: int = _code_i.get(key, rng.randi() % pool.size())
	_code_i[key] = (n + 1) % pool.size()
	return pool[n]


func _type_name(t: String) -> String:
	for f in features:
		if f["type"] == t:
			return f["name"]
	return t
