class_name VillageOrders
extends RefCounted
## The orders of Lipovka, one for every way to break things. Lines become Order objects, the goals
## and bonuses in them become checks, see Check.make().
## Places are [building, x, z]: the nearest one of that kind, or [building] for all of them.
## `start` is x, z and degrees, 0 looks to -Z and 90 to -X. A goal is reached in the moment when
## the big part comes down: nobody has to look for the last boards.

const MAP := &"village"
## See District.
const PLACE := {
	"map": MAP,
	"title": "Липовка",
	"done_words": "Липовка сдана",
	"middle": Vector2(-32, 0),
	"shot": Vector2(150, 125),
	"fit": Vector2(128, 68),
}

const LIST: Array[Dictionary] = [
	{
		"id": &"shed",
		"title": "Старый сарай",
		"task": "Начнём с малого: снесите старый сарай за избой.",
		"advice": "Бейте по углам и столбам, крыша ляжет сама.",
		"tool": &"hammer",
		"pay": 1500,
		"targets": [["shed", -21.5, 3.6]],
		"leans": [["ladder", -19.5, 4.6]],
		"start": [-14.5, 6.6, 68],
		"spots": [[-23.1, 2.0, 3.1, 3.2]],
		"pin": Vector2(26, -62),
		"goal": {"kind": &"down", "need": 0.5, "text": "Снести сарай"},
		"bonuses":
		[
			{
				"kind": &"down",
				"need": 0.5,
				"targets": [["outhouse", -27.5, 2.0]],
				"text": "Заодно туалет",
				"pay": 400
			},
			{
				"kind": &"down",
				"need": 0.5,
				"targets": [["well", -13.2, 4.3]],
				"text": "Заодно колодец",
				"pay": 400
			},
		],
	},
	{
		"id": &"birches",
		"title": "Берёзы у въезда",
		"task": "Машинам на въезде тесно: свалите четыре берёзы.",
		"advice": "Пила кладёт дерево точно от вас. От кувалды оно падает как придётся.",
		"tool": &"saw",
		"pay": 2000,
		"targets":
		[["birch", -9.2, 24.1], ["birch", -6.7, 26.4], ["birch", 7.0, 24.9], ["birch", 9.7, 22.8]],
		"start": [0.0, 33.0, 0],
		"spots":
		[
			[-10.4, 22.9, 2.4, 2.4],
			[-7.9, 25.2, 2.4, 2.4],
			[5.8, 23.7, 2.4, 2.4],
			[8.5, 21.6, 2.4, 2.4]
		],
		"pin": Vector2(20, -62),
		"goal": {"kind": &"each", "need": 4, "down": 0.6, "text": "Свалить берёзы"},
		"bonuses":
		[
			{
				"kind": &"free",
				"lane": {"at": [0.0, 40.0], "turn": 0, "long": 36.0, "wide": 5.0},
				"heavier": 20.0,
				"text": "Дорога свободна",
				"pay": 500
			},
			{
				"kind": &"meets",
				"targets": [["haystack", 16.6, 26.1]],
				"text": "Берёза на стог сена",
				"pay": 500
			},
		],
	},
	{
		"id": &"izba",
		"title": "Изба под снос",
		"task": "Первая изба своё отстояла: обрушьте её.",
		"advice": "Расставьте заряды вокруг избы, а не на одной стене, и нажмите один раз.",
		"tool": &"charge",
		"pay": 3000,
		"targets": [["izba", -13.2, 13.6]],
		"start": [-1.5, 13.6, 90],
		"spots": [[-17.3, 9.6, 8.2, 8.1]],
		"pin": Vector2(-34, -66),
		"goal": {"kind": &"down", "need": 0.5, "text": "Обрушить избу"},
		"bonuses":
		[
			{"kind": &"blow", "share": 0.7, "text": "70 % с одного раза", "pay": 700},
			{
				"kind": &"blow",
				"share": 0.5,
				"targets": [["cart", -10.2, 6.6]],
				"along": {"share": 0.5},
				"text": "И телега тем же взрывом",
				"pay": 700
			},
		],
	},
	{
		"id": &"tractor",
		"title": "Трактор со двора",
		"task": "Забор уже разобран. Вытащите трактор на площадку с флажками.",
		"advice": "Встаньте за флажками напротив трактора: наискось он заденет столб.",
		"missed": "От трактора остались запчасти",
		"tool": &"winch",
		"must": true,
		"pay": 3000,
		"targets": [["tractor", -13.7, -64.6]],
		"start": [3.4, -64.8, 91],
		"spots": [[-15.2, -65.8, 3.0, 2.4]],
		"pin": Vector2(-54, -34),
		"away": [["fence_rails", -6.2, -64.3], ["gate_wide", -6.8, -68.5]],
		"lane": {"at": [-0.3, -62.8], "turn": 0, "long": 6.4, "wide": 6.6},
		"goal": {"kind": &"haul", "need": 0.5, "text": "Трактор на площадку"},
		"bonuses":
		[
			{"kind": &"haul", "need": 0.95, "whole": true, "text": "Доехал целым", "pay": 700},
			{
				"kind": &"haul",
				"need": 0.8,
				"targets":
				[["barrel", -15.9, -67.1], ["barrel", -16.1, -66.4], ["barrel", -15.2, -67.0]],
				"text": "Три бочки туда же",
				"pay": 800
			},
		],
	},
	{
		"id": &"fences",
		"title": "Заборы долой",
		"task": "Улицу расширяют: уберите двенадцать пролётов штакетника, любых.",
		"advice": "Стреляйте в столбики или вдоль забора: в лоб диск выбивает по две доски.",
		"tool": &"disc",
		"pay": 3500,
		"targets": [["fence_picket"]],
		"start": [-3.4, 9.0, 24],
		"spots": [[-6.9, -56.0, 1.0, 42.0]],
		"pin": Vector2(-4, -66),
		"goal": {"kind": &"each", "need": 12, "down": 0.4, "text": "Убрать пролёты"},
		"bonuses":
		[
			{
				"kind": &"blow",
				"share": 0.6,
				"single": true,
				"text": "60 % пролёта за выстрел",
				"pay": 900
			},
			{
				"kind": &"each",
				"need": 3,
				"down": 0.5,
				"targets":
				[
					["scarecrow", -24.2, 15.0],
					["scarecrow", -24.6, -43.0],
					["scarecrow", 22.5, -13.0]
				],
				"text": "Три пугала в огородах",
				"pay": 900
			},
		],
	},
	{
		"id": &"barn",
		"title": "Амбар на ферме",
		"task": "Уроните старый амбар на ферме.",
		"advice": "Выбивайте стойки одну за другой: амбар долго держится, потом ложится весь.",
		"tool": &"cannon",
		"pay": 4500,
		"targets": [["barn", -18.7, -73.1]],
		"leans": [["ladder", -15.6, -76.0]],
		"start": [-2.5, -73.0, 90],
		"spots": [[-22.3, -77.4, 7.1, 8.6]],
		"pin": Vector2(34, -58),
		"goal": {"kind": &"down", "need": 0.6, "text": "Уронить амбар"},
		"bonuses":
		[
			{
				"kind": &"outside",
				"area": [-40.0, -92.0, 33.6, 36.0],
				"text": "Не заходя на ферму",
				"pay": 1100
			},
			{
				"kind": &"each",
				"need": 2,
				"down": 0.5,
				"targets": [["haystack", -20.7, -82.6], ["haystack", -24.8, -83.3]],
				"text": "Оба стога за амбаром",
				"pay": 1100
			},
		],
	},
	{
		"id": &"chain",
		"title": "Цепная реакция",
		"task": "Обрушьте одним ударом 1 500 частей: двухэтажного дома хватит.",
		"advice":
		"Один удар — всё, что упало после одного нажатия. Сначала расставьте, потом жмите.",
		"missed": "Осталось слишком мало частей",
		"tool": &"barrel",
		"pay": 6000,
		"targets": [["two_storey", 18.5, -35.2]],
		"start": [3.5, -35.2, -90],
		"spots": [[14.0, -40.3, 9.0, 10.2]],
		"pin": Vector2(44, -54),
		"goal": {"kind": &"blow", "parts": 1500, "text": "1 500 частей разом"},
		"bonuses":
		[
			{
				"kind": &"blow",
				"share": 0.5,
				"targets": [["shed", 23.3, -43.8]],
				"along": {"parts": 1500},
				"text": "И сарай тем же ударом",
				"pay": 1500
			},
			{
				"kind": &"blow",
				"share": 0.5,
				"targets": [["bus_stop", 6.3, -23.9]],
				"along": {"parts": 1500},
				"text": "И остановка тем же",
				"pay": 1500
			},
		],
	},
	{
		"id": &"tower",
		"title": "Водонапорная башня",
		"task": "Уложите башню в полосу между флажками.",
		"advice": "Рушьте её с той стороны, куда ей падать.",
		"missed": "Башня легла мимо полосы",
		"tool": &"charge",
		"pay": 8000,
		"targets": [["tower", 18.2, -23.9]],
		"start": [-4.5, -26.0, -85],
		"spots": [[16.4, -25.5, 3.6, 3.3]],
		"pin": Vector2(-44, -54),
		"lane": {"at": [17.4, -23.9], "turn": 90, "long": 18.0, "wide": 8.0},
		"goal": {"kind": &"lane", "need": 0.5, "down": 0.5, "text": "Уложить башню в полосу"},
		"bonuses":
		[
			{"kind": &"lane", "need": 0.9, "down": 0.5, "text": "Вся легла в полосу", "pay": 2000},
			{"kind": &"blow", "share": 0.6, "text": "Упала с одного удара", "pay": 2000},
		],
	},
	{
		"id": &"houses",
		"title": "Последние дома",
		"task": "Улица почти пуста. Сносите оставшиеся дома, чем и как хотите.",
		"advice": "Дом, который сдали, больше не вернётся. Можно за раз снести хоть все.",
		"tool": &"rocket",
		"after": &"tower",
		"each": 700,
		"targets":
		[
			["izba", -13.2, -5.5],
			["cottage", -13.5, -24.0],
			["izba_veranda", -13.1, -43.5],
			["izba_veranda", 11.8, 6.0],
			["izba", 11.9, -12.8],
			["cottage", 12.2, -61.6],
			["izba", 11.9, -80.0]
		],
		"start": [0.0, -2.0, 0],
		"spots":
		[
			[-17.3, -9.6, 8.2, 8.1],
			[-17.6, -28.5, 8.2, 9.0],
			[-17.0, -48.0, 7.8, 8.9],
			[7.9, 1.5, 7.8, 8.9],
			[7.8, -16.9, 8.2, 8.1],
			[8.1, -66.1, 8.2, 9.0],
			[7.8, -84.1, 8.2, 8.1]
		],
		"pin": Vector2(120, 0),
		"goal": {"kind": &"each", "need": 1, "down": 0.6, "all": true, "text": "Снести дома"},
	},
]
