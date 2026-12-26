class_name GravelKeg
extends Keg
## A barrel full of crushed stone: its blast is a little weaker, but the stones fly far.


func _burst() -> void:
	var at := global_transform * Vector3(0, LID * 0.6, 0)
	super()
	var stones := Gravel.new()
	stones.fly(_site, at)
