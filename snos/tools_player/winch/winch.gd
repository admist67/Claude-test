extends PlayerTool
## Winch: throws a hook on a cable, then pulls out or pulls over whatever the hook holds. With two
## hooks it ties one thing to another, in a harness it lifts the player.

const SPEED := 48.0
const REACH := 26.0
const POWER := 4200.0
## Seconds: a shorter touch is a tap, after it the winch pulls by itself until the next touch.
const TAP := 0.3
## A piece this near is let go, or it would hit the one who pulls.
const NEAR := 2.3
const PAUSE := 0.45
const HOLD := Vector3(0.23, -0.25, -0.44)
const TURN := Vector3(0.03, 0.05, 0.0)
const MOUTH := Vector3(0.0, 0.052, -0.33)
const GROANS := 0.35
## With a second hook: where the cable of the first one runs out then, how far one may walk away
## with it, and what the ring round the button shows until there is a second end.
const SIDE := Vector3(-0.088, 0.018, -0.2)
const LEASH := 45.0
const HALF_DONE := 0.5
## In the harness: it reaches the arm of a crane, and wood creaks under the weight of a man.
const HIGH := 42.0
const CREAKS := 0.75

var _hook: GrapplingHook
## Two hooks: the end that waits for the other one, and the two once they are tied.
var _first: GrapplingHook
var _pair: TiedPair
var _ascent: Ascent
var _wanted := false
var _held := 0.0
var _alone := false
var _since := 9.0
## How near the piece is to coming out, 0 … 1.
var _strain := 0.0
var _groaned := 0.0
var _winding := 0.0
var _back := 0.0

@onready var _model: Node3D = $Model
@onready var _drum: Node3D = $Model/drum
@onready var _loaded: Node3D = $Model/hook
@onready var _engine: Motor = $Engine
@onready var _cable: MeshInstance3D = $Cable
@onready var _first_cable: MeshInstance3D = $FirstCable
@onready var _spare: Node3D = $Model/Mods/twin/spare


func _ready() -> void:
	SurfaceLibrary.dress(_model, true)
	_cable.visible = false
	_first_cable.visible = false


func fit(modification: StringName) -> void:
	_let_go()
	_untie()
	super(modification)


## What two hooks have tied together goes on without the winch.
func put_away() -> void:
	super()
	_let_go()


func clear() -> void:
	_let_go()
	_untie()


func press() -> void:
	if _pair:
		_untie()
		return
	if _hook:
		if mod != &"twin":  # it pulled by itself
			_let_go()
		return
	super()
	_wanted = _since > PAUSE
	_held = 0.0


func release() -> void:
	super()
	if mod:
		return
	_alone = _hook != null and _held < TAP
	if _hook and not _alone:
		_let_go()


## Half a ring round the button tells that one end is on and the other is still missing.
func waiting() -> float:
	var rest := clampf(1.0 - _since / PAUSE, 0.0, 1.0) if _hook == null else 0.0
	return maxf(rest, HALF_DONE) if _first else rest


func _physics_process(delta: float) -> void:
	_since += delta
	_held += delta
	if _pair and (not is_instance_valid(_pair) or _pair.is_over):
		_pair = null
	if _wanted:
		_wanted = false
		_throw()
	elif mod == &"twin":
		_tie()
	elif _hook == null:
		return
	elif _hook.missed:
		_let_go()
	elif _hook.rider:
		if mod == &"climb":
			_climb(delta)
		else:
			_pull(delta)


func _pull(delta: float) -> void:
	var hand := player.eyes() * (HOLD + MOUTH)
	var was := _strain
	_strain = demolition.haul(_hook.rider, hand, POWER * Tuning.value("machines"), delta)
	if _strain == Worksite.SLACK or not _hook.follow():
		_let_go()
		return
	_groaned += delta
	if _strain < 1.0 and _groaned > GROANS:
		_groaned = 0.0
		demolition.groan(_hook.rider)
		player.kick(0.12 + 0.2 * _strain)
		Settings.buzz(40, 0.25 + 0.5 * _strain)
	elif _strain >= 1.0 and was < 1.0:
		_back = 1.0
		player.kick(0.45)
		Settings.buzz(90, 0.9)
	if _strain >= 1.0 and _hook.global_position.distance_to(player.eyes().origin) < NEAR:
		_let_go()


## The first hook waits where it bit, with the second one the rope is off the winch.
func _tie() -> void:
	if _first and not (is_instance_valid(_first) and _first.follow() and _is_near(_first)):
		_let_go()
		return
	if _hook == null:
		return
	if _hook.missed:
		_drop(_hook)
		_hook = null
		_since = 0.0
	elif _hook.rider and _first == null:
		_first = _hook
		_hook = null
		_since = PAUSE * 0.5
	elif _hook.rider:
		_pair = preload("res://tools_player/winch/tied_pair.tscn").instantiate()
		_pair.tie(demolition, player, _first, _hook)
		_first = null
		_hook = null
		_since = 0.0


func _is_near(hook: GrapplingHook) -> bool:
	return hook.global_position.distance_to(player.global_position) < LEASH


func _untie() -> void:
	if _pair and is_instance_valid(_pair) and not _pair.is_over:
		_pair.let_go()
		demolition.fx.sounds.play("reload", player.eyes().origin, 0.4, 1.3)
	_pair = null
	_since = 0.0


## The rope takes the player along until the feet stand on something or the player lets go.
func _climb(delta: float) -> void:
	if not _hook.follow():
		_let_go()
		return
	if _ascent == null:
		_ascent = Ascent.new(_hook.global_position, _hook.normal)
		player.rope = _ascent
		player.kick(0.25)
		Settings.buzz(60, 0.6)
		demolition.fx.sounds.play("rope_tight", _hook.global_position, 1.0)
	elif player.rope != _ascent:  # arrived, or jumped off
		_let_go()
		return
	_ascent.hook = _hook.global_position
	_groaned += delta
	if _groaned > CREAKS and _ascent.state == Ascent.GOES:
		_groaned = 0.0
		if (_hook.rider.structure as Structure).material_of(_hook.rider.shard).chip == &"splinter":
			demolition.groan(_hook.rider)


func _throw() -> void:
	_since = 0.0
	struck.emit()
	var eyes := player.eyes()
	var way := -eyes.basis.z
	var from := eyes * (HOLD + MOUTH)
	var near := player.aim(from.distance_to(eyes.origin) + 0.15)
	if near:
		from = eyes.origin + way * 0.1
	var reach := HIGH if mod == &"climb" else REACH
	var hit := player.aim(reach)
	var target: Vector3 = hit.position if hit else eyes.origin + way * reach
	_hook = preload("res://tools_player/winch/hook.tscn").instantiate()
	var speed := (target - from).normalized() * SPEED
	speed.y += _hook.gravity * from.distance_to(target) / SPEED * 0.5
	_hook.takes_things = mod == &""
	_hook.shoot(demolition, from, speed, reach)
	_strain = 0.0
	demolition.fx.sounds.play("hook_shot", from, 1.2)
	player.recoil(0.035)
	_back = 0.7


func _let_go() -> void:
	_alone = false
	_wanted = false
	_strain = 0.0
	_since = 0.0
	_cable.visible = false
	_first_cable.visible = false
	if _ascent and player.rope == _ascent:
		player.rope = null
	_ascent = null
	if _hook or _first:
		demolition.fx.sounds.play("reload", player.eyes().origin, 0.4, 1.3)
	_drop(_hook)
	_drop(_first)
	_hook = null
	_first = null


func _drop(hook: GrapplingHook) -> void:
	if is_instance_valid(hook):
		hook.queue_free()


func _process(delta: float) -> void:
	if _hook and not is_instance_valid(_hook):
		_hook = null
	var pulls := _hook != null and not _hook.rider.is_empty()
	if _ascent and _ascent.state == Ascent.HANGS:
		pulls = false
	_winding = move_toward(_winding, 1.0 if pulls else 0.0, delta * 6.0)
	_back = move_toward(_back, 0.0, delta * 4.0)
	_loaded.visible = _hook == null and _pair == null and _since > PAUSE * 0.8
	_spare.visible = _first == null and _pair == null
	# The drum pays out while the hook flies, then turns slower the harder the piece holds.
	var turns := 0.0
	if _hook and _ascent == null:
		turns = lerpf(9.0, 2.0, _strain) if pulls else -40.0
		if _strain >= 1.0:
			turns = 16.0
	elif _ascent:
		turns = 2.2 * player.velocity.length()
	_drum.rotate_x(turns * delta)
	var pitch := 1.25 if _strain >= 1.0 else 1.15 - 0.4 * _strain
	_engine.run(0.42 * _winding if visible else 0.0, pitch, delta)
	var shake := Vector3.ZERO
	if pulls:
		shake = Vector3(randfn(0, 1), randfn(0, 1), 0) * 0.0016 * (1.0 + _strain)
	var pose := Transform3D(Basis.from_euler(TURN + Vector3(0.16 * _back, 0, 0)), HOLD + shake)
	pose.origin += Vector3(0, -0.01, 0.09) * _back + Vector3.FORWARD * 0.05 * _winding
	_model.transform = _sway(delta) * pose
	_draw_cables()


## A cable hangs a little while its hook flies and is a trembling string once it pulls.
func _draw_cables() -> void:
	_cable.visible = _hook != null and visible
	_first_cable.visible = is_instance_valid(_first) and visible
	if _cable.visible:
		var tight := 1.0 if _hook.rider else 0.0
		_string(_cable, _hook, MOUTH, 0.02 * (1.0 - tight), 0.012 * tight * (1.0 - 0.6 * _strain))
	if _first_cable.visible:
		_string(_first_cable, _first, SIDE, 0.05, 0.0)


func _string(
	cable: MeshInstance3D, hook: GrapplingHook, mouth: Vector3, sag: float, hum: float
) -> void:
	if hook.rider:
		hook.follow()
	var from := _model.global_transform * mouth
	var to := hook.global_transform * Vector3(0, 0, 0.03)
	var way := to - from
	if way.length() < 0.05:
		return
	var up := Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT
	var turn := Basis.looking_at(way.normalized(), up)
	cable.global_transform = Transform3D(turn, from).scaled_local(Vector3(1, 1, way.length()))
	cable.set_instance_shader_parameter(&"sag", sag * way.length())
	cable.set_instance_shader_parameter(&"hum", hum)
