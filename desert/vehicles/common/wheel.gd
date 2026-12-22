class_name Wheel
extends RefCounted
## State of one wheel. The vehicle's physics writes it; the view, dust and sound read it.

var rest := Vector3.ZERO
var radius := 0.4
var width := 0.25
var front := false
var side := 1.0

## Set up from the tuning.
var static_load := 2000.0
var spring := 20000.0
var damping_bump := 1000.0
var damping_rebound := 2000.0
var sag := 0.1

var compression := 0.0
var steer := 0.0
var spin := 0.0
var angle := 0.0

var touching := false
var on_rock := false
var point := Vector3.ZERO
var normal := Vector3.UP
var velocity := Vector3.ZERO
var load := 0.0
## 1 is the best slip, above it the tyre slides.
var slip := 0.0
## Metres per second the rubber moves over the ground.
var scrub := 0.0
var force := Vector3.ZERO
var surface := Surface.new()


## Hub in the body's space: `rest` is where it stands with the vehicle parked.
func hub() -> Vector3:
	return rest + Vector3(0.0, compression - sag, 0.0)
