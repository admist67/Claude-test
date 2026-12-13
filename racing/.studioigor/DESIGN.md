# Design — Гонки

A living document. Changes after playtests — with a line in "Changelog".

## Mechanics
<!-- Statuses: idea → spec → gym → playtest → locked, or cut. tier: mvp — needed
for the vertical slice; full — later. Before a mechanic — research research/mech-<id>.md. -->
| id | mechanic | tier | pillar | status | scene | notes |
|---|---|---|---|---|---|---|
| M01 | Вождение и дрифт: аркадная машина, занос по кнопке тормоза в повороте | mvp | Скорость на грани | gym | scenes/main.tscn | 30-с цикл, v0.1 |
| M02 | Дрифт заряжает нитро, кнопка нитро | mvp | Дрифт кормит всё | gym | scenes/main.tscn | фишка от пользователя, v0.1 |
| M03 | Соперники-боты (5 шт., едут по линии, тоже ошибаются) | mvp | Скорость на грани | gym | scenes/main.tscn | сложность по кубкам |
| M04 | Гонка: старт-светофор, 3 круга, позиции, финиш | mvp | Одно касание | gym | scenes/main.tscn | |
| M05 | День → закат → ночь по кругам, фары и фонари | mvp | Каждый круг по-новому | idea | — | идея G01 |
| M06 | Кубки и гараж: 3 кубка, 5 машин, сохранение | mvp | Одно касание | idea | — | |
| M07 | Сенсорное управление: ← → / газ / тормоз / нитро | mvp | Одно касание | gym | scenes/main.tscn | |

## Game designer ideas
<!-- references/gamedesigner.md. Statuses: proposed → approved → M## | rejected (why) | deferred.
Do not propose rejected ideas again. Do not implement unapproved ones. -->
| id | idea | why it's fun | cost S/M/L | point (phase) | status |
|---|---|---|---|---|---|
| G01 | День → закат → ночь по кругам | гонка меняется на глазах, финал ночью запоминается | M | 1 | approved → M05 |
| G02 | Дрифт-зоны ×2 на поворотах | цель внутри поворота, «ИДЕАЛЬНО!» | S | 1 | rejected (не выбрал) |
| G03 | Слипстрим за соперником | награда за риск вплотную | S | 1 | rejected (не выбрал) |
| G04 | Соперник с характером | личный враг, месть за обгон | M | 1 | rejected (не выбрал) |

## Content
<!-- phase 8 (references/production.md): one line per unit. Statuses: sketch → blockout → art → final. -->
| id | new | signature moment | difficulty 1–10 | axes of difference from the neighbor | story beat | status |
|---|---|---|---|---|---|---|

## Progression and meta
- Кубок Бронза (боты медленные) → Серебро → Золото (боты быстрые и дрифтуют); победа открывает следующий кубок и машину.
- Машины отличаются по ощущению: скорость / сцепление / заряд нитро, не только цветом.

## Economy
<!-- resource: sources → sinks, rate (a guess is fine) -->
- Нитро: источник — дрифт (≈ 1 полный бак за 3 хороших поворота), трата — кнопка, бак ≈ 2,5 с ускорения.

## Difficulty
- philosophy: прощать ошибки, но показывать отставание; Бронза проходится с первого раза.
- axes: скорость ботов, их ошибки, их дрифт и нитро.

## Mechanic specs
<!-- ### M01 — Name
what · why (pillar) · controls · rules · parameters (in data files) ·
acceptance criteria · "feel" (targets) · research: research/mech-M01.md -->
### M01+M02 — Машина, дрифт, нитро
что: аркадная машина; ТОРМОЗ + руль на скорости → занос; в заносе копится нитро; НИТРО — ускорение ×1.3 к макс. скорости · опора: дрифт кормит всё · параметры: data/tuning.json (+ панель ⚙ в игре) · приёмка: поворот 2–5 проходится заносом быстрее, чем без; бак нитро за 3 хороших заноса; столкновения не останавливают машину в ноль · ощущение: машина лёгкая, отзывчивая, занос «держится» рулём · research: research/mech-M01.md

## Changelog
| date | what | why |
|---|---|---|
| 2026-12-13 | v0.1: ядро M01–M04, M07 одной сценой на настоящей трассе | пользователь играет только с телефона: каждая сборка — apk |
