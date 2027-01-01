class_name SiteOrders
extends RefCounted
## The orders of the abandoned building site. How the lines are read: see VillageOrders.

const MAP := &"site"
## See District.
const PLACE := {
	"map": MAP,
	"title": "Стройка",
	"done_words": "Стройка сдана",
	"after": &"stack",
	# Shifted aside: in the lower left corner is the way to the shop.
	"middle": Vector2(12, 0),
	"shot": Vector2(175, 115),
	"fit": Vector2(140, 96),
}

## Where the bucket is in the space of the excavator.
const BUCKET := AABB(Vector3(-5.6, -0.2, 0.45), Vector3(1.7, 1.35, 1.5))

const LIST: Array[Dictionary] = [
	{
		"id": &"huts",
		"title": "Бытовки",
		"task": "Начнём с жилья строителей: уберите три бытовки.",
		"advice":
		"Ядро пробивает бытовку насквозь. А две дальние стоят рядом: их можно взорвать разом.",
		"tool": &"cannon",
		"pay": 9000,
		"targets":
		[["hut_green", 11.7, 36.7], ["hut_blue", 20.3, 41.5], ["hut_orange", 27.9, 41.1]],
		"start": [5.0, 38.0, -80],
		"spots": [[9.0, 32.2, 5.6, 9.0], [16.0, 38.6, 8.6, 5.8], [23.4, 38.4, 9.0, 5.4]],
		"pin": Vector2(-76, -6),
		"goal": {"kind": &"each", "need": 3, "down": 0.5, "text": "Убрать бытовки"},
		"bonuses":
		[
			{
				"kind": &"each",
				"need": 2,
				"down": 0.5,
				"targets": [["toilet", 32.6, 42.6], ["toilet", 34.0, 42.7]],
				"text": "И обе кабинки",
				"pay": 2300
			},
			{"kind": &"blow", "share": 0.5, "text": "Половина с одного удара", "pay": 2300},
		],
	},
	{
		"id": &"scaffolds",
		"title": "Леса у стены",
		"task": "Леса у кирпичной секции еле стоят: сдёрните их.",
		"advice": "Цепляйте за нижний ярус: без ног верх придёт сам.",
		"tool": &"winch",
		"pay": 9500,
		"targets": [["scaffold", 27.9, -7.4], ["scaffold", 27.9, -16.7]],
		"start": [12.0, -10.0, -90],
		"spots": [[26.2, -12.2, 3.4, 9.6], [26.2, -21.5, 3.4, 9.6]],
		"pin": Vector2(-70, -20),
		"goal": {"kind": &"each", "need": 2, "down": 0.6, "text": "Сдёрнуть леса"},
		"bonuses":
		[
			{
				"kind": &"blow",
				"share": 0.7,
				"single": true,
				"text": "70 % лесов за рывок",
				"pay": 2300
			},
			{
				"kind": &"down",
				"need": 0.6,
				"targets": [["site_hoist", -8.3, -15.9]],
				"text": "Заодно подъёмник",
				"pay": 2300
			},
		],
	},
	{
		"id": &"wing",
		"title": "Кирпичная секция",
		"task": "Два этажа достроили, третий начали. Начните с конца.",
		"advice": "Поставьте бочек восемь вокруг стен: кирпич разлетится от одной искры.",
		"tool": &"barrel",
		"after": &"scaffolds",
		"pay": 11000,
		"targets": [["site_wing", 33.5, -12.1]],
		"start": [18.0, 2.0, -50],
		"spots": [[27.8, -21.0, 11.4, 17.8]],
		"pin": Vector2(0, 10),
		"goal": {"kind": &"down", "need": 0.6, "text": "Снести секцию"},
		"bonuses":
		[
			{"kind": &"blow", "share": 0.7, "text": "70 % с одного удара", "pay": 2800},
			{
				"kind": &"blow",
				"share": 0.5,
				"targets": [["generator", 22.4, -19.5]],
				"along": {"share": 0.5},
				"text": "Генератор тем же ударом",
				"pay": 2800
			},
		],
	},
	{
		"id": &"donor",
		"title": "Экскаватор с пустыря",
		"task": "Такой же, как наш, и ковш у него целый. Притяните ковш к флажкам.",
		"advice": "Цепляйте ковш за середину, ближе к верху: за край оторвётся кусок.",
		"missed": "От ковша остались зубья",
		"tool": &"winch",
		"must": true,
		"pay": 11000,
		"targets": [["excavator", -20.4, -45.6]],
		"start": [-6.3, -34.6, 61],
		"spots": [[-26.4, -48.0, 9.6, 5.0]],
		"pin": Vector2(64, 0),
		"away": [["rubble_heap", -12.1, -33.7]],
		"lane": {"at": [-5.6, -34.2], "turn": 61, "long": 8.0, "wide": 5.6},
		"goal":
		{
			"kind": &"haul",
			"need": 0.5,
			"piece": BUCKET,
			"text": "Ковш на площадку",
		},
		"bonuses":
		[
			{
				"kind": &"haul",
				"need": 0.75,
				"whole": true,
				"piece": BUCKET,
				"text": "Ковш приехал целым",
				"pay": 2800
			},
			{
				"kind": &"haul",
				"need": 0.8,
				"targets": [["barrel", -17.2, -42.0], ["barrel", -16.6, -42.5]],
				"text": "Две бочки туда же",
				"pay": 2800
			},
		],
	},
	{
		"id": &"crane",
		"title": "Башенный кран",
		"task": "Уроните кран. Из противовеса выйдет отвал для экскаватора.",
		"advice": "Кран падает в ту сторону, где подорвана нога. До каркаса он достаёт.",
		"tool": &"charge",
		"pay": 14000,
		"targets": [["tower_crane", 7.8, -22.0]],
		"start": [6.0, -6.0, 0],
		"spots": [[5.0, -24.8, 5.6, 5.6]],
		"pin": Vector2(-68, 0),
		"goal": {"kind": &"down", "need": 0.45, "text": "Уронить кран"},
		"bonuses":
		[
			{
				"kind": &"meets",
				"targets": [["site_frame", 14.7, -45.3]],
				"text": "Краном по каркасу",
				"pay": 3500
			},
			{
				"kind": &"only",
				"not": [&"charge", &"rocket", &"beacon", &"barrel", &"blasting"],
				"text": "Без взрывов",
				"pay": 3500
			},
		],
	},
	{
		"id": &"frame",
		"title": "Каркас на колоннах",
		"task": "Плиты держатся на одних колоннах: уроните каркас.",
		"advice": "Бейте в колонны нижнего этажа, одну за другой: верх придёт сам.",
		"tool": &"rocket",
		"after": &"crane",
		"pay": 16000,
		"targets": [["site_frame", 14.7, -45.3]],
		"start": [3.0, -32.0, -43],
		"spots": [[2.8, -53.0, 23.8, 15.2]],
		"pin": Vector2(0, 0),
		"goal": {"kind": &"down", "need": 0.6, "text": "Уронить каркас"},
		"bonuses":
		[
			{"kind": &"blow", "share": 0.4, "text": "40 % с одного удара", "pay": 4000},
			{
				"kind": &"outside",
				"area": [2.8, -53.0, 23.8, 15.2],
				"text": "Не заходя под плиты",
				"pay": 4000
			},
		],
	},
	{
		"id": &"highrise",
		"title": "Высотка",
		"task": "Восемь этажей, ради которых всё и начиналось. Роняйте.",
		"advice":
		"Бросайте маяки под стены со всех сторон. А дюжина зарядов по колоннам кладёт её разом.",
		"tool": &"beacon",
		"pay": 25000,
		"targets": [["site_tower", -16.2, -24.3]],
		"leans": [["site_hoist", -8.3, -15.9]],
		"start": [2.0, 4.0, 34],
		"spots": [[-28.2, -32.0, 24.0, 15.4]],
		"pin": Vector2(0, 0),
		"goal": {"kind": &"down", "need": 0.7, "text": "Обрушить высотку"},
		"bonuses":
		[
			{"kind": &"blow", "share": 0.6, "text": "60 % с одного удара", "pay": 6000},
			{"kind": &"scrap", "tonnes": 1400.0, "text": "Лома на 1 400 т", "pay": 6000},
		],
	},
	{
		"id": &"leftovers",
		"title": "Остатки стройки",
		"task": "Сносите всё, что ещё стоит, чем и как хотите.",
		"advice": "Что сдали, больше не вернётся. Можно за раз снести хоть всё.",
		"tool": &"beacon",
		"after": &"highrise",
		"each": 2500,
		"targets":
		[
			["site_base", -28.9, 14.2, 0.2],
			["site_office", 11.0, 28.2],
			["mixer_truck", -19.8, -11.4],
			["silo", -40.6, -8.0],
			["silo", -40.6, -3.4],
			["hopper", -35.4, -5.6]
		],
		"start": [0.0, 10.0, 60],
		"spots":
		[
			[-37.0, 8.4, 16.2, 11.6],
			[7.0, 22.4, 8.2, 11.6],
			[-24.6, -13.4, 9.6, 4.2],
			[-43.6, -11.0, 6.0, 5.8],
			[-43.6, -6.2, 6.0, 5.8],
			[-37.8, -8.8, 4.6, 6.4]
		],
		"pin": Vector2(0, 0),
		"goal": {"kind": &"each", "need": 1, "down": 0.5, "all": true, "text": "Снести остальное"},
	},
]
