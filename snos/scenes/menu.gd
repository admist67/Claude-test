class_name Menu
extends Node
## Main menu: the evening village behind, pages in front; behind the pages of the brigade its yard.
## Chooses the map and the tools and hands over to the game through the loading screen.

const GAME := "res://scenes/game.tscn"
## What stands behind the pages, as a scene and as its picture.
const VILLAGE: Array[String] = ["res://ui/menu/backdrop.tscn", "res://ui/cards/backdrop.webp"]
const YARD: Array[String] = ["res://ui/base/base_view.tscn", "res://ui/cards/base.webp"]
## Pictures that the living scene draws behind the still one before it takes over.
const WARM_UP := 6
const PARALLAX := 1.1
## Seconds in which one sees the yard before somebody begins to explain it.
const A_LOOK := 0.7

## A page to begin with instead of the first one: &"base".
static var opens := &""

## A Backdrop or a BaseView.
var _view: Node3D
## The page of the base that was opened last.
var _base: BaseScreen
var _shows := VILLAGE
## The scene has taken over from the still picture; that one comes back while pages cover both.
var _alive := false
var _leaving := false

@onready var pages: ScreenStack = $Front/Pages
@onready var _still: TextureRect = $Front/Still
@onready var _blink: ColorRect = $Front/Blink
@onready var _wind: AudioStreamPlayer = $Wind


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	pages.keeps_last = true
	pages.emptied.connect(_ask_to_leave)
	pages.covered.connect(_on_covered)
	var main := MainScreen.new()
	main.name = "Main"
	main.asked.connect(_on_asked)
	pages.push(main)
	_blink.color = Look.INK
	Look.motion(_blink).tween_property(_blink, "color:a", 0.0, 0.35)
	_wind.volume_linear = 0.0
	_wind.play()
	Look.motion(_wind).tween_property(_wind, "volume_linear", 1.0, 2.5)
	Game.order = null
	if opens == &"base":
		_open_base()
	opens = &""
	_pay_what_was_left()
	_raise()


## The phone has closed the game before finished work was handed in.
func _pay_what_was_left() -> void:
	var finished := Career.take_kept()
	if finished == null:
		return
	if pages.top() is not BaseScreen:
		_open_base()
	var bill := BillScreen.new(finished, &"back")
	bill.asked.connect(
		func(what: StringName) -> void:
			if what == &"restart":
				start_order(finished.order)
			else:
				pages.close(bill)
	)
	_open(bill)


## The still picture is there with the first frame; the scene it was taken from follows.
func _raise() -> void:
	_still.texture = load(_shows[1])
	_still.visible = true
	_still.modulate.a = 1.0
	for i in 3:
		await get_tree().process_frame
	if _leaving or _view:
		return
	var view: Node3D = (load(_shows[0]) as PackedScene).instantiate()
	_view = view
	if view is Backdrop:
		(view as Backdrop).cutting.connect(_on_cutting)
	add_child(view)
	_tie_signs()  # already now: everything on the base is behind them
	await Signal(view, &"ready_to_show")
	for i in WARM_UP:
		await get_tree().process_frame
	if _leaving or not is_instance_valid(view) or _view != view:
		return
	_alive = true
	print("menu: alive")
	view.set(&"shown", pages.top().cover < 0.8)
	var motion := Look.motion(view)
	motion.tween_property(_still, "modulate:a", 0.0, 0.8)
	motion.tween_callback(func() -> void: _still.visible = _leaving or not view.get(&"shown"))
	motion.tween_property(_still, "modulate:a", 1.0, 0.0)
	if view is BaseView:
		_show_news()


## Who is here for the first time is shown round; a new part of the excavator is shown, too. It
## waits for the page of the base: a bill may still lie on it.
func _show_news() -> void:
	var view := _view
	await get_tree().create_timer(A_LOOK).timeout
	while _view == view and not _leaving and pages.top() != _base:
		await get_tree().create_timer(A_LOOK).timeout
	if _view != view or _leaving:
		return
	if not Settings.value("seen_yard"):
		_show_round(YardTour.welcome())
	elif Settings.value("seen_parts") < Digger.count():
		_show_round(YardTour.news(Digger.newest()))


func _show_round(tour: YardTour) -> void:
	Settings.change("seen_yard", true)
	Settings.change("seen_parts", Digger.count())
	tour.asked.connect(_on_asked)
	_look_at_thing(tour, tour.view())


## Another place behind the pages.
func _change_view(to: Array[String]) -> void:
	if _leaving or _shows == to:
		return
	_shows = to
	if not is_node_ready():
		return
	_alive = false
	if _view:
		_view.queue_free()
		_view = null
	_blink.color.a = 1.0
	Look.motion(_blink).tween_property(_blink, "color:a", 0.0, 0.3)
	_raise()


## The signs in the yard hang where its things are.
func _tie_signs() -> void:
	if not is_instance_valid(_base) or _view is not BaseView:
		return
	var yard := _view as BaseView
	for what in BaseScreen.SPOTS:
		_base.spots[what] = yard.spot(what)
	_base.camera = yard.camera()


func _on_covered(entirely: bool) -> void:
	if _alive:
		_view.set(&"shown", not entirely)
		_still.visible = entirely


func _on_cutting(seconds: float) -> void:
	var motion := Look.motion(_blink)
	motion.tween_property(_blink, "color:a", 1.0, seconds * 0.9)
	motion.tween_interval(0.12)
	motion.tween_property(_blink, "color:a", 0.0, seconds * 1.6)


func _on_asked(what: StringName) -> void:
	match what:
		&"play":
			var maps := MapsScreen.new()
			maps.name = "Maps"
			maps.asked.connect(_on_asked)
			_open(maps)
		&"start":
			start((pages.top() as MapsScreen).chosen())
		&"brigade" when Advice.is_new():
			start_order(Career.next())
		&"brigade":
			_open_base()
		&"next" when Career.next():
			var next := Career.next()
			if next.must and not Career.owns(next.tool):  # told there, with the way to buy it
				_open_brigade()
			else:
				start_order(next)
		&"next":
			_open_brigade(true)
		&"orders":
			_open_brigade()
		&"order":
			start_order((pages.top() as BrigadeScreen).chosen())
		&"shop":
			_open_shop((pages.top() as BrigadeScreen).chosen())
		&"mods":
			var mods := ModsScreen.new((pages.top() as ShopScreen).told())
			mods.can_try = true
			mods.asked.connect(_on_asked)
			_open(mods)
		&"try" when pages.top() is ModsScreen:
			walk(true, (pages.top() as ModsScreen).touched())
		&"try":
			walk(true, (pages.top() as ShopScreen).told())
		&"walk", &"range":
			walk(what == &"range")
		&"ride":
			Game.takes_ride = true
			walk(true)
		&"tour":
			_show_round(YardTour.welcome())
		&"excavator":
			_look_at(YardScreen.excavator())
		&"trophies":
			_look_at(YardScreen.trophies())
		&"finds":
			_look_at(YardScreen.finds())
		&"tools" when pages.top() is BaseScreen:
			_open_shop(null)
		&"tools":
			var tools := ToolsScreen.new()
			tools.name = "Tools"
			_open(tools)
		&"settings":
			var settings := SettingsScreen.new()
			settings.forget_asked.connect(_ask_to_forget)
			settings.name = "Settings"
			_open(settings)
		&"exit":
			_ask_to_leave()


func _open_base() -> void:
	var base := BaseScreen.new()
	base.asked.connect(_on_asked)
	base.tree_exiting.connect(
		func() -> void:  # it fades out, and another one may have been opened meanwhile
			if _base == base and is_inside_tree() and not is_queued_for_deletion():
				_change_view(VILLAGE)
	)
	_base = base
	pages.push(base)
	_change_view(YARD)
	_tie_signs()


func _open_brigade(beside := false) -> void:
	var brigade := BrigadeScreen.new(beside)
	brigade.asked.connect(_on_asked)
	_open(brigade)


func _open_shop(order: Order) -> void:
	var shop := ShopScreen.for_order(order)
	shop.can_try = true
	shop.asked.connect(_on_asked)
	_open(shop)


func _look_at(page: YardScreen) -> void:
	page.asked.connect(_on_asked)
	_look_at_thing(page, page.what)


## The view goes up to the thing, and back when the page about it closes: a YardScreen or YardTour.
func _look_at_thing(page: Screen, thing: StringName) -> void:
	pages.push(page)
	if _view is BaseView:
		(_view as BaseView).look_to(thing)
		page.connect(&"turned", (_view as BaseView).look_to)
	page.tree_exiting.connect(
		func() -> void:
			if pages.top() is YardScreen or pages.top() is YardTour or _view is not BaseView:
				return
			if not _view.is_queued_for_deletion():
				(_view as BaseView).look_to(&"")
	)


func _ask_to_forget() -> void:
	var ask := AskScreen.new(
		"Деньги, инструменты и наряды пропадут", "Оставить", "Начать заново", true
	)
	ask.name = "Ask"
	ask.agreed.connect(
		func() -> void:
			Career.forget()
			pages.back()
	)
	pages.push(ask)


func _open(page: Screen) -> void:
	pages.push(page)
	if _view is Backdrop:
		(_view as Backdrop).lean(PARALLAX)


func _ask_to_leave() -> void:
	if _leaving:
		return
	var ask := AskScreen.new("Уходим с площадки?", "Остаться", "Выйти")
	ask.name = "Ask"
	ask.agreed.connect(get_tree().quit)
	pages.push(ask)


## Any map with any tools.
func start(card: MapCard) -> void:
	if _leaving or card == null:
		return
	if card.id != Atlas.BASE:
		Settings.change("last_map", String(card.id))
	Game.chosen = card
	Game.order = null
	_go(card)


## An order of the brigade with what it owns.
func start_order(order: Order) -> void:
	if _leaving or order == null or not Career.is_open(order):
		return
	Game.order = order
	_go(order.card())


## Into the yard of the brigade, to look around or to try something at its walls.
func walk(to_range: bool, what := &"") -> void:
	if _leaving:
		return
	Game.chosen = Atlas.base()
	Game.order = null
	Game.at_range = to_range
	Game.to_try = what
	_go(Game.chosen)


## The loading screen comes at once, everything else goes on behind it.
func _go(card: MapCard) -> void:
	_leaving = true
	Feel.play(self, &"go")
	Settings.buzz(45, 0.7)
	Look.motion(_wind).tween_property(_wind, "volume_linear", 0.0, 0.5)
	var loading := LoadingScreen.over(get_tree(), card)
	pages.hide()
	# While other threads read the map nothing may be read here, or both wait for each other for ever.
	if _view:
		_alive = false
		_still.visible = true
		_still.modulate.a = 1.0
		_view.queue_free()
		_view = null
	loading.read_and_go([GAME, card.scene])


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		get_tree().paused = what == NOTIFICATION_APPLICATION_PAUSED
