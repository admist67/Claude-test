class_name CheckMeets
extends Check
## Something of what the order is about has to come down on the target.

const ROOM := 0.35

var _falling: Array[Structure] = []
var _box: AABB


func _begin() -> void:
	_falling = Order.find(_site, _foreman.order.targets)
	_box = _targets[0].box.grow(ROOM)


func look() -> void:
	for one in _falling:
		for debris in _site.pieces_of(one):
			var frame := debris.now * Transform3D(Basis.IDENTITY, -debris.origin)
			for shard in debris.shards:
				if _box.has_point(frame * debris.structure.center[shard]):
					state = State.MET
					return


func marks() -> PackedVector3Array:
	return PackedVector3Array([above(_box)]) if state == State.OPEN else PackedVector3Array()
