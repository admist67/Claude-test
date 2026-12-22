# Assets — Пустыня

<!-- Phase 5 (references/assets.md). -->

## Inventory
<!-- one line per asset card (references/assets.md): name · category · style · budget · source · status -->
| asset | category | style | budget | source | status |
|---|---|---|---|---|---|
| buggy | машина | полуреализм | 80 тыс. трис, до LOD | art/vehicles/buggy.py | игровая: руль развёрнут правильно, пружины легче |
| мотор, качение, занос, ветер, удары | звук | синтез | 1,2 МБ | art/sound/synth.py | первая версия, на слух не проверял |
| nature (скалы, арка, валуны, трава, кусты) | окружение | полуреализм | 0,3–31 тыс. трис, до LOD | art/nature/rocks.py | черновик |
| песок, рябь, такыр, скала, пыль | текстуры | полуреализм | 512–1024 px | art/nature/textures.py | черновик |

## Strategy by category
| category | source (pack / Blender / procedural / generation / user) | why | status |
|---|---|---|---|
| машины, скалы, растения, водитель | Blender-скрипты (bpy) | один стиль, без лицензий | в работе |
| текстуры | процедурно (numpy) | бесшовные, сайты текстур закрыты сетью | в работе |
| звук | синтез (numpy) | без лицензий, мотор точно по оборотам | в работе |

## Conventions
Метры; в Blender +Y вперёд, +Z вверх → в Godot -Z вперёд. Центр машины на земле, колёса и руль отдельными узлами. Затенение запечено в цвет вершин. Исходник — скрипт в art/, результат .glb.

## Requests to the user
- none

## License registry
| asset / pack | source (URL) | license | author | path | attribution |
|---|---|---|---|---|---|

Свет на скалах `locations/desert/data/landmark_sun.png` печёт `tools/bake_landmark_sun.gd` (13 с). Повторить после любой правки скал, их мест, высот или солнца: байты идут по порядку вершин.
