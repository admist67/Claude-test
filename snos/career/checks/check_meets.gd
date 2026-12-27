class_name CheckMeets
extends Check
## Something of what the order is about has to come down on the target, so many kilograms at once
## if `heavier` says so.

const ROOM := 0.35

var _falling: Array[Structure] = []
var _box: AABB


func _begin() -> void:
	_falling = Order.find(_site, _foreman.order.targets)
	_box = _targets[0].box.grow(ROOM)


func look() -> void:
	var kilograms := 0.0
	for one in _falling:
		for debris in _site.pieces_of(one):
			var frame := debris.now * Transform3D(Basis.IDENTITY, -debris.origin)
			var pieces := debris.structure
			for shard in debris.shards:
				if _box.has_point(frame * pieces.center[shard]):
					kilograms += pieces.graph.mass[shard]
	if kilograms > line.get("heavier", 0.0):
		state = State.MET
	if line.has("heavier"):
		part = clampf(kilograms / line.heavier, 0.0, 1.0)
		count = "%d кг" % roundi(kilograms)


func marks() -> PackedVector3Array:
	return PackedVector3Array([above(_box)]) if state == State.OPEN else PackedVector3Array()
