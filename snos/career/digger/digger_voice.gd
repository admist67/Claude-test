class_name DiggerVoice
extends Node
## What one hears and sees of the running machine: the diesel, the oil, the tracks, smoke from the
## exhaust and dust behind the shoes.

## End of the exhaust pipe, seen from the ring.
const PIPE := Vector3(0.18, 1.58, 1.18)
const SMOKE := Color(0.13, 0.12, 0.12)
const DUST := Color(0.55, 0.46, 0.35)
## Seconds between two puffs: idle and with all its strength; and between two clouds of dust.
const PUFFS := Vector2(0.34, 0.07)
const CLOUDS := 0.12
## The starter turns for so long before the engine runs by itself.
const STARTS := 1.1
const STEEL := "digger_hit"

var _machine: DrivenDigger
var _engine := _motor("diesel_run")
var _oil := _motor("hydraulic_run")
var _tracks := _motor("tracks_run")
var _runs := false
var _since := 0.0
var _puff := 0.0
var _cloud := 0.0
var _work := 0.0


func _init(machine: DrivenDigger) -> void:
	_machine = machine
	name = "Voice"
	for motor: Motor in [_engine, _oil, _tracks]:
		add_child(motor)
	machine.landed.connect(_on_landed)


static func _motor(key: String) -> Motor:
	var made := Motor.new()
	made.stream = load("%s%s_0.wav" % [SoundPool.FOLDER, key])
	return made


func _process(delta: float) -> void:
	if _machine.manned and not _runs:
		_since = 0.0
		_sounds().play("diesel_start", _machine.global_position + Vector3.UP * 2.0, 1.1)
	_runs = _machine.manned
	_since += delta
	_work = lerpf(_work, _machine.effort() if _runs else 0.0, 1.0 - exp(-7.0 * delta))
	var on := float(_runs and _since > STARTS)
	_engine.run(on * (0.26 + 0.24 * _work), 0.78 + 0.34 * _work, delta)
	_oil.run(on * 0.20 * minf(_machine.arm.effort() * 1.5, 1.0), 0.85 + 0.25 * _work, delta)
	var fast := absf(_machine.speed()) / DrivenDigger.SPEED + absf(_machine.turning()) * 0.4
	_tracks.run(on * 0.34 * minf(fast * 1.4, 1.0), 0.7 + 0.35 * fast, delta)


func _sounds() -> SoundPool:
	return _machine.site().fx.sounds


func _physics_process(delta: float) -> void:
	if not _runs:
		return
	var fx := _machine.site().fx
	_puff -= delta
	if _puff <= 0.0 and _since > 0.5:
		_puff = lerpf(PUFFS.x, PUFFS.y, _work)
		var ring := DiggerArm.frames(_machine.arm.house, _machine.arm.joints)[0]
		var starts := 1.0 if _since < STARTS + 0.5 else _work
		var smoke := Color(SMOKE, lerpf(0.30, 0.85, starts))
		fx.signal_smoke(_machine.global_transform * ring * PIPE, smoke, lerpf(0.4, 1.1, starts))
	_cloud -= delta
	var moves := absf(_machine.speed()) + absf(_machine.turning())
	if _cloud <= 0.0 and moves > 0.6:
		_cloud = CLOUDS
		var side := -DiggerModel.GAUGE if randf() < 0.5 else DiggerModel.GAUGE
		var back := DiggerModel.LONG * (1.0 if _machine.speed() >= 0.0 else -1.0)
		var at := _machine.global_transform * Vector3(side, 0.15, back)
		fx.trail(at, DUST, 0.35 + 0.15 * moves, 0.10 + 0.05 * moves)


func _on_landed(at: Vector3, power: float) -> void:
	_sounds().play(STEEL, at, 0.5 + 0.7 * power, 1.1 - 0.2 * power)
