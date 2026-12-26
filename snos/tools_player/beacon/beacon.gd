extends PlayerTool
## Smoke beacon: thrown where the bomb should fall, or a row of them, or five tons of iron.

const PAUSE := 1.1
const SPEED := 13.0
const LIFT := 2.6
const HOLD := Vector3(0.18, -0.16, -0.46)
const TURN := Vector3(0.0, 0.15, -0.1)
## Seconds into the swing when it leaves the hand.
const LEAVES := 0.13
const FLARES: Dictionary[StringName, PackedScene] = {
	&"": preload("res://tools_player/beacon/flare.tscn"),
	&"row": preload("res://tools_player/beacon/flare_row.tscn"),
	&"iron": preload("res://tools_player/beacon/flare_iron.tscn"),
}

var _time := 9.0
var _thrown := true

@onready var _model: Node3D = $Model
@onready var _ring: Node3D = $Model/ring


func _ready() -> void:
	SurfaceLibrary.dress(_model, true)


func fit(modification: StringName) -> void:
	super(modification)
	_thrown = true


func press() -> void:
	if _time < PAUSE:
		return
	_time = 0.0
	_thrown = false
	demolition.fx.sounds.play("pin", player.eyes().origin - player.eyes().basis.z, 0.8)


func waiting() -> float:
	return clampf(1.0 - _time / PAUSE, 0.0, 1.0)


func clear() -> void:
	get_tree().call_group(Iron.LYING, &"queue_free")


func _physics_process(_delta: float) -> void:
	if _thrown or _time < LEAVES:
		return
	_thrown = true
	struck.emit()
	var eyes := player.eyes()
	var way := -eyes.basis.z
	var from := eyes * Vector3(0.12, -0.02, -0.55)
	if player.aim(0.9):
		from = eyes.origin + way * 0.15
	var flare: Flare = FLARES[mod].instantiate()
	flare.throw(demolition, from, way * SPEED + Vector3.UP * LIFT + player.velocity * 0.5)
	demolition.fx.sounds.play("swing", from, 0.6, 1.3)
	player.kick(0.12)
	Settings.buzz(20, 0.4)


func _process(delta: float) -> void:
	_time += delta
	# Back, then a throw past the camera; the next one comes up from below.
	var swing := sin(clampf(_time / 0.26, 0.0, 1.0) * PI)
	var gone := smoothstep(LEAVES, 0.3, _time) * (1.0 - smoothstep(PAUSE * 0.6, PAUSE, _time))
	var pose := Transform3D(
		Basis.from_euler(TURN + Vector3(0.7 * swing - 1.1 * gone, 0, 0)),
		HOLD + Vector3(-0.05, 0.16, -0.22) * swing + Vector3(0, -0.6, 0.1) * gone
	)
	_ring.visible = _time > PAUSE * 0.6 and mod.is_empty()
	_model.visible = gone < 0.98
	_model.transform = _sway(delta) * pose
