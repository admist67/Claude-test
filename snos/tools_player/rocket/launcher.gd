extends Gun
## Rocket launcher: explosives that reach the far side of the yard. Four thin tubes send a fan of
## small rockets, a thick head goes through the wall first.

const START_SPEED := 18.0
const ROCKETS: Dictionary[StringName, PackedScene] = {
	&"": preload("res://tools_player/rocket/flying_rocket.tscn"),
	&"salvo": preload("res://tools_player/rocket/small.tscn"),
	&"tandem": preload("res://tools_player/rocket/tandem.tscn"),
}
const PAUSES: Dictionary[StringName, float] = {&"": 1.5, &"salvo": 2.1, &"tandem": 1.9}
## The mouths of the four tubes round the middle, the radians to the side and up that each rocket
## goes off by, and the seconds between two of them.
const TUBES: Array[Vector2] = [
	Vector2(-0.04, 0.04), Vector2(0.04, 0.04), Vector2(-0.04, -0.04), Vector2(0.04, -0.04)
]
const FAN: Array[Vector2] = [
	Vector2(-0.132, 0.008), Vector2(0.132, 0.0), Vector2(-0.044, -0.012), Vector2(0.044, 0.016)
]
const RIPPLE := 0.11

## Rockets of a salvo that are gone, and the time to the next one.
var _gone := 9
var _next := 0.0

## What sits in the mouths and flies off.
@onready var _tips: Array[Node3D] = [
	$Model/Mods/salvo/tip0, $Model/Mods/salvo/tip1, $Model/Mods/salvo/tip2, $Model/Mods/salvo/tip3
]
@onready var _head: Node3D = $Model/Mods/tandem/head


func fit(modification: StringName) -> void:
	super(modification)
	pause = PAUSES[mod]
	_gone = TUBES.size()


func put_away() -> void:
	super()
	_gone = TUBES.size()


func _physics_process(delta: float) -> void:
	super(delta)
	if _gone >= TUBES.size():
		return
	_next -= delta
	if _next <= 0.0:
		var eyes := player.eyes()
		var way := -eyes.basis.z
		_send_small(eyes, way)
		player.recoil(recoil * 0.4)


func _shoot(from: Vector3, eyes: Transform3D, way: Vector3) -> void:
	if mod == &"salvo":
		_gone = 0
		_send_small(eyes, way)
		return
	var rocket: Rocket = ROCKETS[mod].instantiate()
	var to := _target(eyes, way)
	rocket.launch(demolition, from, (to - from).normalized() * START_SPEED)


func _flash(at: Vector3, way: Vector3) -> void:
	if mod != &"salvo":  # there every tube has its own
		super(at, way)


## One of the four, from its own tube and a little to its own side.
func _send_small(eyes: Transform3D, way: Vector3) -> void:
	var tube := TUBES[_gone]
	var aside := FAN[_gone]
	_gone += 1
	_next = RIPPLE
	var pose := Transform3D(Basis.from_euler(hold_turn), hold)
	var from := eyes * (pose * (mouth + Vector3(tube.x, tube.y, 0.0)))
	if player.aim(from.distance_to(eyes.origin) + 0.15):
		from = eyes.origin + way * 0.1 + eyes.basis * Vector3(tube.x, tube.y, 0.0)
	var to := _target(eyes, way) - from
	var fly := to.normalized() + eyes.basis.x * aside.x + eyes.basis.y * aside.y
	demolition.fx.muzzle(from + way * 0.15, way, "rocket_small", muzzle_power * 0.6)
	var rocket: Rocket = ROCKETS[mod].instantiate()
	rocket.launch(demolition, from, fly.normalized() * START_SPEED)


func _process(delta: float) -> void:
	super(delta)
	var loaded := _since > pause * 0.55
	for i in _tips.size():
		_tips[i].visible = loaded or i >= _gone
	_head.visible = loaded
