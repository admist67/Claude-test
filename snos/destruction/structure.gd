class_name Structure
extends RefCounted
## One building in the world: its support graph, a still collider per shard, what is cracked.

const GRAVITY := 9.8
const LAYER := 2
## Share of its strength a joint may use in the untouched building.
const BUILT_WITH := 0.5

var index := 0
var blueprint: Blueprint
var graph := SupportGraph.new()
var center: PackedVector3Array
var bond_middle: PackedVector3Array
## Number of the first shard and the first element in the canvas.
var shard_ident := 0
var element_ident := 0
## 0 stands with the building, -1 is gone, otherwise the id of the debris it flies with.
var group := PackedInt32Array()
var element_whole := PackedByteArray()
var shapes: Array[RID] = []
var bodies: Array[RID] = []
var total_mass := 0.0
## Centre of the untouched building's mass.
var middle := Vector3.ZERO
var lost_mass := 0.0
var needs_solve := false
## Overloaded bonds and the moment they give way.
var failing: Dictionary[int, float] = {}
## Push that a blow gave to shards that are about to come loose.
var kicks: Dictionary[int, Vector3] = {}

var _space: RID


func _init(building: String, place: Transform3D, space: RID) -> void:
	blueprint = Blueprint.read(building)
	_space = space
	center = place * blueprint.center
	bond_middle = place * blueprint.bond_middle
	group.resize(blueprint.shard_count)
	element_whole.resize(blueprint.element_count)
	element_whole.fill(1)
	_make_graph()
	_make_bodies(place)


func stand_down(shard: int) -> void:
	graph.standing[shard] = 0
	lost_mass += graph.mass[shard]
	PhysicsServer3D.body_set_space(bodies[shard], RID())


func restore() -> void:
	for shard in blueprint.shard_count:
		if not graph.standing[shard]:
			PhysicsServer3D.body_set_space(bodies[shard], _space)
	graph.restore()
	group.fill(0)
	element_whole.fill(1)
	failing.clear()
	kicks.clear()
	lost_mass = 0.0
	needs_solve = false


func free_bodies() -> void:
	for body in bodies:
		PhysicsServer3D.free_rid(body)
	for shape in shapes:
		PhysicsServer3D.free_rid(shape)


func material_of(shard: int) -> DestructMaterial:
	return Blueprint.materials()[blueprint.material[shard]]


## Joules needed to break this bond when it is sound.
func bond_toughness(bond: int) -> float:
	var weaker := minf(
		material_of(blueprint.bond_a[bond]).toughness, material_of(blueprint.bond_b[bond]).toughness
	)
	return weaker * blueprint.bond_area[bond] * blueprint.bond_joint[bond]


func _make_graph() -> void:
	var count := blueprint.shard_count
	graph.mass.resize(count)
	for shard in count:
		graph.mass[shard] = material_of(shard).density * blueprint.volume[shard]
		total_mass += graph.mass[shard]
		middle += center[shard] * graph.mass[shard]
	middle /= total_mass
	graph.anchored = blueprint.anchored
	graph.center = center
	graph.bond_middle = bond_middle
	graph.bond_a = blueprint.bond_a
	graph.bond_b = blueprint.bond_b
	var bonds := blueprint.bond_a.size()
	var rest_on_b := PackedFloat32Array()
	var rest_on_a := PackedFloat32Array()
	var cost_on_b := PackedInt32Array()
	var cost_on_a := PackedInt32Array()
	for bond in bonds:
		graph.bond_width.append(sqrt(blueprint.bond_area[bond]))
		var a := blueprint.bond_a[bond]
		var b := blueprint.bond_b[bond]
		var down := (center[a] - center[b]).normalized().y  # 1 when a stands right on b
		var m1 := material_of(a)
		var m2 := material_of(b)
		var compression := minf(m1.compression, m2.compression)
		var shear := minf(m1.shear, m2.shear) * blueprint.bond_joint[bond]
		var tension := minf(m1.tension, m2.tension) * blueprint.bond_joint[bond]
		# kPa * m² = kN; the graph works in kilograms.
		var to_kilograms := blueprint.bond_area[bond] * 1000.0 / GRAVITY
		rest_on_b.append(_capacity(down, compression, shear, tension) * to_kilograms)
		rest_on_a.append(_capacity(-down, compression, shear, tension) * to_kilograms)
		# A loosely fitted frame is a poor support even when it stands right below.
		var fit := blueprint.bond_joint[bond]
		var span := center[a].distance_to(center[b]) / (fit * fit)
		cost_on_b.append(_cost(down, span * m2.softness))
		cost_on_a.append(_cost(-down, span * m1.softness))
	graph.setup(rest_on_b, rest_on_a, cost_on_b, cost_on_a)
	graph.reinforce(BUILT_WITH)
	graph.restore()


func _capacity(down: float, compression: float, shear: float, tension: float) -> float:
	return lerpf(shear, compression, down) if down > 0.0 else lerpf(shear, tension, -down)


func _cost(down: float, span: float) -> int:
	return ceili(span * 10.0 * (lerpf(2.6, 1.0, down) if down > 0.0 else lerpf(2.6, 5.0, -down)))


func _make_bodies(place: Transform3D) -> void:
	for shard in blueprint.shard_count:
		var from := blueprint.hull_first[shard]
		var points := blueprint.hull.slice(from, blueprint.hull_first[shard + 1])
		var shape := PhysicsServer3D.convex_polygon_shape_create()
		# Hull points are relative to the shard's centre; only the building's turn is applied.
		PhysicsServer3D.shape_set_data(shape, Transform3D(place.basis, Vector3.ZERO) * points)
		var body := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_add_shape(body, shape)
		PhysicsServer3D.body_set_collision_layer(body, LAYER)
		PhysicsServer3D.body_set_collision_mask(body, 0)
		var at := Transform3D(Basis.IDENTITY, center[shard])
		PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, at)
		PhysicsServer3D.body_set_param(
			body, PhysicsServer3D.BODY_PARAM_FRICTION, material_of(shard).friction
		)
		PhysicsServer3D.body_set_space(body, _space)
		shapes.append(shape)
		bodies.append(body)
