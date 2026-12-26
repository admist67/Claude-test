class_name Purse
extends Label
## The money of the brigade. What has come or gone since it was looked at last runs through.

const TIME := 0.6
const COIN := 0.07

var _shown := -1
var _coined := 0


func _init() -> void:
	theme_type_variation = &"Name"
	size_flags_vertical = SIZE_SHRINK_CENTER


func refresh() -> void:
	var sum := Career.money()
	if _shown < 0 or _shown == sum:
		_show(sum)
		return
	Look.motion(self).tween_method(_run, float(_shown), float(sum), TIME)


func _run(sum: float) -> void:
	_show(roundi(sum))
	var now := Time.get_ticks_msec()
	if now - _coined > COIN * 1000.0:
		_coined = now
		Feel.play(self, &"coin")


func _show(sum: int) -> void:
	_shown = sum
	text = Money.text(sum)
