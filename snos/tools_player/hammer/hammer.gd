extends PlayerTool
## Sledgehammer: a heavy swing with a pause to feel its weight. Fitted with a heavier head it can be
## drawn back for as long as one likes, fitted with a wedge it splits wood.

const SOIL := preload("res://materials/destruct/brick.tres")
const ENERGY := 1000.0
const RADIUS := 0.42
const PUSH := 3.4
const REACH := 2.7
## The swing as (time, tilt, turn, roll, position), radians and metres in front of the eyes.
const SWING := [
	[0.00, Vector3(-0.40, 0.12, 0.10), Vector3(0.36, -0.80, -0.72)],
	[0.24, Vector3(0.62, -0.25, -0.12), Vector3(0.34, -0.38, -0.50)],
	[0.30, Vector3(0.66, -0.27, -0.12), Vector3(0.34, -0.36, -0.49)],
	[0.40, Vector3(-1.42, 0.10, 0.22), Vector3(0.12, -0.52, -0.92)],
	[0.47, Vector3(-1.34, 0.10, 0.22), Vector3(0.13, -0.50, -0.86)],
	[0.82, Vector3(-0.40, 0.12, 0.10), Vector3(0.36, -0.80, -0.72)],
]
const STRIKE_AT := 0.385
const RAISED_AT := 0.30

## The heavy head: seconds to draw it back all the way, where it is then, and what the blow is like.
const DRAWS := 0.9
const DRAWN_UP := Vector3(0.66, 0.70, 0.20)
const DRAWN_AT := Vector3(0.05, -0.31, -0.60)
const DRAWN_ENERGY := 9000.0
const DRAWN_RADIUS := 0.74
const DRAWN_PUSH := 5.2
## Drawn back less than this it strikes like the plain one, and how slow it is to lift after a blow.
const TOUCHED := 0.12
const TIRED := 0.68

## The wedge: what a blow does to a trunk that stands, to wood it cannot split and to all the rest.
const CHOPS := 0.52
const WOOD_ENERGY := 2600.0
const BLUNT := 320.0
## How far the swing leans over to set the edge along the grain, radians.
const LEANS := 1.12
## Metres from a hand to its shoulder and to its wrist, and how far that bends, radians.
const ARM := 0.62
const FIST := 0.086
## What is left of the sleeve at rest: the rest of it stays out of sight.
const SLEEVE := 0.42
const WRIST := 1.0

var _time := 9.0
var _struck := true
## 0 … 1: how far the heavy head is drawn back, and how far it was when it came down.
var _drawn := 0.0
var _blow := 0.0
var _buzz := 0.0
var _lean := 0.0
## The swing has begun, and it has yet to be seen what it goes for.
var _looks := false
## 1 when the wedge has just jumped off something hard.
var _bounce := 0.0
var _notches: Notches

@onready var _model: Node3D = $Model
@onready var _hands: Array[Array] = [_hand("left"), _hand("right")]


func _ready() -> void:
	SurfaceLibrary.dress(_model, true)


func fit(modification: StringName) -> void:
	super(modification)
	_time = SWING[-1][0]
	_struck = true
	_drawn = 0.0
	_blow = 0.0
	_lean = 0.0


func put_away() -> void:
	super()
	if _drawn > 0.0:  # it is not left hanging in the air
		fit(mod)


func clear() -> void:
	if _notches:
		_notches.clear()


## While it is drawn back the ring round the button shows how far.
func waiting() -> float:
	return _drawn if not _struck else 0.0


func _process(delta: float) -> void:
	if trigger and _time >= SWING[-1][0]:
		_time = 0.0
		_struck = false
		_blow = 0.0
		_drawn = 0.0
		_looks = mod == &"maul"
	else:
		_move_on(delta)
	_bounce = move_toward(_bounce, 0.0, delta * 3.2)
	var pose := _pose(_time)
	_model.transform = _sway(delta) * pose
	for hand in _hands:
		_turn_hand(hand, pose)


func _move_on(delta: float) -> void:
	if mod == &"heavy" and trigger and not _struck and _time + delta >= RAISED_AT:
		if _drawn == 0.0:
			_sound("strain_grip", 0.7, 1.0)
		_time = RAISED_AT
		_draw_back(delta)
		return
	var from := _time
	_time += delta * (TIRED if _struck and _blow > TOUCHED else 1.0)
	if _struck:
		return
	if from == RAISED_AT and _drawn > TOUCHED:
		_sound("swing", 0.8 + _drawn * 0.6, 1.0 - 0.35 * _drawn)
	elif _time >= 0.26 and from < 0.26:
		_sound("swing", 0.7, 1.0)


func _draw_back(delta: float) -> void:
	var before := _drawn
	_drawn = minf(_drawn + delta / DRAWS, 1.0)
	player.kick(0.05 + 0.10 * _drawn)
	_buzz -= delta
	if _buzz <= 0.0:
		_buzz = 0.13
		Settings.buzz(14, 0.10 + 0.3 * _drawn)
	if _drawn == 1.0 and before < 1.0:
		_sound("strain_grip", 0.5, 0.8)
		Settings.buzz(45, 0.7)


func _sound(key: String, loudness: float, pitch: float) -> void:
	demolition.fx.sounds.play(key, player.eyes().origin - player.eyes().basis.z, loudness, pitch)


## The edge of the wedge goes along the grain: the swing comes from above at a post, from the side at
## a log in a wall, slantwise at a tree.
func _lean_over() -> void:
	_lean = 0.0
	var hit := player.aim(REACH)
	if hit.is_empty() or demolition.material_at(hit) == null:
		return
	var grain := demolition.grain_at(hit)
	var eyes := player.eyes()
	var seen := Vector2(grain.dot(eyes.basis.x), grain.dot(eyes.basis.y))
	if seen.length() > 0.35:
		_lean = LEANS * absf(seen.normalized().x)
	if demolition.wrecking.is_tree(hit):
		_lean = LEANS * 0.75


func _physics_process(_delta: float) -> void:
	if _looks:
		_looks = false
		_lean_over()
	if _struck or _time < STRIKE_AT:
		return
	_struck = true
	_blow = _drawn
	_drawn = 0.0
	var hit := player.aim(REACH)
	if hit.is_empty():
		return
	struck.emit()
	if mod == &"maul":
		_split(hit)
		return
	var power := ENERGY * Tuning.value("hammer")
	var radius := RADIUS * pow(Tuning.value("hammer"), 0.3)
	if hit.collider and not hit.collider is Thing:  # the ground
		demolition.fx.hit(SOIL, hit.position, hit.normal, 300.0 + 900.0 * _blow)
	elif _blow > TOUCHED:
		demolition.wrecking.breach(
			hit,
			lerpf(power, DRAWN_ENERGY * Tuning.value("hammer"), _blow),
			lerpf(radius, DRAWN_RADIUS, _blow),
			lerpf(PUSH, DRAWN_PUSH, _blow)
		)
	else:
		demolition.strike(hit, hit.way, power, radius, PUSH)
	if _blow > TOUCHED:
		_land(hit)
	player.kick(0.42)
	Settings.buzz(35, 0.8)


## What the heavy head adds when it was drawn back.
func _land(hit: Dictionary) -> void:
	var fx := demolition.fx
	var material := demolition.material_at(hit)
	if material == null:
		material = SOIL
	fx.sounds.play("heavy_hit", hit.position, 0.7 + 0.9 * _blow, 1.15 - 0.2 * _blow)
	fx.dust(material, hit.position, hit.normal * 1.8, 0.5 + 0.9 * _blow, 2 + int(5.0 * _blow))
	fx.shaken.emit(hit.position, 0.25 + 0.5 * _blow)


func _split(hit: Dictionary) -> void:
	var material := demolition.material_at(hit)
	var power := Tuning.value("hammer")
	var fx := demolition.fx
	if material == null or material.chip != &"splinter":
		_jump_off(hit, material)
		return
	fx.hit(material, hit.position, hit.normal, 700.0)
	if demolition.wrecking.chop(hit, CHOPS * power):
		if _notches == null:
			_notches = Notches.new()
			demolition.add_child(_notches)
		_notches.deepen(demolition.ride(hit))
		fx.grind(material, hit.position, hit.normal * 3.4 + Vector3.UP, 12)
		fx.sounds.play("chop", hit.position, 1.0)
	elif demolition.wrecking.cleave(hit, player.eyes().basis.x):
		fx.sounds.play("split", hit.position, 1.2)
		fx.snap(material, hit.position, 0.08)
	else:
		demolition.strike(hit, hit.way, WOOD_ENERGY * power, RADIUS, PUSH, true)
	player.kick(0.42)
	Settings.buzz(35, 0.8)


## A wedge does little to stone and nothing to steel.
func _jump_off(hit: Dictionary, material: DestructMaterial) -> void:
	var fx := demolition.fx
	_bounce = 1.0
	if material == null and not hit.collider is Thing:
		_bounce = 0.0  # it sinks into the ground
		fx.hit(SOIL, hit.position, hit.normal, 300.0)
	else:
		demolition.strike(hit, hit.way, BLUNT * Tuning.value("hammer"), RADIUS, 0.8)
		if material != null and material.chip != &"glass":
			fx.ricochet(hit.position, hit.normal)
			fx.sounds.play("metal_hit", hit.position, 0.5, 1.5)
	player.kick(0.34)
	Settings.buzz(60, 0.6)


## A hand as [hand, how it was made, sleeve, how that was made, which way it runs in the model].
func _hand(side: String) -> Array:
	var hand: Node3D = _model.get_node(side)
	var arm: MeshInstance3D = _model.get_node(side + "_arm")
	var along := (arm.transform * arm.get_aabb().get_center() - arm.position).normalized()
	return [hand, hand.basis, arm, arm.transform, along]


## The hands go with the hammer, the shoulders stay with the one who swings it: a hand turns round
## the handle, the wrist bends for what is left.
func _turn_hand(hand: Array, pose: Transform3D) -> void:
	var arm: Node3D = hand[2]
	if mod == &"":  # the plain one is swung as it was made
		(hand[0] as Node3D).basis = hand[1]
		arm.transform = hand[3]
		return
	var made: Transform3D = hand[3]
	var along: Vector3 = hand[4]
	var shoulder := _swing(0.0) * (made.origin + along * ARM)
	var way := pose.affine_inverse() * shoulder - made.origin
	var longer := maxf(way.length() / SLEEVE, 1.0)
	way = way.normalized()
	var turned := Vector3(along.x, 0, along.z).signed_angle_to(Vector3(way.x, 0, way.z), Vector3.UP)
	var round_handle := Basis(Vector3.UP, turned)
	along = round_handle * along
	var bent := along.cross(way)
	var wrist := Basis()
	if bent.length() > 0.001:
		wrist = Basis(bent.normalized(), minf(along.angle_to(way), WRIST))
	var turn := wrist * round_handle * _stretch(hand[4], longer)
	var joint := ((hand[4] as Vector3) * Vector3(1, 0, 1)).normalized() * FIST
	arm.basis = turn * made.basis
	arm.position = made.origin + round_handle * joint - turn * joint
	(hand[0] as Node3D).basis = round_handle * (hand[1] as Basis)


## So many times longer along an axis and as wide as before.
func _stretch(axis: Vector3, times: float) -> Basis:
	var more := axis * (times - 1.0)
	return Basis(
		Vector3.RIGHT + more * axis.x, Vector3.UP + more * axis.y, Vector3.BACK + more * axis.z
	)


func _pose(time: float) -> Transform3D:
	var pose := _swing(time)
	if _drawn > 0.0:
		var part := (1.0 - pow(1.0 - _drawn, 2.0)) * (1.0 - smoothstep(RAISED_AT, STRIKE_AT, time))
		var up := DRAWN_UP.normalized()
		var side := up.cross(Vector3.BACK).normalized()
		pose = pose.interpolate_with(Transform3D(Basis(side, up, side.cross(up)), DRAWN_AT), part)
		var shiver := 0.0035 * _drawn * _drawn
		pose.origin += Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), 0.0) * shiver
	if _bounce > 0.0:
		var up := _bounce * _bounce
		pose = pose * Transform3D(Basis(Vector3.RIGHT, 0.7 * up), Vector3.ZERO)
		pose.origin += Vector3(randfn(0.0, 0.006), 0.05 + randfn(0.0, 0.006), 0.10) * up
	return Transform3D(Basis(Vector3.BACK, -_lean * _leaning(time)), Vector3.ZERO) * pose


## Leaned over only while it comes down.
func _leaning(time: float) -> float:
	return smoothstep(0.02, 0.24, time) * (1.0 - smoothstep(0.5, 0.8, time))


func _swing(time: float) -> Transform3D:
	for i in range(1, SWING.size()):
		if time < SWING[i][0]:
			var part: float = (time - SWING[i - 1][0]) / (SWING[i][0] - SWING[i - 1][0])
			part = part * part if i == 3 else smoothstep(0.0, 1.0, part)
			var turn := (SWING[i - 1][1] as Vector3).lerp(SWING[i][1], part)
			var place := (SWING[i - 1][2] as Vector3).lerp(SWING[i][2], part)
			return Transform3D(Basis.from_euler(turn), place)
	return Transform3D(Basis.from_euler(SWING[0][1]), SWING[0][2])
