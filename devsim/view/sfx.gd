extends Node
## The single sound point (code.md rule 7): Sfx.play("key"). Placeholder sounds are synthesized at
## start (no CC0 audio packs are reachable from the build container); replace with real ones later.

const RATE := 22050
const VOICES := 10

var log_names: Array[String] = []  # what played, for CAPTURE metrics
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_streams["key"] = _wav(_click(0.018, 2600.0))
	_streams["deal"] = _wav(_click(0.035, 900.0, 0.5))
	_streams["card"] = _wav(_whoosh(0.12))
	_streams["tick"] = _wav(_tone([880.0], 0.07, 0.0, 0.5))
	_streams["focus"] = _wav(_tone([620.0], 0.05, 0.0, 0.45))
	_streams["done"] = _wav(_tone([1047.0, 1319.0, 1568.0], 0.45, 0.06, 0.5))
	_streams["clean"] = _wav(_tone([784.0, 1175.0], 0.22, 0.08, 0.5))
	_streams["fix"] = _wav(_tone([1568.0, 2093.0, 2637.0], 0.2, 0.045, 0.35))
	_streams["build"] = _wav(_tone([523.0, 659.0, 784.0, 1047.0], 0.3, 0.05, 0.45))
	_streams["coin"] = _wav(_tone([1319.0, 1760.0], 0.18, 0.06, 0.45))
	_streams["ping"] = _wav(_tone([988.0, 1319.0], 0.3, 0.09, 0.5))
	_streams["star"] = _wav(_tone([1175.0], 0.4, 0.0, 0.5))
	_streams["risk"] = _wav(_bend(240.0, 150.0, 0.18, false))
	_streams["junk"] = _wav(_bend(330.0, 160.0, 0.2, true))
	_streams["bug"] = _wav(_buzz(0.24))
	_streams["crash"] = _wav(_bend(140.0, 60.0, 0.32, true))


func play(sound: String, pitch := 1.0, volume_db := 0.0) -> void:
	if not _streams.has(sound):
		return
	log_names.append(sound)
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = _streams[sound]
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()


# ------------------------------------------------------------------ synthesis
func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w


func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


## A keyboard click: decaying noise through a one-pole filter plus a short ping.
func _click(len_s: float, ping_hz: float, vol := 0.8) -> PackedFloat32Array:
	var b := _buf(len_s)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(ping_hz)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var env := exp(-t / (len_s * 0.25))
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.55
		b[i] = (lp * 0.8 + sin(TAU * ping_hz * t) * 0.35) * env * vol
	return b


func _whoosh(len_s: float) -> PackedFloat32Array:
	var b := _buf(len_s)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var lp := 0.0
	for i in b.size():
		var k := float(i) / b.size()
		lp += (rng.randf_range(-1.0, 1.0) - lp) * lerpf(0.05, 0.35, k)
		b[i] = lp * sin(PI * k) * 0.9
	return b


## Notes in sequence (`step` apart), sine with a soft second harmonic, each decaying.
func _tone(freqs: Array, len_s: float, step: float, vol: float) -> PackedFloat32Array:
	var b := _buf(len_s + step * freqs.size())
	for n in freqs.size():
		var f: float = freqs[n]
		var start := int(step * n * RATE)
		for i in range(start, b.size()):
			var t := float(i - start) / RATE
			var env := minf(1.0, t * 400.0) * exp(-t / (len_s * 0.35))
			b[i] += (sin(TAU * f * t) + sin(TAU * f * 2.0 * t) * 0.2) * env * vol
	return b


func _bend(f0: float, f1: float, len_s: float, square: bool) -> PackedFloat32Array:
	var b := _buf(len_s)
	var ph := 0.0
	for i in b.size():
		var k := float(i) / b.size()
		ph += TAU * lerpf(f0, f1, k) / RATE
		var s := sin(ph)
		if square:
			s = signf(s) * 0.5
		b[i] = s * minf(1.0, k * 40.0) * (1.0 - k) * 0.6
	return b


func _buzz(len_s: float) -> PackedFloat32Array:
	var b := _buf(len_s)
	for i in b.size():
		var t := float(i) / RATE
		var k := float(i) / b.size()
		var s := signf(sin(TAU * 118.0 * t)) * (0.6 + 0.4 * sin(TAU * 28.0 * t))
		b[i] = s * minf(1.0, k * 30.0) * (1.0 - k) * 0.35
	return b
