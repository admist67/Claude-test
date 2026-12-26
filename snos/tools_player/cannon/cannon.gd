extends Gun
## Hand cannon: a heavy iron ball that punches holes, a load of shot, or two balls on a chain.

const SPEED := 58.0
const FALL := 9.8
const BALL := preload("res://tools_player/cannon/ball.tscn")
const SHOT := preload("res://tools_player/cannon/shot.tscn")
const CHAINSHOT := preload("res://tools_player/cannon/chainshot.tscn")
## How it goes off with another load than the ball.
const LOADS: Dictionary[StringName, Dictionary] = {
	&"grape": {"pause": 1.05, "recoil": 0.16, "muzzle_power": 1.6, "shot_sound": "grape_shot"},
	&"chainshot": {"pause": 1.15, "recoil": 0.12, "muzzle_power": 1.1, "shot_sound": "chain_shot"},
}

var _with_ball := {}

@onready var _chain: Node3D = $Model/Mods/chainshot/loaded


func _ready() -> void:
	super()
	for key: String in LOADS[&"grape"]:
		_with_ball[key] = get(key)


func fit(modification: StringName) -> void:
	super(modification)
	var way: Dictionary = LOADS.get(mod, _with_ball)
	for key: String in way:
		set(key, way[key])


func _shoot(from: Vector3, eyes: Transform3D, way: Vector3) -> void:
	var target := _target(eyes, way)
	match mod:
		&"grape":
			(SHOT.instantiate() as Shot).scatter(demolition, from, (target - from).normalized())
		&"chainshot":
			_throw(CHAINSHOT.instantiate(), from, target, Chainshot.SPEED)
		_:
			_throw(BALL.instantiate(), from, target, SPEED)


func _throw(ball: Projectile, from: Vector3, target: Vector3, fast: float) -> void:
	var flight := minf(from.distance_to(target) / fast, 1.2)
	var speed := (target - from).normalized() * fast
	speed.y += 0.5 * FALL * flight  # aims a little higher for far targets
	ball.gravity = FALL
	ball.launch(demolition, from, speed)


func _process(delta: float) -> void:
	super(delta)
	_chain.visible = _reloaded
