class_name BaseScreen
extends Screen
## The yard of the brigade: every thing in it has a sign that says how it stands and leads there.
## The big button goes straight to the next order.

signal asked(what: StringName)

const NEXT := Vector2(620, 132)
const WALK := Vector2(330, 104)
## A sign hangs so high over its thing, and signs keep so far from each other.
const OVER := 74.0
const APART := 12.0
## Less than this below the uppermost row a sign belongs to that row.
const ROW := 48.0
## So often two that overlap push each other aside.
const PUSHES := 24
## The things of the yard as BaseView calls them, and their signs.
const SIGNS := {
	&"tools": "Инструменты",
	&"excavator": "Экскаватор",
	&"trophies": "Трофеи",
	&"finds": "Находки",
	&"orders": "Наряды",
	&"range": "Полигон",
}

## Sees the yard as the player does. Until it is there no sign hangs.
var camera: Camera3D
## Thing -> where it is in the yard.
var spots: Dictionary[StringName, Vector3] = {}

var _signs: Dictionary[StringName, BaseSign] = {}
var _purse := Purse.new()
var _next: Button
var _walk: Button
var _next_title := Look.label("", &"Name")
var _next_line := Look.label("", &"Small")
var _yard := Control.new()


func _init() -> void:
	super()
	name = "Base"
	cover = 0.0


func _build() -> void:
	add_child(_shade(PRESET_TOP_WIDE, 200.0))
	add_child(_shade(PRESET_BOTTOM_WIDE, 260.0))
	_yard.set_anchors_preset(PRESET_FULL_RECT)
	_yard.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_yard)
	move_child(page, -1)
	for what: StringName in SIGNS:
		var made := BaseSign.new(SIGNS[what])
		made.name = String(what).to_pascal_case()
		made.pressed.connect(asked.emit.bind(what))
		_signs[what] = made
		_yard.add_child(made)
	var rows := column(0.0)
	page.add_child(rows)
	var head := header("База", "Бригада")
	head.add_child(_purse)
	rows.add_child(head)
	rows.add_child(spring())
	var line := row(16.0)
	line.alignment = BoxContainer.ALIGNMENT_END
	rows.add_child(line)
	_walk = button("Пройтись", asked.emit.bind(&"walk"), &"", "walk")
	_walk.name = "Walk"
	_walk.custom_minimum_size = WALK
	_walk.size_flags_vertical = SIZE_SHRINK_END
	line.add_child(_walk)
	line.add_child(spring())
	_next = _way_on()
	line.add_child(_next)
	side_by_side(_walk, _next)


func first() -> Control:
	return _next


func refresh() -> void:
	_purse.refresh()
	var order := Career.next()
	if order:
		_next_title.text = "СЛЕДУЮЩИЙ НАРЯД"
		_next_line.text = "%s, %s" % [order.title, Money.text(order.pay)]
		if order.each:
			_next_line.text = "%s, по %s" % [order.title, Money.text(order.each)]
	else:
		_next_title.text = "ПОДРАБОТКА"
		_next_line.text = "Три свежие заявки из соседних сёл"
	var tool := Advice.wanted()
	var mod := Advice.wanted_mod()
	var tools := "%d из %d" % [Career.tools().size(), ToolCards.ALL.size()]
	var can := Career.can_buy(tool) or Career.can_buy(mod)
	if Career.can_buy(tool):
		tools = "Хватает на %s" % ToolCards.of(tool).buy
	elif Career.can_buy(mod):
		tools = "Хватает на доработку"
	_signs[&"tools"].tell(tools, can)
	var parts := "Починено частей: %d из %d" % [Digger.count(), Digger.PARTS.size()]
	var fresh := _is_fresh("seen_parts", Digger.count())
	_signs[&"excavator"].tell("Новая часть на месте" if fresh else parts, fresh)
	_signs[&"excavator"].pips = Vector2i(Digger.count(), Digger.PARTS.size())
	_tell_kept(&"trophies", "seen_trophies", Trophies.count(), Trophies.list().size())
	_tell_kept(&"finds", "seen_finds", Finds.count(), Finds.LIST.size())
	var open := Career.orders().filter(
		func(one: Order) -> bool: return Career.is_open(one) and not Career.is_done(one)
	)
	var said := "Открыто: %d" % open.size() if open else "Все сданы"
	if SideJobs.is_open():
		said += ", заявок: %d" % SideJobs.BOARD
	_signs[&"orders"].tell(said)
	_signs[&"range"].tell("Стены на пробу")


func _tell_kept(what: StringName, seen: String, count: int, all: int) -> void:
	var fresh := _is_fresh(seen, count)
	var kept := "%d из %d" % [count, all]
	_signs[what].tell("Есть новое, " + kept if fresh else kept, fresh)


## More has come home than there was when the player last had a look at it.
func _is_fresh(key: String, count: int) -> bool:
	if Settings.value(key) > count:  # the brigade has begun anew
		Settings.change(key, count)
	return Settings.value(key) < count


func _process(_delta: float) -> void:
	if visible:
		_hang_signs()


## Every sign over its thing, on the screen and clear of the others and of the buttons. They hang
## side by side, only the one with the lowest thing has a row for itself under them.
func _hang_signs() -> void:
	_yard.visible = camera != null and not spots.is_empty()
	if not _yard.visible:
		return
	var edge := Look.SIDE + Look.side_of(get_viewport())
	var room := Rect2(edge, 140.0, size.x - 2.0 * edge, size.y - 140.0 - 200.0)
	var order := _signs.keys()
	order.sort_custom(func(a: StringName, b: StringName) -> bool: return _seen(a).y < _seen(b).y)
	var lowest: StringName = order.pop_back()
	order.sort_custom(func(a: StringName, b: StringName) -> bool: return _seen(a).x < _seen(b).x)
	var hung: Array[Rect2] = []
	for what: StringName in order:
		hung.append(_over(what, room))
	_push_apart(hung, room)
	var last := _over(lowest, room)
	for i in order.size():
		_hang(order[i], hung[i])
		last.position.y = maxf(last.position.y, hung[i].end.y + APART)
	_hang(lowest, last)


## Boxes from left to right: each stays as near to its place as the others let it.
static func _push_apart(boxes: Array[Rect2], room: Rect2) -> void:
	for turn in PUSHES:
		for i in range(1, boxes.size()):
			var over := boxes[i - 1].end.x + APART - boxes[i].position.x
			if over > 0.0:
				boxes[i - 1].position.x -= over * 0.5
				boxes[i].position.x += over * 0.5
		boxes[0].position.x = maxf(boxes[0].position.x, room.position.x)
		boxes[-1].position.x = minf(boxes[-1].position.x, room.end.x - boxes[-1].size.x)


## Where a sign would hang if it were the only one.
func _over(what: StringName, room: Rect2) -> Rect2:
	var sign := _signs[what]
	var box := Rect2(_seen(what) - Vector2(sign.size.x * 0.5, sign.size.y + OVER), sign.size)
	box.position.y = room.position.y + maxf(box.position.y - room.position.y - ROW, 0.0)
	box.position = box.position.clamp(room.position, room.end - box.size)
	return box


func _hang(what: StringName, box: Rect2) -> void:
	_signs[what].position = box.position.round()
	_signs[what].spot = _seen(what).round()


func _seen(what: StringName) -> Vector2:
	return camera.unproject_position(spots[what])


func _way_on() -> Button:
	var made := button("", asked.emit.bind(&"next"), &"Primary")
	made.name = "Next"
	made.custom_minimum_size = NEXT
	var words := column(-4.0)
	words.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	words.offset_left = 118
	words.offset_right = -24
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	_next_title.add_theme_font_size_override("font_size", 56)
	_next_title.clip_text = true
	_next_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for one: Label in [_next_title, _next_line]:
		Look.tint(one, Look.INK)
		words.add_child(one)
	made.add_child(words)
	var icon := TextureRect.new()
	icon.texture = load("res://ui/icons/play.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.modulate = Look.INK
	icon.position = Vector2(38, NEXT.y * 0.5 - 27)
	icon.size = Vector2(54, 54)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	made.add_child(icon)
	return made


## Bright sky and bright ground stay behind the words.
func _shade(where: LayoutPreset, high: float) -> TextureRect:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(Look.INK, 0.72), Color(Look.INK, 0.0)])
	var down := GradientTexture2D.new()
	down.gradient = fade
	down.width = 4
	down.height = 64
	down.fill_to = Vector2(0, 1)
	var made := TextureRect.new()
	made.texture = down
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.mouse_filter = MOUSE_FILTER_IGNORE
	made.set_anchors_preset(where)
	made.offset_left = -BEYOND
	made.offset_right = BEYOND
	if where == PRESET_TOP_WIDE:
		made.offset_bottom = high
	else:
		made.offset_top = -high
		made.flip_v = true
	return made
