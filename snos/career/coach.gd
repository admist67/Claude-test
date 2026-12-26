class_name Coach
extends Node
## Says in the very first order how to walk, look and strike: one line at a time, each until it
## has been done.

const LOOKS := 0.1
const WALKED := 2.5
const TURNED := 0.5
const NEAR := 4.5
## Share of the goal after which nobody needs help any more.
const ENOUGH := 0.12

var _player: Player
var _foreman: Foreman
var _hud: Hud
var _step := 0
var _since := 0.0
var _from := Vector3.ZERO
var _way := Vector3.ZERO
var _lessons: Array[Array]


func _init(player: Player, foreman: Foreman, hud: Hud) -> void:
	_player = player
	_foreman = foreman
	_hud = hud
	_lessons = [
		["Левый палец — идти, правый — смотреть вокруг", _has_walked],
		["Идите к оранжевой метке", _is_there],
		["Большая кнопка справа — удар кувалдой", _has_struck],
		["Бейте по столбам: на них держится крыша", _knows],
	]


func _ready() -> void:
	_from = _player.global_position
	_way = _player.eyes().basis.z
	_hud.say(_lessons[0][0])


func _physics_process(delta: float) -> void:
	_since += delta
	if _since < LOOKS:
		return
	_since = 0.0
	if _step < _lessons.size() and not _knows() and not (_lessons[_step][1] as Callable).call():
		return
	_step = _lessons.size() if _knows() else _step + 1
	_hud.say(_lessons[_step][0] if _step < _lessons.size() else "")
	if _step >= _lessons.size():
		set_physics_process(false)


func _has_walked() -> bool:
	var turned := _way.angle_to(_player.eyes().basis.z)
	return _player.global_position.distance_to(_from) > WALKED and turned > TURNED


func _is_there() -> bool:
	for at in _foreman.goal.marks():
		if (
			Vector2(at.x, at.z).distance_to(
				Vector2(_player.global_position.x, _player.global_position.z)
			)
			< NEAR
		):
			return true
	return false


func _has_struck() -> bool:
	return _foreman.tonnes() > 0.0


func _knows() -> bool:
	return _foreman.goal == null or _foreman.goal.part > ENOUGH
