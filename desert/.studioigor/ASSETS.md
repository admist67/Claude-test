# Assets — Пустыня

<!-- Phase 5 (references/assets.md). -->

## Inventory
<!-- one line per asset card (references/assets.md): name · category · style · budget · source · status -->
| asset | category | style | budget | source | status |
|---|---|---|---|---|---|
| buggy | машина | полуреализм | 92 тыс. трис, до LOD | art/vehicles/buggy.py | черновик для стиля, основа игровой |
| nature (скалы, арка, валуны, трава, кусты) | окружение | полуреализм | 0,3–31 тыс. трис, до LOD | art/nature/rocks.py | черновик |
| песок, рябь, такыр, скала, пыль | текстуры | полуреализм | 512–1024 px | art/nature/textures.py | черновик |

## Strategy by category
| category | source (pack / Blender / procedural / generation / user) | why | status |
|---|---|---|---|
| машины, скалы, растения, водитель | Blender-скрипты (bpy) | один стиль, без лицензий | в работе |
| текстуры | процедурно (numpy) | бесшовные, сайты текстур закрыты сетью | в работе |
| звук | CC0 или синтез | решаем на шаге звука | plan |

## Conventions
Метры; в Blender +Y вперёд, +Z вверх → в Godot -Z вперёд. Центр машины на земле, колёса и руль отдельными узлами. Затенение запечено в цвет вершин. Исходник — скрипт в art/, результат .glb.

## Requests to the user
- none

## License registry
| asset / pack | source (URL) | license | author | path | attribution |
|---|---|---|---|---|---|
