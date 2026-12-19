extends Node
## The player's lasting state between launches: balance, whether the tutorial is done, how many
## orders were handed over. Saved to user://profile.json after every change.
## Game arguments: --fresh (start a new profile), --tutorial-done (skip the tutorial).

signal changed

const PATH := "user://profile.json"

var money := 0
var tutorial_done := false
var orders_done := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--fresh"):
		from_dict(read(PATH))
	if args.has("--tutorial-done"):
		tutorial_done = true


## An order was handed over: its pay goes to the balance.
func add_order(pay: int, was_tutorial: bool) -> void:
	money += pay
	orders_done += 1
	if was_tutorial:
		tutorial_done = true
	save()
	changed.emit()


## Debug: a new player again (balance 0, the tutorial comes back).
func reset() -> void:
	from_dict({})
	save()
	changed.emit()


func skip_tutorial() -> void:
	tutorial_done = true
	save()
	changed.emit()


func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))


func to_dict() -> Dictionary:
	return {"version": 1, "money": money, "tutorial_done": tutorial_done, "orders": orders_done}


## Missing or broken fields fall back to a new player's values.
func from_dict(d: Dictionary) -> void:
	money = maxi(0, int(d.get("money", 0)))
	tutorial_done = bool(d.get("tutorial_done", false))
	orders_done = maxi(0, int(d.get("orders", 0)))


static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	return j.data if j.data is Dictionary else {}


static func rub(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = " " + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out + " ₽"
