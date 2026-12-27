class_name Chainshot
extends Projectile
## Two half balls on a chain. They whirl about each other, and whatever wooden stands in the strip
## between them is cut off. Every such thing takes some of their speed, a wall takes all of it.

const SPEED := 44.0
## Metres from the middle to either ball.
const HALF := 0.65
const MASS := 11.0
## One of the balls alone, when they strike a wall.
const BALL := 5.0
const SPIN := 21.0
## The strip leans to one side, radians: a straight cut would look like that of a machine.
const LEANS := 0.16
## The whirl is seen from behind a little from above.
const TIPPED := 0.42
## Metres between two of the lines along which it feels its way: less than a lath is wide.
const STEP := 0.08
## What is this much farther than the nearest thing is met together with it.
const DEEP := 0.2
const MEETINGS := 5
## Joules the chain has for one thing, and what this takes from the flight: at least so many, more
## for each kilogram, never more than the most.
const SHEARS := 7000.0
const TOLL := 820.0
const TOLL_FOR_MASS := 95.0
const MOST_TOLL := 3700.0
const SMASH := 420.0
## Slower than this it only falls.
const SPENT := 15.0
const FAR := 170.0
const LIMP := preload("res://tools_player/cannon/limp_chain.tscn")

var _roll := LEANS
var _angle := 0.0

@onready var _whirl: Node3D = $Whirl


func _ready() -> void:
	_roll = LEANS if randf() < 0.5 else -LEANS


func _face() -> void:
	super()
	global_basis = global_basis * Basis(Vector3.BACK, _roll)


func _physics_process(delta: float) -> void:
	_angle += SPIN * delta
	_whirl.basis = Basis(Vector3.RIGHT, TIPPED) * Basis(Vector3.UP, _angle)
	velocity.y -= gravity * delta
	get_tree().call_group(
		Wires.GROUP, &"mow", global_position, global_position + velocity * delta, HALF
	)
	var left := delta
	for meeting in MEETINGS:
		var way := velocity * left
		var met := _sweep(way)
		if met.is_empty():
			global_position += way
			_face()
			break
		var near: float = met[0].far
		global_position += way.normalized() * near
		left = maxf(left - near / maxf(velocity.length(), 1.0), 0.0)
		for hit in met:
			if hit.far - near < DEEP and not _meet(hit):
				return
	if global_position.length() > FAR:
		queue_free()


## Everything in the strip as far as it goes, each thing once, the nearest and those in the middle
## first.
func _sweep(way: Vector3) -> Array[Dictionary]:
	var known: Dictionary[RID, Dictionary] = {}
	var space := get_world_3d().direct_space_state
	var count := roundi(HALF / STEP)
	for line in range(-count, count + 1):
		var from := global_position + global_basis.x * line * STEP
		var query := PhysicsRayQueryParameters3D.create(from, from + way, MASK, _passed)
		var hit := space.intersect_ray(query)
		# The ground and the like are only met with the middle, a barrel is not.
		if hit.is_empty() or (line != 0 and hit.collider and not hit.collider is Thing):
			continue
		hit.far = from.distance_to(hit.position)
		hit.aside = absi(line)
		if not known.has(hit.rid) or known[hit.rid].far > hit.far + 0.02:
			known[hit.rid] = hit
	var met: Array[Dictionary] = []
	met.assign(known.values())
	met.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return a.far + a.aside * 0.004 < b.far + b.aside * 0.004
	)
	return met


## Returns false when its flight is over.
func _meet(hit: Dictionary) -> bool:
	hit.way = velocity.normalized()
	var material := demolition.material_at(hit)
	if material == null:
		if demolition.dent(hit, SMASH * 4.0):
			return _go_limp(hit.normal * 2.0 + velocity * 0.1)
		demolition.fx.land(
			load("res://materials/destruct/brick.tres"), hit.position, 2600.0, 4.0, 0.08
		)
		return _go_limp(velocity.bounce(hit.normal) * Vector3(0.4, 0.2, 0.4))
	_passed.append(hit.rid)
	if material.chip == &"splinter":
		return _shear(hit, material)
	if material.chip == &"glass" or material.hit_sound == &"slate_hit":
		demolition.strike(hit, hit.way, SMASH, 0.3, 3.0)
		return _pay(TOLL * 0.2)
	return _slam(hit)


func _shear(hit: Dictionary, material: DestructMaterial) -> bool:
	var along := demolition.grain_at(hit)
	var across := along if along and absf(along.dot(hit.way)) < 0.8 else global_basis.y
	var weight := _weight_of(hit)
	demolition.fx.grind(material, hit.position, (hit.normal + Vector3.UP) * 2.4, 10)
	demolition.fx.sounds.play("wood_crack", hit.position, 1.2, 1.15)
	demolition.slice(hit, across, SHEARS * Tuning.value("cannon"))
	_passed.append_array(hit.made)
	if hit.held:
		return _slam(hit)
	return _pay(minf(TOLL + weight * TOLL_FOR_MASS, MOST_TOLL))


func _weight_of(hit: Dictionary) -> float:
	var spot := demolition.ride(hit)
	return (spot.structure as Structure).graph.mass[spot.shard]


## Takes joules from its flight. Returns false once it has too few to go on.
func _pay(joules: float) -> bool:
	var left := velocity.length_squared() - 2.0 * joules / MASS
	if left > SPENT * SPENT:
		velocity = velocity.normalized() * sqrt(left)
		return true
	return _go_limp(velocity * 0.4)


## Too thick for the chain: the balls strike, one beside the other.
func _slam(met: Dictionary) -> bool:
	var ball := global_basis.x * HALF * 0.75
	var way := velocity.normalized()
	var struck: Array[RID] = []
	for side: float in [1.0, -1.0]:
		var from := global_position + ball * side - way * 0.3
		var query := PhysicsRayQueryParameters3D.create(from, from + way * 1.5, MASK, struck)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.collider:
			continue
		struck.append(hit.rid)
		var energy := 0.5 * BALL * velocity.length_squared() * Tuning.value("cannon")
		demolition.pierce(hit, velocity, BALL, energy)
	return _go_limp(velocity.bounce(met.normal) * 0.1)


## The end of its flight: from here on the balls are bodies, and the chain hangs between them.
func _go_limp(speed: Vector3) -> bool:
	set_physics_process(false)
	var arm := (_whirl.global_basis.x * Vector3(1, 0.3, 1)).normalized() * HALF
	var limp: LimpChain = LIMP.instantiate()
	limp.drop(demolition, global_position - velocity.normalized() * 0.15, arm, speed)
	queue_free()
	return false
