# Assets — Снос

<!-- Phase 5 (references/assets.md). -->

## Inventory
<!-- one line per asset card (references/assets.md): name · category · style · budget · source · status -->
| asset | category | style | budget | source | status |
|---|---|---|---|---|---|

## Strategy by category
| category | source (pack / Blender / procedural / generation / user) | why | status |
|---|---|---|---|
| <category> | <source> | <why> | plan |

## Conventions
<units, up axis, pivot, naming, formats, textures, poly count, collisions, import>

## Requests to the user
- none

## License registry
| asset / pack | source (URL) | license | author | path | attribution |
|---|---|---|---|---|---|

## Сделано в проекте
- Текстуры: art/textures/make_textures.py (numpy), стороннего нет. Poly Haven и ambientCG закрыты сетью среды.
- Модели: art/kit.py, buildings.py, props.py; сборка сцены стиля art/style_scene.py. Дома собраны из отдельных элементов.
- Долг для телефона: сцена стиля — 1,2–1,7 млн треугольников с тенями, бюджет 400 тыс.; трава и кроны должны стать легче.

## Полигон
- Осколки и дома: `art/test_ground.py` → `buildings/<имя>/`. Звуки: `art/sounds.py` → `audio/`. Руки, кувалда, заряд, пульт: `art/hands.py` → `tools_player/`. Дым и копоть: `art/textures/make_fx.py`. Всё своё, чужих файлов нет.
- Сцена полигона: 230–450 тыс. треугольников с тенями.
- Пушка, ядро, ракетница, ракета: `art/hands.py` → `tools_player/cannon|rocket/`; их звуки — `art/sounds.py`. Своё, без реальных марок.
- Бензопила, отбойный молоток, лебёдка с крюком, маяк, бомба: `art/power_tools.py` (детали `art/smooth.py`, перчатки `art/glove.py`) → `tools_player/saw|breaker|winch|beacon/`. Звуки моторов — петли из `art/sounds.py`. Всё своё, без реальных марок. Пила — 27 тыс. треугольников, из них показана одна из двух цепей.

## Деревня «Липовка»
- Дома: `art/houses.py`, части домов `art/parts.py`, предметы дворов и деревья `art/yard.py` → `buildings/<имя>/`. Растения грядок: `art/plants.py` → `maps/village/plants/`. Расстановка: `maps/village/layout.gd`. Всё своё, чужих файлов нет.
- Сцена деревни: 90–440 тыс. треугольников с тенями, до 600 вызовов отрисовки, при обвале до 730 тыс.
