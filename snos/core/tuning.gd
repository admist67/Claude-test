class_name Tuning
extends RefCounted
## Knobs of the test panel. Everything multiplies or replaces the values from the data files.

## key -> title, value, from, to
const KNOBS := {
	"strength": ["Прочность материалов", 1.0, 0.2, 3.0],
	"weight": ["Вес на опоры", 1.0, 0.3, 4.0],
	"warning": ["Задержка перед обвалом", 1.0, 0.0, 3.0],
	"impact": ["Сила падающих обломков", 1.0, 0.0, 3.0],
	"hammer": ["Сила кувалды", 1.0, 0.2, 5.0],
	"machines": ["Сила пилы, отбойника, лебёдки", 1.0, 0.2, 4.0],
	"cannon": ["Сила пушки", 1.0, 0.2, 4.0],
	"blast": ["Сила взрыва", 1.0, 0.2, 4.0],
	"blast_radius": ["Радиус взрыва", 1.0, 0.4, 2.0],
	"crumbs": ["Крошится в мелочь", 1.0, 0.0, 4.0],
	"active": ["Лимит активных обломков", 190.0, 40.0, 500.0],
	"dust": ["Пыль", 1.0, 0.0, 2.0],
	"shake": ["Тряска камеры", 1.0, 0.0, 2.0],
	"look": ["Чувствительность обзора", 1.0, 0.3, 2.5],
}

static var _values: Dictionary[String, float] = {}


static func value(key: String) -> float:
	return _values[key] if _values.has(key) else KNOBS[key][1]


static func change(key: String, to: float) -> void:
	_values[key] = to


static func restore() -> void:
	_values.clear()
