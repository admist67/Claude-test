class_name CheckScrap
extends Check
## So many tonnes of whatever have to come down.


func _begin() -> void:
	_tell()


func look() -> void:
	_tell()
	if part >= 1.0:
		state = State.MET


func _tell() -> void:
	var tonnes := _foreman.tonnes()
	part = clampf(tonnes / line.tonnes, 0.0, 1.0)
	count = "%d т" % floori(tonnes)
