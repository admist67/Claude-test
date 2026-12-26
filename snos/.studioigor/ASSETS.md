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
| Alumni Sans ExtraBold (заголовки) | https://github.com/googlefonts/alumni | OFL 1.1 | The Alumni Sans Project Authors | ui/fonts/head_*.woff (знак ₽ отдельным файлом head_rouble) | ui/fonts/OFL.txt, «Об игре» |
| Fira Sans Condensed Medium (текст) | https://github.com/mozilla/Fira | OFL 1.1 | The Mozilla Foundation, Telefonica S.A. | ui/fonts/text_*.woff (и text_rouble) | ui/fonts/OFL.txt, «Об игре» |
| IBM Plex Mono SemiBold (подписи) | https://github.com/IBM/plex | OFL 1.1 | IBM Corp. | ui/fonts/note_*.woff (и note_rouble) | ui/fonts/OFL.txt, «Об игре» |

## Сделано в проекте
- Текстуры: art/textures/make_textures.py (numpy), стороннего нет. Poly Haven и ambientCG закрыты сетью среды.
- Модели: art/kit.py, buildings.py, props.py; сборка сцены стиля art/style_scene.py. Дома собраны из отдельных элементов.
- Долг для телефона: сцена стиля — 1,2–1,7 млн треугольников с тенями, бюджет 400 тыс.; трава и кроны должны стать легче.

## Полигон
- Осколки и дома: `art/test_ground.py` → `buildings/<имя>/`. Второй уровень осколков добавляет `art/splinters.py`: сам при каждой сборке дома, отдельно — `python splinters.py ../buildings/<имя>`. Звуки: `art/sounds.py` → `audio/`. Руки, кувалда, заряд, пульт: `art/hands.py` → `tools_player/`. Дым и копоть: `art/textures/make_fx.py`. Всё своё, чужих файлов нет.
- Сцена полигона: 230–450 тыс. треугольников с тенями.
- Пушка, ядро, ракетница, ракета: `art/hands.py` → `tools_player/cannon|rocket/`; их звуки — `art/sounds.py`. Своё, без реальных марок.
- Бензопила, отбойный молоток, лебёдка с крюком, маяк, бомба: `art/power_tools.py` (детали `art/smooth.py`, перчатки `art/glove.py`) → `tools_player/saw|breaker|winch|beacon/`. Звуки моторов — петли из `art/sounds.py`. Всё своё, без реальных марок. Пила — 27 тыс. треугольников, из них показана одна из двух цепей.
- Дискомёт, диск, бочка, бочка в руках, банка с порохом, спичка: `art/throwers.py` (детали `art/smooth.py`, перчатки `art/glove.py`) → `tools_player/disc|barrel/`. Дискомёт 25 тыс. треугольников, диск 2,8 тыс., бочка 8,3 тыс. Надписи — шрифтом игры, знак огня нарисован в скрипте. Дорожка пороха: `tools_player/barrel/powder.gdshader`. Звуки `disc_*`, `barrel_set_*`, `strike_*`, `fizz_*`, `powder_run_*`: `art/sounds.py`. Всё своё, без реальных марок.

## Деревня «Липовка»
- Дома: `art/houses.py`, части домов `art/parts.py`, предметы дворов и деревья `art/yard.py` → `buildings/<имя>/`. Растения грядок: `art/plants.py` → `maps/village/plants/`. Расстановка: `maps/village/layout.gd`. Всё своё, чужих файлов нет.
- Сцена деревни: 90–440 тыс. треугольников с тенями, до 600 вызовов отрисовки, при обвале до 730 тыс.

## Кирпичный завод
- Цеха, труба, контора: `art/factory.py`, `factory_parts.py`. Двор, рельсы, краны, машины, силосы, склад горючего: `art/factory_yard.py`, `factory_steel.py`, `factory_machines.py`, `factory_gear.py`, `factory_booths.py` → `buildings/<имя>/`. Асфальт, щебень, разметка: `art/textures/make_yard.py`. Расстановка: `maps/factory/layout.gd`. Всё своё, без реальных марок.
- Сцена завода: 304 постройки, 14 230 осколков, 190–565 вызовов отрисовки, 63–380 тыс. треугольников с тенями.

## Заброшенная стройка
- Главный дом и начатая секция: `art/site_tower.py`. Кран, подъёмник, леса с сеткой: `art/site_steel.py`. Кирпичная секция и первый этаж: `art/site_brick.py`. Вагончики, забор, штабели, силосы, щит: `art/site_yard.py`; миксер, экскаватор, бетономешалка: `art/site_machines.py` → `buildings/<имя>/`. Блоки, силикатный кирпич, сетка, щит «Рассвет»: `art/textures/make_textures.py`. Город вдали: `maps/site/city_view.gd`. Звук города: `art/sounds.py` → `audio/town_0.wav`. Расстановка: `maps/site/layout.gd`. Всё своё, жилой комплекс и названия выдуманы.
- Сцена стройки: 259 построек, около 11 600 осколков, 118–335 вызовов отрисовки, 98–270 тыс. треугольников с тенями.

## Меню
- Стиль «наряд на снос»: `ui/theme/README.md`. Тема собирается `tools/make_theme.gd` из `ui/theme/look.gd`. Картинки инструментов и карт в `ui/cards/` снимает из самой игры `tools/render_cards.gd`; новой карте нужна строка в `VIEWS`.
- Звуки кнопок и вечерний ветер: `art/sounds.py` → `audio/ui_*`, `audio/evening_0.wav`. Свои.

## Бригада
- Колышек с флажком: `art/stake.py` → `career/stake.glb`. Картинки нарядов и план деревни снимает из самой игры `tools/render_orders.gd` → `career/pictures/`; новому наряду нужна строка в `VIEWS`. Значки `ui/icons/brigade|open|shop|lock.svg`. Звуки монет, печати, цели: `art/sounds.py` → `audio/coin_0`, `stamp_0`, `goal_0`, `bonus_0`, `bought_0`, `miss_0.wav`. Всё своё.
