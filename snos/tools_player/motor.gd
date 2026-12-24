class_name Motor
extends AudioStreamPlayer
## The running engine of a tool: one looped sound whose loudness and pitch follow the work.

var _loudness := 0.0
var _pitch := 1.0


func _ready() -> void:
	bus = &"Effects"


## Call every frame with what it should sound like now.
func run(loudness: float, pitch: float, delta: float) -> void:
	_loudness = lerpf(_loudness, loudness, 1.0 - exp(-14.0 * delta))
	_pitch = lerpf(_pitch, pitch, 1.0 - exp(-9.0 * delta))
	if _loudness < 0.01:
		if playing:
			stop()
		return
	volume_db = linear_to_db(_loudness)
	pitch_scale = maxf(_pitch * lerpf(0.45, 1.0, Engine.time_scale), 0.1)
	if not playing:
		play(randf() * stream.get_length())
