class_name BaseScreen
extends Screen
## The yard of the brigade: every thing in it has a sign that says what it is for and leads there;
## so does a touch of the thing itself. Below is what the brigade works for and the next order.

signal asked(what: StringName)

## The two ways to work: to the next order, and to all of them.
const NEXT := Vector2(460, 132)
const NEXT_MOST := 620.0
const ALL := Vector2(230, 132)
## So near to a thing a touch means it.
const TOUCHES := 120.0
## A finger that slides farther than this is no touch.
const SLIDES := 30.0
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
	&"range": "Полигон",
	&"trophies": "Трофеи",
	&"finds": "Находки",
}
const SPOTS: Array[StringName] = [&"tools", &"range", &"trophies", &"finds", &"excavator"]

## Sees the yard as the player does. Until it is there no sign hangs.
var camera: Camera3D
## Thing -> where it is in the yard.
var spots: Dictionary[StringName, Vector3] = {}

var _signs: Dictionary[StringName, BaseSign] = {}
var _purse := Purse.new()
var _next: Button
var _all: Button
var _goal := GoalCard.new()
var _all_line := Look.label("", &"Small")
var _next_title := Look.label("", &"Name")
var _next_line := Look.label("", &"Small")
var _yard := Control.new()
var _touched := Vector2.INF


func _init() -> void:
	super()
	name = "Base"
	cover = 0.0


func _build() -> void:
	add_child(_shade(PRESET_TOP_WIDE, 140.0))
	add_child(_shade(PRESET_BOTTOM_WIDE, 220.0))
	_yard.set_anchors_preset(PRESET_FULL_RECT)
	_yard.gui_input.connect(_on_yard_input)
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
	rows.add_child(_head())
	rows.add_child(spring())
	var line := row(16.0)
	rows.add_child(line)
	_goal.pressed.connect(asked.emit.bind(&"excavator"))
	line.add_child(_goal)
	line.add_child(spring())
	_all = _two_lines(&"orders", "", ALL, Look.label("НАРЯДЫ", &"Name"), _all_line)
	_all.name = "Orders"
	line.add_child(_all)
	_next = _two_lines(&"next", "play", NEXT, _next_title, _next_line)
	_next.name = "Next"
	line.add_child(_next)
	side_by_side(_goal, _all)
	side_by_side(_all, _next)


## What this place is, a walk through it, and the money.
func _head() -> Control:
	var head := header("База", "Двор вашей бригады")
	head.mouse_filter = MOUSE_FILTER_IGNORE
	var help := button("?", asked.emit.bind(&"tour"))
	help.name = "Tour"
	help.custom_minimum_size.x = Look.TOUCH
	head.add_child(help)
	var walk := button("Пройтись", asked.emit.bind(&"walk"), &"", "walk")
	walk.name = "Walk"
	head.add_child(walk)
	side_by_side(help, walk)
	head.add_child(_purse)
	return head


func _keep_off_the_edges() -> void:
	super()
	var free := get_viewport().get_visible_rect().size.x
	free -= 2.0 * (Look.SIDE + Look.side_of(get_viewport())) + GoalCard.SIZE.x + ALL.x + 60.0
	_next.custom_minimum_size.x = clampf(free, NEXT.x, NEXT_MOST)


## A touch of the thing instead of its sign.
func _on_yard_input(event: InputEvent) -> void:
	var touch := event as InputEventMouseButton
	if touch == null or touch.button_index != MOUSE_BUTTON_LEFT:
		return
	if touch.pressed:
		_touched = touch.position
		return
	if _touched.distance_to(touch.position) > SLIDES:
		return
	var best := &""
	var least := TOUCHES
	for what in spots:
		var away := _seen(what).distance_to(touch.position)
		if away < least:
			least = away
			best = what
	if best:
		Feel.play(self, &"tap")
		asked.emit(best)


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
	var can := Career.can_buy(tool)
	var tools := "Купить и улучшить"
	if can:
		tools = "Хватает на %s" % ToolCards.of(tool).buy
	elif Career.can_buy(Advice.wanted_mod()):
		tools = "Хватает на доработку"
		can = true
	_signs[&"tools"].tell(tools, can)
	_signs[&"range"].tell("Испытать до покупки")
	_goal.tell(_is_fresh("seen_parts", Digger.count()))
	_tell_kept(&"trophies", "seen_trophies", Trophies.count(), Trophies.list().size())
	_tell_kept(&"finds", "seen_finds", Finds.count(), Finds.LIST.size())
	var open := Career.orders().filter(
		func(one: Order) -> bool: return Career.is_open(one) and not Career.is_done(one)
	)
	_all_line.text = "Открыто: %d" % open.size() if open else "Все сданы"
	if open.is_empty() and SideJobs.is_open():
		_all_line.text = "Заявок: %d" % SideJobs.BOARD


func _tell_kept(what: StringName, seen: String, count: int, all: int) -> void:
	var fresh := _is_fresh(seen, count)
	var kept := "%d из %d" % [count, all]
	var hint := "с каждого наряда" if what == &"trophies" else "спрятаны в домах"
	_signs[what].tell("Новое! Уже %s" % kept if fresh else "%s, %s" % [kept, hint], fresh)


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
		if hung[i].grow(APART).intersects(last):
			last.position.y = maxf(last.position.y, hung[i].end.y + APART)
	_hang(lowest, last)
	_goal.spot = _seen(&"excavator") - (_goal.global_position - global_position)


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


## A big button with a line below its words; the one with an icon is the one to press.
func _two_lines(
	what: StringName, icon: String, least: Vector2, title: Label, line: Label
) -> Button:
	var made := button("", asked.emit.bind(what), &"Primary" if icon else &"")
	made.custom_minimum_size = least
	var words := column(-4.0)
	words.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	words.offset_left = 106 if icon else 24
	words.offset_right = -18
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52 if icon else 46)
	title.clip_text = true
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for one: Label in [title, line]:
		if icon:
			Look.tint(one, Look.INK)
		words.add_child(one)
	made.add_child(words)
	if icon:
		var mark := TextureRect.new()
		mark.texture = load("res://ui/icons/%s.svg" % icon)
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.modulate = Look.INK
		mark.position = Vector2(34, least.y * 0.5 - 27)
		mark.size = Vector2(54, 54)
		mark.mouse_filter = MOUSE_FILTER_IGNORE
		made.add_child(mark)
	return made


## Bright sky and bright ground stay behind the words.
func _shade(where: LayoutPreset, high: float) -> TextureRect:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(Look.INK, 0.5), Color(Look.INK, 0.0)])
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
