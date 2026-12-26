class_name TiedPair
extends Node3D
## Two hooks on one rope with a tackle in the middle that pulls them together. The weaker of the two
## gives in first and flies to the other; the player is free meanwhile.

const POWER := 4200.0
## This near to each other they only hang on the rope, and from here on it pulls again.
const MET := 1.3
const APART := 2.2
## The rope is not endless.
const LONGEST := 60.0
## What only stands by its weight, a car or a crate, gives in to the rope later than what is screwed
## on: seconds.
const HEAVY_AFTER := 1.6
## What came off and got caught holds like anything else: slower than this for so many seconds.
const CREEPS := 0.5
const CAUGHT := 0.7
const GROANS := 0.35
const SAG := 0.05
const TIGHTENS := 0.35
## How far from it the player still feels it.
const FELT := 14.0
const TACKLE := 0.17

## Neither end holds any more.
var is_over := false

var _hooks: Array[GrapplingHook] = []
var _strain: Array[float] = [0.0, 0.0]
var _site: Worksite
var _player: Player
var _age := 0.0
var _met := false
## How long the ends have not come nearer to each other, and how far apart they are.
var _idle := 0.0
var _apart := 0.0
var _groaned := 0.0

@onready var _cable: MeshInstance3D = $Cable
@onready var _tackle: Node3D = $Tackle
@onready var _drum: Node3D = $Tackle/drum
@onready var _engine: Motor = $Engine


func _ready() -> void:
	SurfaceLibrary.dress(_tackle)


func tie(site: Worksite, player: Player, first: GrapplingHook, second: GrapplingHook) -> void:
	_site = site
	_player = player
	_hooks = [first, second]
	add_to_group(Demolition.RUBBLE)
	site.add_child(self)
	global_transform = Transform3D.IDENTITY
	_site.fx.sounds.play("rope_tight", (_end(0) + _end(1)) * 0.5, 1.2)
	Settings.buzz(60, 0.6)
	_lay()


func let_go() -> void:
	is_over = true
	set_physics_process(false)
	for hook in _hooks:
		if is_instance_valid(hook):
			hook.queue_free()
	queue_free()


func _end(which: int) -> Vector3:
	return _hooks[which].global_transform * Vector3(0, 0, 0.03)


func _physics_process(delta: float) -> void:
	_age += delta
	for hook in _hooks:
		if not is_instance_valid(hook) or not hook.follow():
			let_go()
			return
	var apart := _end(0).distance_to(_end(1))
	if apart > LONGEST:
		let_go()
		return
	_met = apart < (APART if _met else MET)
	_idle = _idle + delta if _apart - apart < CREEPS * delta else 0.0
	_apart = apart
	if _met or _age < TIGHTENS:
		_strain = [0.0, 0.0]
		return
	var was := maxf(_strain[0], _strain[1])
	_strain = [_pull(0, delta), _pull(1, delta)]
	if minf(_strain[0], _strain[1]) == Worksite.SLACK:
		let_go()
		return
	_show_strain(was, delta)


## One end is drawn to the other. As long as that one comes along freely, the rope has no hold on
## this.
func _pull(which: int, delta: float) -> float:
	var hook := _hooks[which]
	var other := _strain[1 - which] if _idle < CAUGHT else 0.0
	var loose: bool = (hook.rider.structure as Structure).blueprint.loose
	if loose and _strain[which] < 1.0 and (_age < HEAVY_AFTER or other >= 1.0):
		return 0.0
	var work := 0.0 if other >= 1.0 else POWER * Tuning.value("machines")
	return _site.haul(hook.rider, _end(1 - which), work, delta)


func _show_strain(was: float, delta: float) -> void:
	_groaned += delta
	var middle := (_end(0) + _end(1)) * 0.5
	var near := clampf(1.0 - _player.global_position.distance_to(middle) / FELT, 0.0, 1.0)
	var now := maxf(_strain[0], _strain[1])
	if now >= 1.0 and was < 1.0:
		_player.kick(0.5 * near)
		_site.fx.sounds.play("rope_tight", middle, 1.0, 0.8)
		Settings.buzz(80, 0.8 * near)
	elif _groaned > GROANS and now < 1.0:
		_groaned = 0.0
		for i in 2:
			_site.groan(_hooks[i].rider)
		_player.kick(0.14 * near)


func _process(delta: float) -> void:
	if is_over or not is_instance_valid(_hooks[0]) or not is_instance_valid(_hooks[1]):
		return
	_lay()
	var strain := maxf(_strain[0], _strain[1])
	var pulls := not _met
	var far := _player.global_position.distance_to(_tackle.global_position)
	_engine.run(0.5 / (1.0 + far * 0.12) if pulls else 0.0, lerpf(1.15, 0.8, strain), delta)
	if pulls:
		_drum.rotate_x((16.0 if strain >= 1.0 else lerpf(8.0, 2.0, strain)) * delta)


func _lay() -> void:
	for hook in _hooks:
		if hook.rider:
			hook.follow()
	var from := _end(0)
	var way := _end(1) - from
	if way.length() < 0.05:
		return
	var up := Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT
	var turn := Basis.looking_at(way.normalized(), up)
	_cable.global_transform = Transform3D(turn, from).scaled_local(Vector3(1, 1, way.length()))
	var tight := 0.0 if _met else clampf(_age / TIGHTENS, 0.0, 1.0)
	var sag := (0.25 if _met else SAG * way.length()) * (1.0 - tight)
	_cable.set_instance_shader_parameter(&"sag", sag)
	_cable.set_instance_shader_parameter(&"hum", 0.01 * tight)
	var middle := from + way * 0.5 - turn.y * sag
	_tackle.global_transform = Transform3D(turn, middle)
	_tackle.visible = way.length() > TACKLE * 3.0
