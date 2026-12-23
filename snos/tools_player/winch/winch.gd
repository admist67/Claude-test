extends PlayerTool
## Winch: throws a hook on a cable, then pulls out or pulls over whatever the hook holds.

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

var _hook: GrapplingHook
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


func _ready() -> void:
	SurfaceLibrary.dress(_model, true)
	_cable.visible = false


func put_away() -> void:
	super()
	_let_go()


func clear() -> void:
	_let_go()


func press() -> void:
	if _hook:  # it pulled by itself
		_let_go()
		return
	super()
	_wanted = _since > PAUSE
	_held = 0.0


func release() -> void:
	super()
	_alone = _hook != null and _held < TAP
	if _hook and not _alone:
		_let_go()


func waiting() -> float:
	return clampf(1.0 - _since / PAUSE, 0.0, 1.0) if _hook == null else 0.0


func _physics_process(delta: float) -> void:
	_since += delta
	_held += delta
	if _wanted:
		_wanted = false
		_throw()
		return
	if _hook == null:
		return
	if _hook.missed:
		_let_go()
		return
	if _hook.rider.is_empty():
		return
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
		Input.vibrate_handheld(40, 0.25 + 0.5 * _strain)
	elif _strain >= 1.0 and was < 1.0:
		_back = 1.0
		player.kick(0.45)
		Input.vibrate_handheld(90, 0.9)
	if _strain >= 1.0 and _hook.global_position.distance_to(player.eyes().origin) < NEAR:
		_let_go()


func _throw() -> void:
	_since = 0.0
	var eyes := player.eyes()
	var way := -eyes.basis.z
	var from := eyes * (HOLD + MOUTH)
	var near := player.aim(from.distance_to(eyes.origin) + 0.15)
	if near:
		from = eyes.origin + way * 0.1
	var hit := player.aim(REACH)
	var target: Vector3 = hit.position if hit else eyes.origin + way * REACH
	_hook = preload("res://tools_player/winch/hook.tscn").instantiate()
	var speed := (target - from).normalized() * SPEED
	speed.y += _hook.gravity * from.distance_to(target) / SPEED * 0.5
	_hook.shoot(demolition, from, speed, REACH)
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
	if _hook:
		if is_instance_valid(_hook):
			_hook.queue_free()
			demolition.fx.sounds.play("reload", player.eyes().origin, 0.4, 1.3)
		_hook = null


func _process(delta: float) -> void:
	if _hook and not is_instance_valid(_hook):
		_hook = null
	var pulls := _hook != null and not _hook.rider.is_empty()
	_winding = move_toward(_winding, 1.0 if pulls else 0.0, delta * 6.0)
	_back = move_toward(_back, 0.0, delta * 4.0)
	_loaded.visible = _hook == null and _since > PAUSE * 0.8
	# The drum pays out while the hook flies, then turns slower the harder the piece holds.
	var turns := 0.0
	if _hook:
		turns = lerpf(9.0, 2.0, _strain) if pulls else -40.0
		if _strain >= 1.0:
			turns = 16.0
	_drum.rotate_x(turns * delta)
	var pitch := 1.25 if _strain >= 1.0 else 1.15 - 0.4 * _strain
	_engine.run(0.42 * _winding if visible else 0.0, pitch, delta)
	var shake := Vector3.ZERO
	if pulls:
		shake = Vector3(randfn(0, 1), randfn(0, 1), 0) * 0.0016 * (1.0 + _strain)
	var pose := Transform3D(Basis.from_euler(TURN + Vector3(0.16 * _back, 0, 0)), HOLD + shake)
	pose.origin += Vector3(0, -0.01, 0.09) * _back + Vector3.FORWARD * 0.05 * _winding
	_model.transform = _sway(delta) * pose
	_draw_cable()


## The cable hangs a little while the hook flies and is a trembling string once it pulls.
func _draw_cable() -> void:
	_cable.visible = _hook != null and visible
	if not _cable.visible:
		return
	if _hook.rider:
		_hook.follow()
	var from := _model.global_transform * MOUTH
	var to := _hook.global_transform * Vector3(0, 0, 0.03)
	var way := to - from
	if way.length() < 0.05:
		return
	var up := Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT
	var turn := Basis.looking_at(way.normalized(), up)
	_cable.global_transform = Transform3D(turn, from).scaled_local(Vector3(1, 1, way.length()))
	var tight := 1.0 if _hook.rider else 0.0
	_cable.set_instance_shader_parameter(&"sag", lerpf(0.02 * way.length(), 0.0, tight))
	_cable.set_instance_shader_parameter(&"hum", 0.012 * tight * (1.0 - 0.6 * _strain))
