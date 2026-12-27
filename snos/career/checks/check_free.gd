class_name CheckFree
extends Check
## Nothing heavy of the targets may lie in the marked place when the work is handed over. With `down`
## they may not stand there any more either.

var _place: Lane.Strip


func _begin() -> void:
	_place = Lane.Strip.new(line.get("lane", _foreman.order.lane))
	look()


func look() -> void:
	var heavy := 0.0
	for one in _targets:
		for debris in _site.pieces_of(one):
			heavy += debris.mass * _place.share_of(debris)
	part = clampf(1.0 - heavy / (4.0 * line.heavier), 0.0, 1.0)
	state = State.HOLDS if heavy <= line.heavier else State.OPEN
	count = "свободно" if state == State.HOLDS else "%d кг" % roundi(heavy)
	if line.has("down") and not _targets.all(_is_down):
		part = 0.0
		state = State.OPEN
		count = "ещё стоит"
