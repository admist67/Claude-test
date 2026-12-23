# Design — Снос

A living document. Changes after playtests — with a line in "Changelog".

## Mechanics
<!-- Statuses: idea → spec → gym → playtest → locked, or cut. tier: mvp — needed
for the vertical slice; full — later. Before a mechanic — research research/mech-<id>.md. -->
| id | mechanic | tier | pillar | status | scene | notes |
|---|---|---|---|---|---|---|
| M01 | Опоры, связи, перегрузка, обвал группой | mvp | Дом падает по причине | spec | — | этап 4 |
| M02 | Излом материалов: стекло, дерево, кирпич, бетон, металл | mvp | Материал узнаётся | spec | — | этап 4 |
| M03 | Ходьба, бег, прыжок, сенсор и геймпад | mvp | — | idea | — | этап 4 |
| M04 | Кувалда | mvp | Материал узнаётся | idea | — | этап 4 |
| M05 | Взрывчатка с пультом | mvp | Дом падает по причине | idea | — | этап 4 |
| M06 | Пушка с ядрами | mvp | — | idea | — | этап 6 |
| M07 | Ракетница | mvp | — | idea | — | этап 6 |
| M08 | Замедление, сброс карты, процент разрушения | mvp | Последствия остаются | idea | — | этап 4, доводка 8 |

## Game designer ideas
<!-- references/gamedesigner.md. Statuses: proposed → approved → M## | rejected (why) | deferred.
Do not propose rejected ideas again. Do not implement unapproved ones. -->
| id | idea | why it's fun | cost S/M/L | point (phase) | status |
|---|---|---|---|---|---|
| G01 | Точный завал: уронить башню в размеченный коридор, не задев избу | читаешь, куда завалится, и рискуешь | S | 1 | approved |
| G02 | Три заряда: снести дом тремя зарядами, оценка по проценту | ищешь слабое место, хочется переиграть | S | 1 | rejected (не выбраны) |
| G03 | Ювелир: снести кирпичный дом, соседние забор и изба целы | сила против аккуратности | S | 1 | rejected (не выбраны) |
| G04 | Цепная реакция: один удар, счёт частей, упавших следом | охота за самым длинным обвалом | M | 1 | approved |

## Content
<!-- phase 8 (references/production.md): one line per unit. Statuses: sketch → blockout → art → final. -->
| id | new | signature moment | difficulty 1–10 | axes of difference from the neighbor | story beat | status |
|---|---|---|---|---|---|---|

## Progression and meta
- 

## Economy
<!-- resource: sources → sinks, rate (a guess is fine) -->
- 

## Difficulty
- philosophy: 
- axes: 

## Mechanic specs
<!-- ### M01 — Name
what · why (pillar) · controls · rules · parameters (in data files) ·
acceptance criteria · "feel" (targets) · research: research/mech-M01.md -->

### M01 — Опоры и обвал
- Дом — граф: элемент (масса, материал, прочность, осколки), связь (площадь, прочность), часть элементов стоит на земле.
- После поломки: обход от земли находит то, что потеряло опору; остальное передаёт вес вниз, ближайшим к земле соседям. Код: destruction/support_graph.gd.
- Связь перегружена: скрип, пыль и трещина, через задержку ломается, снова пересчёт. Отсюда цепной обвал.
- Группа без опоры становится одним телом с общим движением. Удар сильнее прочности: ломаются элементы у места удара, остаток группы распадается на части.
- Удар, взрыв и падающий обломок идут через один вход: точка, импульс, радиус.
- Приёмка: выбил один угол — дом держится и скрипит; выбил несущую стену — складывается в эту сторону; каждый раз по-разному.

### M02 — Материалы
- Материал — файл .tres: плотность, прочность, порог откола, форма осколков, частицы, звуки, внутренняя текстура.
- Осколки режутся заранее в Blender, сумма объёмов сверяется с моделью. Во время игры меши не режутся.

## Changelog
| date | what | why |
|---|---|---|
