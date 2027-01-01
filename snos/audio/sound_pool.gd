class_name SoundPool
extends Node3D
## Plays variants of a sound at a place. Quiet repeats within a few hundredths are dropped.

const FOLDER := "res://audio/"
const VARIANTS := {
	"cannon_shot": 2,
	"rocket_shot": 2,
	"grape_shot": 2,
	"chain_shot": 2,
	"chain_drop": 2,
	"reload": 2,
	"brick_hit": 3,
	"brick_fall": 3,
	"wood_hit": 3,
	"wood_crack": 3,
	"concrete_hit": 3,
	"concrete_fall": 3,
	"glass_break": 3,
	"metal_hit": 3,
	"slate_hit": 3,
	"wood_creak": 3,
	"stone_creak": 3,
	"metal_creak": 2,
	"rumble": 2,
	"explosion": 2,
	"swing": 2,
	"step": 4,
	"beep": 1,
	"place": 1,
	"hook_shot": 1,
	"hook_bite": 2,
	"rope_tight": 2,
	"pin": 1,
	"hiss": 1,
	"whistle": 1,
	"disc_shot": 2,
	"disc_cut": 3,
	"disc_bounce": 3,
	"disc_stick": 2,
	"barrel_set": 2,
	"strike": 1,
	"fizz": 3,
	"strain_grip": 2,
	"heavy_hit": 2,
	"chop": 3,
	"split": 3,
	"burst": 2,
	"valve": 1,
	"splat": 2,
	"jet": 1,
	"rocket_small": 2,
	"plane": 1,
	"iron_fall": 1,
	"iron_land": 1,
	"barrel_roll": 3,
	"gravel": 2,
	"crane_run": 1,
	"smash_clay": 2,
	"smash_metal": 2,
	"smash_strings": 1,
	"diesel_start": 1,
	"digger_hit": 3,
}
const VOICES := 24
const GAP := 0.05

var _streams: Dictionary[String, Array] = {}
var _voices: Array[AudioStreamPlayer3D] = []
var _last: Dictionary[String, float] = {}
var _loudness: Array[float] = []
var _bus := AudioServer.get_bus_index(&"Effects")


func _ready() -> void:
	for key: String in VARIANTS:
		var variants := []
		for i in VARIANTS[key]:
			variants.append(load("%s%s_%d.wav" % [FOLDER, key, i]))
		_streams[key] = variants
	for i in VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = 9.0
		voice.max_db = 4.0
		voice.bus = &"Effects"
		voice.attenuation_filter_cutoff_hz = 9000.0
		voice.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(voice)
		_voices.append(voice)
		_loudness.append(0.0)


func play(key: String, at: Vector3, loudness := 1.0, pitch := 1.0) -> void:
	if AudioServer.is_bus_mute(_bus):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if loudness < 0.03 or now - _last.get(key, -1.0) < GAP and loudness < 0.9:
		return
	var chosen := -1
	for i in VOICES:
		if not _voices[i].playing:
			chosen = i
			break
		if _loudness[i] < loudness and (chosen < 0 or _loudness[i] < _loudness[chosen]):
			chosen = i
	if chosen < 0:
		return
	_last[key] = now
	_loudness[chosen] = loudness
	var voice := _voices[chosen]
	voice.stream = _streams[key].pick_random()
	voice.position = at
	voice.volume_db = linear_to_db(minf(loudness, 2.0))
	voice.pitch_scale = maxf(
		pitch * randf_range(0.92, 1.08) * lerpf(0.45, 1.0, Engine.time_scale), 0.1
	)
	voice.play()
