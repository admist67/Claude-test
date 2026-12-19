extends Node
## The one seeded RNG of the game (code.md rule 1). Seed from `--seed=N` / `--seed N` after `--`,
## otherwise random; systems take their own generators from next_seed() so a capture repeats.

var seed_value := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	seed_value = -1
	for i in args.size():
		if args[i].begins_with("--seed="):
			seed_value = int(args[i].substr(7))
		elif args[i] == "--seed" and i + 1 < args.size():
			seed_value = int(args[i + 1])
	if seed_value < 0:
		_rng.randomize()
		seed_value = _rng.randi() % 100000
	_rng.seed = seed_value


func reseed(value: int) -> void:
	seed_value = value
	_rng.seed = value


func next_seed() -> int:
	return _rng.randi()
