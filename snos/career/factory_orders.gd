class_name FactoryOrders
extends RefCounted
## The orders of the brickworks in Glinishchi. How the lines are read: see VillageOrders.

const MAP := &"factory"
## See District.
const PLACE := {
	"map": MAP,
	"title": "Завод",
	"done_words": "Завод сдан",
	"after": &"tower",
	# Shifted aside: in the lower left corner is the way to the shop.
	"middle": Vector2(10, -3),
	"shot": Vector2(175, 115),
	"fit": Vector2(142, 98),
}

const LIST: Array[Dictionary] = [
	{
		"id": &"gatehouse",
		"title": "Проходная",
		"task": "Техника в ворота не проходит: снесите проходную.",
		"advice": "Отбойник берёт кирпич у самой земли, крыша ляжет следом.",
		"tool": &"breaker",
		"pay": 7000,
		"targets": [["checkpoint", -7.7, 35.0]],
		"leans": [["barrier", -1.4, 34.0]],
		"start": [1.5, 38.5, 66],
		"spots": [[-10.7, 31.2, 6.0, 7.6]],
		"pin": Vector2(-50, -36),
		"goal": {"kind": &"down", "need": 0.55, "text": "Снести проходную"},
		"bonuses":
		[
			{
				"kind": &"each",
				"need": 2,
				"targets": [["gate_steel", -0.1, 43.3], ["barrier", -1.4, 34.0]],
				"text": "Ворота и шлагбаум",
				"pay": 1800
			},
			{
				"kind": &"free",
				"targets":
				[["checkpoint", -7.7, 35.0], ["gate_steel", -0.1, 43.3], ["barrier", -1.4, 34.0]],
				"down": 0.5,
				"lane": {"at": [0.0, 46.0], "turn": 0, "long": 18.0, "wide": 5.0},
				"heavier": 200.0,
				"text": "Въезд свободен",
				"pay": 1800
			},
		],
	},
	{
		"id": &"silos",
		"title": "Три силоса",
		"task": "Уроните три силоса. Они стоят рядком, как домино.",
		"advice": "Бейте по ногам: силос падает туда, откуда ударили, и валит соседа.",
		"tool": &"cannon",
		"pay": 8000,
		"targets": [["silo", -31.0, -16.2], ["silo", -31.0, -11.6], ["silo", -31.0, -7.0]],
		"start": [-43.5, -4.5, -62],
		"spots": [[-33.6, -18.8, 5.2, 14.4]],
		"pin": Vector2(0, -60),
		"goal": {"kind": &"each", "need": 3, "down": 0.6, "text": "Уронить силосы"},
		"bonuses":
		[
			{"kind": &"blow", "share": 0.85, "text": "Все три одним ударом", "pay": 2000},
			{
				"kind": &"meets",
				"targets": [["cable_drum", -34.7, -1.6]],
				"heavier": 800.0,
				"text": "Силосом по катушке",
				"pay": 2000
			},
		],
	},
	{
		"id": &"gantry",
		"title": "Козловой кран",
		"task": "Кран над путями давно не ездит: положите его.",
		"advice": "Крюком за ногу у самой земли. Без ног на одном конце кран ляжет.",
		"tool": &"winch",
		"pay": 8500,
		"targets": [["gantry", 32.7, 18.2]],
		"start": [20.0, 24.0, -60],
		"spots": [[25.6, 15.0, 14.2, 6.4]],
		"pin": Vector2(-50, -40),
		"goal": {"kind": &"down", "need": 0.6, "text": "Положить кран"},
		"bonuses":
		[
			{
				"kind": &"meets",
				"targets": [["flatcar", 42.0, 19.5]],
				"heavier": 4000.0,
				"text": "4 т крана на платформу",
				"pay": 2200
			},
			{"kind": &"blow", "share": 0.85, "text": "85 % с одного удара", "pay": 2200},
		],
	},
	{
		"id": &"fuel",
		"title": "Склад горючего",
		"task": "Подожгите склад одной искрой, остальное сделает огонь.",
		"advice": "Стреляйте издалека. Куда огонь не достанет, поставьте свои бочки.",
		"missed": "Огонь до баков не дошёл",
		"tool": &"rocket",
		"pay": 9000,
		"targets": [["fuel_tank", 30.2, -39.8], ["fuel_tank", 30.2, -44.0]],
		"leans": [["fuel_drum"], ["gas_rack", 30.4, -36.4]],
		"start": [14.0, -41.0, -93],
		"spots": [[26.2, -46.6, 8.0, 9.4]],
		"pin": Vector2(60, 40),
		"goal": {"kind": &"blow", "share": 0.8, "text": "Оба бака одной искрой"},
		"bonuses":
		[
			{
				"kind": &"blow",
				"share": 0.5,
				"targets": [["wagon", 42.0, -40.1]],
				"along": {"share": 0.8},
				"text": "И вагон тем же огнём",
				"pay": 2400
			},
			{
				"kind": &"each",
				"need": 18,
				"down": 0.5,
				"once": true,
				"targets":
				[
					["fuel_drum"],
					["gas_rack", 30.4, -36.4],
					["fuel_tank", 30.2, -39.8],
					["fuel_tank", 30.2, -44.0]
				],
				"text": "Всё горючее разом",
				"pay": 2400
			},
		],
	},
	{
		"id": &"kiln",
		"title": "Печной цех",
		"task": "Самый большой цех завода: обрушьте его.",
		"advice": "Маяки бросайте к стенам: на них держится крыша. Бомба найдёт дорогу сама.",
		"tool": &"beacon",
		"pay": 10000,
		"targets": [["kiln_hall", 16.0, -23.1]],
		"start": [-3.0, -23.0, -90],
		"spots": [[7.6, -37.0, 16.8, 28.0]],
		"pin": Vector2(0, 0),
		"goal": {"kind": &"down", "need": 0.6, "text": "Обрушить печной цех"},
		"bonuses":
		[
			{"kind": &"blow", "share": 0.33, "text": "Треть одним ударом", "pay": 2700},
			{
				"kind": &"down",
				"need": 0.5,
				"targets": [["loco", 42.0, -25.3]],
				"text": "Заодно тепловоз",
				"pay": 2700
			},
		],
	},
	{
		"id": &"office",
		"title": "Заводская контора",
		"task": "Три этажа бумаг: сложите контору.",
		"advice": "Расставьте бочки по первому этажу, штук семь, и чиркните один раз.",
		"tool": &"barrel",
		"pay": 11000,
		"targets": [["office", -17.0, 17.1]],
		"start": [-13.0, 33.0, 22],
		"spots": [[-25.8, 11.4, 17.6, 11.4]],
		"pin": Vector2(0, 0),
		"goal": {"kind": &"down", "need": 0.6, "text": "Сложить контору"},
		"bonuses":
		[
			{"kind": &"blow", "share": 0.7, "text": "70 % с одного раза", "pay": 3000},
			{
				"kind": &"blow",
				"share": 0.5,
				"targets": [["honor_board", -26.6, 27.6]],
				"along": {"share": 0.5},
				"text": "И доска почёта разом",
				"pay": 3000
			},
		],
	},
	{
		"id": &"stack",
		"title": "Труба",
		"task": "Двадцать семь метров кирпича: уложите трубу между флажками.",
		"advice": "Ставьте заряды в ряд на ту грань, куда трубе падать.",
		"missed": "Труба легла мимо полосы",
		"tool": &"charge",
		"pay": 16000,
		"targets": [["stack", 13.4, -5.0]],
		"start": [-3.5, 5.0, -59],
		"spots": [[10.6, -8.0, 5.6, 6.0]],
		"pin": Vector2(0, -64),
		"lane": {"at": [12.4, -5.0], "turn": 90, "long": 25.0, "wide": 9.0},
		"goal": {"kind": &"lane", "need": 0.5, "down": 0.5, "text": "Уложить трубу в полосу"},
		"bonuses":
		[
			{"kind": &"lane", "need": 0.85, "down": 0.5, "text": "Вся легла в полосу", "pay": 4000},
			{
				"kind": &"only",
				"not": [&"charge", &"barrel", &"rocket", &"beacon", &"blasting"],
				"text": "Без взрывов",
				"pay": 4000
			},
		],
	},
	{
		"id": &"works",
		"title": "Остатки завода",
		"task": "Сносите всё, что ещё стоит, чем и как хотите.",
		"advice": "Что сдали, больше не вернётся. Можно за раз снести хоть всё.",
		"tool": &"beacon",
		"after": &"stack",
		"each": 2200,
		"targets":
		[
			["press_shop", -20.3, -9.3],
			["gallery", -20.5, -27.9],
			["hopper", -20.5, -40.9],
			["garage", -37.2, 24.0],
			["substation", -39.2, 6.0],
			["tower", -41.5, -52.5]
		],
		"start": [-6.0, 0.0, 60],
		"spots":
		[
			[-27.2, -20.6, 13.8, 22.8],
			[-23.0, -38.6, 5.0, 21.4],
			[-22.8, -44.2, 4.6, 6.6],
			[-42.0, 17.0, 9.6, 14.0],
			[-42.2, 3.0, 6.0, 6.0],
			[-44.3, -55.3, 5.6, 5.6]
		],
		"pin": Vector2(155, -10),
		"goal": {"kind": &"each", "need": 1, "down": 0.6, "all": true, "text": "Снести остальное"},
	},
]
