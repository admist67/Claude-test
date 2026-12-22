class_name Surface
extends Resource
## How one kind of ground holds a tyre and answers it.

@export var title := ""
## Friction at the best slip, and the share left when the tyre slides far past it.
@export_range(0.2, 1.6) var grip := 0.9
@export_range(0.3, 1.0) var slide := 0.8
## Slip where the grip peaks: wheel spin ratio and drift angle in radians. Bigger is softer.
@export_range(0.05, 0.8) var peak_spin := 0.14
@export_range(0.05, 0.6) var peak_angle := 0.16
## Rolling drag as a share of the load, plus a part that grows with speed (per m/s).
@export_range(0.0, 0.3) var rolling := 0.015
@export_range(0.0, 0.01) var rolling_speed := 0.0
## How deep a wheel sinks, metres.
@export_range(0.0, 0.12) var sink := 0.0
## Small bumps: height in metres and length in metres.
@export_range(0.0, 0.06) var bump := 0.01
@export_range(0.5, 6.0) var bump_length := 1.6
@export_range(0.0, 1.0) var dust := 0.5
@export_range(0.0, 1.0) var print_depth := 0.3


## Becomes the blend of two surfaces.
func blend(from: Surface, to: Surface, t: float) -> void:
	grip = lerpf(from.grip, to.grip, t)
	slide = lerpf(from.slide, to.slide, t)
	peak_spin = lerpf(from.peak_spin, to.peak_spin, t)
	peak_angle = lerpf(from.peak_angle, to.peak_angle, t)
	rolling = lerpf(from.rolling, to.rolling, t)
	rolling_speed = lerpf(from.rolling_speed, to.rolling_speed, t)
	sink = lerpf(from.sink, to.sink, t)
	bump = lerpf(from.bump, to.bump, t)
	bump_length = lerpf(from.bump_length, to.bump_length, t)
	dust = lerpf(from.dust, to.dust, t)
	print_depth = lerpf(from.print_depth, to.print_depth, t)
