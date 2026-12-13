extends Node3D
## Headless check: a car driven straight at the outer and inner walls must stay inside.
var track: Track
var car: Car
var t := 0.0
var phase := 0

func _ready() -> void:
	track = Track.new()
	add_child(track)
	track.build()
	var holder := Node3D.new()
	add_child(holder)
	car = Car.new()
	holder.add_child(car)
	car.setup(track, "hatchback-sports", {"speed": 1.0, "accel": 1.0, "grip": 1.0, "nitro": 1.0}, false, null)
	_aim(-1.0)

func _aim(side: float) -> void:
	var xf := track.xform_at(200.0, 0.0)
	car.place_at(xf)
	car.yaw += side * -1.2   # turn toward that side
	car.vel = Vector3(sin(car.yaw), 0, cos(car.yaw)) * 30.0
	car.frozen = false
	t = 0.0

func _physics_process(dt: float) -> void:
	car.in_gas = 1.0
	car.in_steer = 0.0
	car.in_brake = 0.0
	t += dt
	if int(t * 4) != int((t - dt) * 4):
		print("side ", -1 if phase == 0 else 1, " t=", snappedf(t, 0.25), " lateral=", snappedf(car.lateral, 0.1), " limit=", snappedf(track.half + track.runoff[track.index_at(car.track_d)], 0.1))
	if t > 2.5:
		phase += 1
		if phase == 2:
			get_tree().quit()
		else:
			_aim(1.0)
