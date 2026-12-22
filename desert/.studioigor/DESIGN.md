# Design — Пустыня

A living document. Changes after playtests — with a line in "Changelog".

## Mechanics
<!-- Statuses: idea → spec → gym → playtest → locked, or cut. tier: mvp — needed
for the vertical slice; full — later. Before a mechanic — research research/mech-<id>.md. -->
| id | mechanic | tier | pillar | status | scene | notes |
|---|---|---|---|---|---|---|
| M01 | Багги: физика езды | mvp | Езда приятна сама по себе | playtest | scenes/drive/drive.tscn | подвеска, занос, поверхности, прыжки, «на колёса», панель ползунков |
| M02 | Квадроцикл | mvp | Две разные машины | idea | - | легче, вёртче, водитель переносит вес |
| M03 | Пешком от 1 лица | mvp | Каждый кадр — открытка | idea | - | ходьба, бег, прыжок, шаги |
| M04 | Посадка и выход | mvp | Езда приятна сама по себе | idea | - | кнопка «Сесть», безопасная сторона |

## Game designer ideas
<!-- references/gamedesigner.md. Statuses: proposed → approved → M## | rejected (why) | deferred.
Do not propose rejected ideas again. Do not implement unapproved ones. -->
| id | idea | why it's fun | cost S/M/L | point (phase) | status |
|---|---|---|---|---|---|
| G01 | Флажок рекорда: прыгнул с любой дюны — в точке приземления остаётся твой флажок с метрами; дальше прыгнул — флажок переехал | мир помнит твои прыжки, вся карта становится трамплином | S | 1 | proposed |
| G02 | Чужие следы: иногда попадается полустёртая колея, по ней можно доехать до находки (брошенный самолёт, стоянка, колодец) | исследование без маркеров, находку «выследил» сам | M | 1 | proposed |
| G03 | Призрак: нажал «старт», проехал любой маршрут — он сохранился, едешь рядом со своим призраком. Без таймера | соревнуешься с собой на трассе, которую сам придумал | M | 1 | proposed |
| G04 | Фоторежим: пауза в прыжке, свободная камера, время суток, снимок в галерею | красивая картинка становится занятием | S | 1 | proposed |

## Content
<!-- phase 8 (references/production.md): one line per unit. Statuses: sketch → blockout → art → final. -->
| id | new | signature moment | difficulty 1–10 | axes of difference from the neighbor | story beat | status |
|---|---|---|---|---|---|---|

## Progression and meta
- нет, растёт мастерство игрока

## Economy
<!-- resource: sources → sinks, rate (a guess is fine) -->
- нет

## Difficulty
- philosophy: легко поехать, интересно освоить
- axes: рельеф, поверхность, скорость

## Mechanic specs
<!-- ### M01 — Name
what · why (pillar) · controls · rules · parameters (in data files) ·
acceptance criteria · "feel" (targets) · research: research/mech-M01.md -->

### M01 — Багги
- **Что:** свободная езда, своя физика на RigidBody3D: 4 независимых колеса, 120 тиков.
- **Управление:** руль кнопками, слайдером или наклоном; газ, тормоз (с места — задний ход), ручник; свайп — камера; геймпад.
- **Правила:** песок вязкий и срывается мягко, глина цепкая и срывается резко, камень самый цепкий. Ручник блокирует зад. В воздухе газ поднимает нос, тормоз опускает. Перевернулся — кнопка «На колёса».
- **Параметры:** `vehicles/buggy/tuning.tres`, `surfaces/*.tres`; ползунки в меню, отличия хранятся в `user://settings.cfg`.
- **Цели:** 0–60 км/ч за 3,1 с на глине и 4,3 с на песке; максимум 114 и 102 км/ч; прыжок с 6 м без отскока; стоит на склоне 19° и не сползает.
- **Приёмка:** «Хочу кататься просто так» — решает пользователь на телефоне.

## Changelog
| date | what | why |
|---|---|---|
| 2026-12-22 | M01 готова к пробе на телефоне | просьба пользователя: полноценное управление |
