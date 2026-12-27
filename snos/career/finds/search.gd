class_name Search
extends Node
## The hidden things of the place an order is at: puts them into their houses, tells the screen how
## near one is and gives it to whoever comes close. The big ones go up on a crane.

const LOOKS := 0.1
## Metres from the eyes within which it is cold, cool, warmer, hot and very close.
const STEPS: Array[float] = [25.0, 17.0, 11.0, 6.5, 3.2]
## So much farther away before a step is taken back.
const SLACK := 0.4
## Metres from the eyes to the thing itself at which one has it.
const REACH := 2.2
const CRANE_REACH := 3.4
## Metres over a big one that have to be free.
const SKY := 25.0
## Kilograms of a piece that lies on it and does not hold the crane up.
const LIGHT := 120.0
const SOLID := Demolition.GROUND_LAYER | Structure.LAYER | Demolition.BIG_LAYER

var finds: Array[Find] = []

var _site: Worksite
var _player: Player
var _chip: FindChip
var _since := 0.0


func _init(site: Worksite, player: Player, chip: FindChip) -> void:
	_site = site
	_player = player
	_chip = chip
	set_physics_process(false)


## Everything that is seen of a find for the first time in the middle of the work.
static func props(order: Order) -> Array[Node3D]:
	var shown: Array[Node3D] = []
	if order == null or order.side:
		return shown
	for line in Finds.waiting(order.map):
		for prop: Node3D in [Finds.model(line.id), Finds.pieces(line.id)]:
			shown.append(prop)
			Pickup.shine(prop, 0.0)
		if line.get("big", false):
			shown.append(CraneLift.new())
	return shown


## The site is whole and the lots are cleared: what stood there and is gone took its find along.
func begin(order: Order) -> void:
	for find in finds:
		if is_instance_valid(find):
			find.queue_free()
	finds.clear()
	_chip.hush()
	if order.side == "":
		for line in Finds.waiting(order.map):
			_lay(line)
	set_physics_process(not finds.is_empty())


func _lay(line: Dictionary) -> void:
	for house in Order.find(_site, [line.house]):
		if house.lost_mass > 0.0:
			continue
		var find := Find.new(line)
		find.lie(_site, house)
		find.broken.connect(_on_broken.bind(find))
		finds.append(find)


func _physics_process(delta: float) -> void:
	_since += delta
	if _since < LOOKS:
		return
	_since = 0.0
	var eyes := _player.eyes().origin
	var nearest: Find
	var least := INF
	for find in finds:
		var away := find.distance_to(eyes)
		if not find.over and away < least:
			nearest = find
			least = away
	_chip.feel(_warmth(least))
	if nearest and least < (CRANE_REACH if nearest.is_big() else REACH) and _sees(eyes, nearest):
		_give(nearest)


func _warmth(away: float) -> int:
	var warm := 0
	for i in STEPS.size():
		if away < STEPS[i] + (SLACK if _chip.step > i else 0.0):
			warm = i + 1
	return warm


## Nothing solid is between the eyes and its middle or its top.
func _sees(eyes: Vector3, find: Find) -> bool:
	var room := find.room()
	var top := room.get_center() + Vector3.UP * room.size.y * 0.45
	var known: Array[RID] = [find.get_rid()]
	return _meet(eyes, find.middle(), known).is_empty() or _meet(eyes, top, known).is_empty()


func _meet(from: Vector3, to: Vector3, known: Array[RID]) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, SOLID, known)
	return _site.get_world_3d().direct_space_state.intersect_ray(query)


func _give(find: Find) -> void:
	if find.is_big():
		var cover := _over(find)
		if cover:
			_chip.tell("Кран не подцепит: " + cover, LOOKS * 4.0 / Engine.time_scale)
			return
	Finds.take(find.line.id)
	Feel.play(self, &"found")
	Settings.buzz(120, 0.8)
	_chip.tell("%s теперь на базе" % find.line.title, FindChip.NEWS, true)
	find.leave()
	if find.is_big():
		var crane := CraneLift.new()
		_site.add_child(crane)
		crane.lift(find, _site.fx)
	else:
		var pickup := Pickup.new()
		_site.add_child(pickup)
		pickup.take(find)
	finds.erase(find)
	find.queue_free()


## What the ropes of the crane would meet, or nothing. Light rubble slides off by itself.
func _over(find: Find) -> String:
	var room := find.room()
	var she: bool = find.line.get("she", false)
	var corners := 0
	for share: Vector2 in [Vector2.ZERO, Vector2.ONE, -Vector2.ONE, Vector2(1, -1), Vector2(-1, 1)]:
		var side := Vector3(share.x * room.size.x, 0, share.y * room.size.z) * 0.3
		var from := room.get_center() + side
		var known: Array[RID] = [find.get_rid()]
		var cover := _meet(from, from + Vector3.UP * SKY, known)
		while cover and _is_light(cover.rid):
			known.append(cover.rid)
			cover = _meet(from, from + Vector3.UP * SKY, known)
		if cover.is_empty():
			continue
		if share and corners == 0:  # one beam over a corner it gets past
			corners += 1
			continue
		var part := _site.ride(cover)
		if part and (part.structure as Structure).group[part.shard] == 0:
			return "над ней крыша" if she else "над ним крыша"
		return "на ней обломки" if she else "на нём обломки"
	return ""


func _is_light(cover: RID) -> bool:
	return (
		PhysicsServer3D.body_get_collision_layer(cover) == Demolition.BIG_LAYER
		and PhysicsServer3D.body_get_param(cover, PhysicsServer3D.BODY_PARAM_MASS) < LIGHT
	)


func _on_broken(find: Find) -> void:
	var she: bool = find.line.get("she", false)
	var how := "разбита. «Заново» вернёт её" if she else "разбит. «Заново» вернёт его"
	_chip.tell("%s %s" % [find.line.title, how])
	Feel.play(self, &"miss")
	Settings.buzz(80, 0.5)
