class_name ToolCards
extends RefCounted
## What the gallery tells about the tools, in the order they stand in the strip of the game. Kept
## apart from the tools' own scenes, so that the menu need not load models to show their names.

const SCENE := "res://tools_player/%s.tscn"
const PICTURE := "res://ui/cards/tool_%s.webp"
const ICON := "res://ui/icons/%s.svg"
const MOST := 5
const MEASURES: Array[String] = ["Сила", "Точность", "Дальность"]
## The measures go by the constants of the tools: joules of one blow, blast or second of work;
## how small the hurt spot is; how many metres away it works. `buy` is the name after «купить».
const ALL: Array[Dictionary] = [
	{
		"id": &"hammer",
		"scene": "hammer/hammer",
		"title": "Кувалда",
		"buy": "кувалду",
		"by": "кувалдой",
		"line": "Выбивает по куску всё, до чего дотянетесь",
		"measures": [2, 5, 1],
		"tip": "Кувалдой бейте по углам и столбам: на них держится остальное.",
	},
	{
		"id": &"charge",
		"scene": "charge/charge",
		"title": "Взрывчатка",
		"buy": "взрывчатку",
		"by": "зарядами",
		"line": "До 12 зарядов: ставите на опоры, взрываете разом",
		"measures": [4, 4, 1],
		"tip": "Четыре заряда по углам дома надёжнее, чем двенадцать на одной стене.",
	},
	{
		"id": &"cannon",
		"scene": "cannon/cannon",
		"title": "Пушка",
		"buy": "пушку",
		"by": "из пушки",
		"line": "Чугунное ядро прошивает стены насквозь",
		"measures": [3, 4, 5],
		"tip": "Ядро летит насквозь: цельтесь так, чтобы за первой стеной была вторая.",
	},
	{
		"id": &"rocket",
		"scene": "rocket/rocket",
		"title": "Ракетница",
		"buy": "ракетницу",
		"by": "ракетами",
		"line": "Взрыв там, куда смотрите, хоть через всю улицу",
		"measures": [4, 3, 5],
		"tip": "Ракета взрывается обо всё, что встретит. Стойте подальше от цели.",
	},
	{
		"id": &"saw",
		"scene": "saw/saw",
		"title": "Бензопила",
		"buy": "бензопилу",
		"by": "бензопилой",
		"line": "Валит деревья и режет брёвна. Кирпич не берёт",
		"measures": [2, 5, 1],
		"tip": "Подпиленное дерево падает от вас. Проверьте, что стоит на его пути.",
	},
	{
		"id": &"breaker",
		"scene": "breaker/breaker",
		"title": "Отбойный молоток",
		"buy": "отбойный молоток",
		"by": "отбойником",
		"line": "Крошит кирпич и бетон, пока держите кнопку",
		"measures": [3, 5, 1],
		"tip": "Бетон крепче всего на свете. Для отбойного молотка — нет.",
	},
	{
		"id": &"winch",
		"scene": "winch/winch",
		"title": "Лебёдка",
		"buy": "лебёдку",
		"by": "лебёдкой",
		"line": "Крюк на тросе вырывает куски и роняет столбы",
		"measures": [3, 4, 3],
		"tip": "Коснитесь кнопки коротко, и лебёдка потянет сама.",
	},
	{
		"id": &"beacon",
		"scene": "beacon/beacon",
		"title": "Дымовой маяк",
		"buy": "дымовой маяк",
		"by": "бомбами",
		"line": "Куда упал дым, туда через миг упадёт бомба",
		"measures": [5, 2, 3],
		"tip": "Бросили маяк — отойдите: у бомбы радиус почти четыре метра.",
	},
	{
		"id": &"disc",
		"scene": "disc/disc_launcher",
		"title": "Дискомёт",
		"buy": "дискомёт",
		"by": "дисками",
		"line": "Диск режет дерево насквозь, от железа отскакивает",
		"measures": [2, 5, 5],
		"tip": "Диск сам встаёт поперёк бревна. Забор быстрее валить по столбикам.",
	},
	{
		"id": &"barrel",
		"scene": "barrel/barrel",
		"title": "Бочки с фитилём",
		"buy": "бочки с фитилём",
		"by": "бочками",
		"line": "До 10 бочек и дорожка пороха, что бежит за вами",
		"measures": [5, 3, 2],
		"tip": "Поставили бочку — просто идите: порох сыплется сам до самых ваших ног.",
	},
]


static func of(id: StringName) -> Dictionary:
	for card in ALL:
		if card.id == id:
			return card
	return {}


static func picture(card: Dictionary) -> Texture2D:
	var path: String = PICTURE % card.id
	return load(path) if ResourceLoader.exists(path) else null


static func icon(card: Dictionary) -> Texture2D:
	return load(ICON % card.id)


## Where the scenes of these tools lie, in the order of the strip whatever the order of `ids`.
static func scenes(ids: Array[StringName]) -> Array[String]:
	var list: Array[String] = []
	for card in ALL:
		if card.id in ids:
			list.append(SCENE % card.scene)
	return list


## Which tool a scene is, nothing if none.
static func id_of(scene: String) -> StringName:
	for card in ALL:
		if SCENE % card.scene == scene:
			return card.id
	return &""


static func ids() -> Array[StringName]:
	var list: Array[StringName] = []
	for card in ALL:
		list.append(card.id)
	return list
