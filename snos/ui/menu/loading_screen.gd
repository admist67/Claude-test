class_name LoadingScreen
extends CanvasLayer
## Lies over everything while a map is loaded and put together, from the touch on the button in the
## menu to the first picture of the game: it hangs at the root and outlives the change of scenes.

const LAYER := 100
## So much of the bar belongs to reading the files, the rest to putting the map together.
const READING := 0.25
const ZOOM := 0.10
const ZOOM_TIME := 40.0
const TIP_TIME := 6.0

## The one on the screen, if any: the game goes on with it.
static var current: LoadingScreen

var _card: MapCard
var _face := Control.new()
var _picture := MapPicture.new()
var _bar := HazardBar.new()
var _percent := Look.label("0%", &"Figure")
var _tip_icon := TextureRect.new()
## Icon and words. Read before everything else, see read_and_go().
var _tips: Array[Array] = []
var _tip := Look.label("", &"Small")
var _tip_left := 0.0
var _next_tip := 0
var _time := 0.0
var _part := 0.0


## Puts it on the screen at once. Without a card it only says that something is loading.
static func over(tree: SceneTree, card: MapCard) -> LoadingScreen:
	if not is_instance_valid(current):
		current = LoadingScreen.new()
		current._card = card
		# Deferred, since a game that is started by itself asks while the root is still busy.
		tree.root.add_child.call_deferred(current)
	return current


func _ready() -> void:
	layer = LAYER
	process_mode = PROCESS_MODE_ALWAYS
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_STOP
	_face.theme = load("res://ui/theme/theme.tres")
	add_child(_face)
	var back := ColorRect.new()
	back.color = Look.INK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.add_child(back)
	_picture.card = _card
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.add_child(_picture)
	_face.add_child(_plate())
	for card in ToolCards.ALL:
		if card.id in Game.tools_along():
			_tips.append([ToolCards.icon(card), card.tip])
	_tips.shuffle()
	# First how to do it, then what else is hidden there.
	if Game.order and Finds.behind(Game.order):
		_tips.push_front([load("res://ui/icons/find.svg"), Finds.behind(Game.order).hint])
	if Game.order and Game.order.advice:
		_tips.push_front([ToolCards.icon(ToolCards.of(Game.order.tool)), Game.order.advice])
	_face.modulate.a = 0.0
	Look.motion(_face).tween_property(_face, "modulate:a", 1.0, Look.FAST)


## `part` of the whole way from 0 to 1. It never goes back.
func show_progress(part: float) -> void:
	_part = maxf(_part, part)


## Reads these scenes and all they need in another thread, one after the other, then goes on to the
## first one. Until then the main thread must not read anything: if both want the same file, the
## one waits for the picture and the other for the file.
func read_and_go(scenes: Array[String]) -> void:
	if not is_node_ready():
		await ready
	for i in 2:
		await get_tree().process_frame
	scenes.append_array(ToolCards.scenes(Game.tools_along()))
	# Held until the new scene has them, or they would have to be read twice.
	var read: Array[Resource] = []
	for i in scenes.size():
		ResourceLoader.load_threaded_request(scenes[i])
		while (
			ResourceLoader.load_threaded_get_status(scenes[i])
			== ResourceLoader.THREAD_LOAD_IN_PROGRESS
		):
			await get_tree().process_frame
		read.append(ResourceLoader.load_threaded_get(scenes[i]))
		show_progress(READING * (i + 1) / scenes.size())
	get_tree().change_scene_to_packed(read[0] as PackedScene)
	for i in 3:
		await get_tree().process_frame


## Fades away and is gone.
func finish() -> void:
	if current == self:
		current = null
	_part = 1.0
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	var motion := Look.motion(_face)
	motion.tween_property(_face, "modulate:a", 0.0, Look.SOFT)
	motion.tween_callback(queue_free)


func _process(delta: float) -> void:
	var real := minf(delta / Engine.time_scale, 0.1)
	_time += real
	_picture.zoom = 1.0 + ZOOM * minf(_time / ZOOM_TIME, 1.0)
	_bar.part = lerpf(_bar.part, _part, 1.0 - exp(-9.0 * real))
	_percent.text = "%d%%" % roundi(_bar.part * 100.0)
	_tip_left -= real
	if _tip_left <= 0.0:
		_show_tip()


func _show_tip() -> void:
	_tip_left = TIP_TIME
	_tip_icon.texture = _tips[_next_tip][0]
	_tip.text = _tips[_next_tip][1]
	_next_tip = (_next_tip + 1) % _tips.size()


func _plate() -> Control:
	var side := Look.SIDE + Look.side_of(get_viewport())
	var band := Panel.new()
	band.add_theme_stylebox_override(
		"panel", Look.plate(Color(Look.INK, 0.9), Color.TRANSPARENT, 0, 0.0)
	)
	band.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_top = -224
	_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	band.add_child(_bar)
	var line := Screen.row(48.0)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = side
	line.offset_right = -side
	line.offset_top = HazardBar.HEIGHT + 18.0
	line.offset_bottom = -26.0
	band.add_child(line)
	line.add_child(_words())
	line.add_child(_tip_plate())
	return band


func _words() -> Control:
	var words := Screen.column(0.0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := _card.title if _card else "Снос"
	words.add_child(Look.label(title.to_upper(), &"Title"))
	var line := Screen.row(20.0)
	_percent.custom_minimum_size.x = 84
	line.add_child(_percent)
	line.add_child(Look.label(_card.loading if _card else "Собираем карту…", &"Body"))
	words.add_child(line)
	return words


func _tip_plate() -> Control:
	var line := Screen.row(20.0)
	line.custom_minimum_size.x = 540
	_tip_icon.custom_minimum_size = Vector2(56, 56)
	_tip_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tip_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tip_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tip_icon.modulate = Look.ORANGE
	line.add_child(_tip_icon)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_tip)
	return line
