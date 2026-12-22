class_name VehicleSound
extends Node3D
## Engine by revs and load, tyres by surface and speed, wind, and knocks from the suspension.

const ENGINE: Dictionary[int, AudioStreamWAV] = {
	1000: preload("res://sound/engine_1000_loop.wav"),
	2400: preload("res://sound/engine_2400_loop.wav"),
	4200: preload("res://sound/engine_4200_loop.wav"),
	6400: preload("res://sound/engine_6400_loop.wav"),
}
const OFF_RPM := 3000.0
const SILENT := 0.002

@export var vehicle: Vehicle
@export_range(0.0, 2.0) var engine_level := 0.55
@export_range(0.0, 2.0) var tyre_level := 0.8
@export_range(0.0, 2.0) var wind_level := 0.6
@export_range(0.0, 2.0) var knock_level := 1.0

var _engine: Dictionary[int, AudioStreamPlayer3D] = {}
var _off: AudioStreamPlayer3D
var _sand: AudioStreamPlayer3D
var _hard: AudioStreamPlayer3D
var _slide: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _soft_knock: AudioStreamPlayer3D
var _hard_knock: AudioStreamPlayer3D
var _crash: AudioStreamPlayer3D
var _load := 0.0
var _rpm := 900.0
var _last := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _knock_rest := 0.0


func _ready() -> void:
	for rpm in ENGINE:
		_engine[rpm] = _loop(ENGINE[rpm])
	_off = _loop(preload("res://sound/engine_off_loop.wav"))
	_sand = _loop(preload("res://sound/roll_sand_loop.wav"))
	_hard = _loop(preload("res://sound/roll_hard_loop.wav"))
	_slide = _loop(preload("res://sound/slide_loop.wav"))
	_wind = _loop(preload("res://sound/wind_loop.wav"))
	_soft_knock = _player(preload("res://sound/thump_soft.wav"))
	_hard_knock = _player(preload("res://sound/thump_hard.wav"))
	_crash = _player(preload("res://sound/crash.wav"))
	vehicle.bumped.connect(_on_bumped)


func _process(delta: float) -> void:
	var ease_in := 1.0 - exp(-delta * 14.0)
	_load = lerpf(_load, vehicle.engine_load, ease_in)
	_rpm = lerpf(_rpm, maxf(vehicle.rpm, 700.0), ease_in)
	_run_engine()
	_run_tyres(ease_in)
	var air := clampf(vehicle.linear_velocity.length() / 32.0, 0.0, 1.0)
	_level(_wind, wind_level * (0.12 + 0.88 * air * air), 0.85 + air * 0.45)
	_knock_rest -= delta


func _physics_process(delta: float) -> void:
	for i in vehicle.wheels.size():
		var w := vehicle.wheels[i]
		var pace := (w.compression - _last[i]) / delta
		_last[i] = w.compression
		if pace > 1.1 and _knock_rest <= 0.0:
			_knock_rest = 0.09
			var is_bottom := w.compression > vehicle.tuning.travel * 0.85
			var player := _hard_knock if is_bottom else _soft_knock
			_strike(player, clampf(pace / 5.0, 0.1, 1.0))


func _run_engine() -> void:
	var points: Array = _engine.keys()
	var pull := lerpf(0.35, 1.0, _load)
	for i in points.size():
		var rpm: float = points[i]
		var share := 1.0
		if i > 0 and _rpm < rpm:
			share = clampf(inverse_lerp(points[i - 1], rpm, _rpm), 0.0, 1.0)
		elif i < points.size() - 1 and _rpm > rpm:
			share = clampf(inverse_lerp(points[i + 1], rpm, _rpm), 0.0, 1.0)
		_level(_engine[points[i]], sqrt(share) * pull * engine_level, _rpm / rpm)
	var coast := (1.0 - _load) * clampf((_rpm - 1300.0) / 2500.0, 0.0, 1.0)
	_level(_off, coast * 0.7 * engine_level, _rpm / OFF_RPM)


func _run_tyres(ease_in: float) -> void:
	var sand := 0.0
	var hard := 0.0
	var slide := 0.0
	for w in vehicle.wheels:
		if not w.touching:
			continue
		var pace := clampf(w.velocity.length() / 24.0, 0.0, 1.0)
		var soft := w.surface.print_depth
		sand += pace * soft * 0.25
		hard += pace * (1.0 - soft) * 0.25
		slide = maxf(
			slide, clampf((w.scrub - 1.5) / 9.0, 0.0, 1.0) * clampf(w.slip - 0.6, 0.0, 1.0)
		)
	var speed := clampf(absf(vehicle.speed) / 28.0, 0.0, 1.0)
	_ease(_sand, sqrt(sand) * tyre_level, 0.75 + speed * 0.55, ease_in)
	_ease(_hard, sqrt(hard) * tyre_level * 0.8, 0.7 + speed * 0.6, ease_in)
	_ease(_slide, slide * tyre_level * 0.7, 0.8 + speed * 0.4, ease_in)


func _on_bumped(strength: float) -> void:
	if not _crash.playing or _crash.get_playback_position() > 0.15:
		_strike(_crash, clampf(strength / 7.0, 0.1, 1.0))


func _strike(player: AudioStreamPlayer3D, strength: float) -> void:
	player.volume_linear = strength * knock_level
	player.pitch_scale = lerpf(1.18, 0.88, strength)
	player.play()


func _ease(player: AudioStreamPlayer3D, level: float, pitch: float, amount: float) -> void:
	_level(player, lerpf(player.volume_linear, level, amount), pitch)


func _level(player: AudioStreamPlayer3D, level: float, pitch: float) -> void:
	player.volume_linear = level
	player.pitch_scale = clampf(pitch, 0.3, 3.0)
	player.stream_paused = level < SILENT


func _loop(stream: AudioStreamWAV) -> AudioStreamPlayer3D:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	var player := _player(stream)
	player.volume_linear = 0.0
	player.play()
	return player


func _player(stream: AudioStream) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.unit_size = 9.0
	player.panning_strength = 0.4
	player.attenuation_filter_cutoff_hz = 20500.0
	player.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(player)
	return player
