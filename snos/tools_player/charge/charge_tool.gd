extends PlayerTool
## Explosives: stick charges to anything, then set them all off with the remote. Sticky ones also
## fly, shaped ones blow into what they stand on.

signal count_changed(count: int)

const REACH := 3.2
const MOST := 12
const PAUSE := 0.3
## Seconds between two charges of one detonation.
const RIPPLE := 0.09
const HAND := Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.24, -0.27, -0.52))
const REMOTE := Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.22, -0.24, -0.46))
const PLAIN := preload("res://tools_player/charge/plain.tscn")
const OTHERS: Dictionary[StringName, PackedScene] = {
	&"sticky": preload("res://tools_player/charge/sticky.tscn"),
	&"shaped": preload("res://tools_player/charge/shaped.tscn"),
}
## A sticky charge always leaves the hand this fast, metres a second, and this many seconds into the
## swing. It is thrown at what the player looks at, up to so many metres away.
const THROW := 16.5
const LEAVES := 0.12
const FAR := 22.0
## Radians above the look for what is farther.
const LOB := 0.22
const SWING := 0.34

var _placed: Array[Charge] = []
var _fuse := -1.0
var _wanted := false
var _swings := false
var _place_time := 9.0
var _throw_time := 9.0
var _remote_time := 9.0

@onready var _model: Node3D = $Model
@onready var _remote: Node3D = $Remote


func _ready() -> void:
	SurfaceLibrary.dress(_model, true)
	SurfaceLibrary.dress(_remote, true)


func fit(modification: StringName) -> void:
	super(modification)
	_wanted = false
	_swings = false


func press() -> void:
	_wanted = (
		_placed.size() < MOST
		and minf(_place_time, _throw_time - SWING) >= PAUSE
		and _fuse < 0.0
		and not _swings
	)


## Only within a tick: between ticks the physics runs in its own thread and answers nothing.
func _place() -> void:
	_wanted = false
	var hit := player.aim(REACH)
	if hit.is_empty():
		if mod == &"sticky":
			_swings = true
			_throw_time = 0.0
		return
	_place_time = 0.0
	var charge := _new_one()
	charge.put(demolition, hit, player.eyes().basis)
	Settings.buzz(15, 0.4)
	count_changed.emit(_placed.size())


func _throw() -> void:
	_swings = false
	var eyes := player.eyes()
	var from := eyes * Vector3(0.14, -0.06, -0.5)
	if player.aim(0.9):
		from = eyes.origin - eyes.basis.z * 0.1
	var charge := _new_one()
	charge.fling(demolition, Transform3D(eyes.basis * HAND.basis, from), _aim_high(from, eyes))
	demolition.fx.sounds.play("swing", from, 0.7, 1.2)
	player.kick(0.12)
	Settings.buzz(20, 0.4)
	count_changed.emit(_placed.size())


## The speed at which it comes down where the player looks.
func _aim_high(from: Vector3, eyes: Transform3D) -> Vector3:
	var way := -eyes.basis.z
	var hit := player.aim(FAR)
	if hit:
		var to: Vector3 = hit.position - from
		var ahead := Vector2(to.x, to.z).length()
		var square := THROW * THROW
		var g := Charge.WEIGHT
		var room := square * square - g * (g * ahead * ahead + 2.0 * to.y * square)
		if room > 0.0 and ahead > 0.1:
			var angle := atan((square - sqrt(room)) / (g * ahead))
			var flat := Vector3(to.x, 0, to.z) / ahead
			return (flat * cos(angle) + Vector3.UP * sin(angle)) * THROW
	return way.rotated(eyes.basis.x, minf(LOB, PI * 0.5 - asin(way.y))) * THROW


func _new_one() -> Charge:
	var charge: Charge = OTHERS.get(mod, PLAIN).instantiate()
	_placed.append(charge)
	charge.tree_exiting.connect(_forget.bind(charge))
	return charge


func _forget(charge: Charge) -> void:
	if charge in _placed:  # it fell out of the world
		_placed.erase(charge)
		count_changed.emit(_placed.size())


func detonate() -> void:
	if _placed.is_empty() or _fuse >= 0.0:
		return
	_fuse = 0.22
	_remote_time = 0.0
	struck.emit()
	demolition.fx.sounds.play("beep", player.eyes().origin - player.eyes().basis.z, 0.6)
	Settings.buzz(20, 0.5)


func count() -> int:
	return _placed.size()


func clear() -> void:
	var all := _placed.duplicate()
	_placed.clear()
	for charge: Charge in all:
		charge.queue_free()
	_fuse = -1.0
	_wanted = false
	_swings = false
	count_changed.emit(0)


func _process(delta: float) -> void:
	_place_time += delta
	_throw_time += delta
	_remote_time += delta
	var reach := sin(maxf(0.0, 1.0 - _place_time / 0.35) * PI)
	var pose := HAND.translated(Vector3(-0.1, 0.06, -0.25) * reach)
	# Back over the shoulder, then past the camera; the next one comes up from below.
	var swing := sin(clampf(_throw_time / 0.26, 0.0, 1.0) * PI)
	var gone := smoothstep(LEAVES, 0.24, _throw_time)
	gone *= 1.0 - smoothstep(SWING, SWING + PAUSE, _throw_time)
	pose.origin += Vector3(-0.04, 0.16, -0.2) * swing + Vector3(0, -0.6, 0.1) * gone
	pose.basis = Basis(Vector3.RIGHT, 0.7 * swing - 1.0 * gone) * pose.basis
	_model.transform = _sway(delta) * pose
	_model.visible = _placed.size() < MOST and gone < 0.98
	var shown := smoothstep(0.0, 0.12, _remote_time) * (1.0 - smoothstep(0.7, 1.0, _remote_time))
	_remote.visible = shown > 0.0
	_remote.transform = REMOTE.translated(Vector3.DOWN * (1.0 - shown) * 0.4)


func _physics_process(delta: float) -> void:
	if _wanted:
		_place()
	if _swings and _throw_time >= LEAVES:
		_throw()
	if _fuse < 0.0:
		return
	_fuse -= delta
	if _fuse > 0.0 or _placed.is_empty():
		return
	var charge: Charge = _placed.pop_front()
	charge.blow()
	_fuse = -1.0 if _placed.is_empty() else RIPPLE
	count_changed.emit(_placed.size())
